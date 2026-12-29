import os
import time
from urllib.parse import quote_plus

from flask import Flask, render_template, request, redirect, url_for, flash, abort
from flask_login import LoginManager, UserMixin, login_user, login_required, logout_user, current_user
from flask_sqlalchemy import SQLAlchemy
from werkzeug.security import generate_password_hash, check_password_hash
from azure.identity import DefaultAzureCredential
from azure.keyvault.secrets import SecretClient
import requests

app = Flask(__name__)
app.secret_key = os.environ.get("FLASK_SECRET_KEY", "local-development-only-change-me")
db = SQLAlchemy()
login_manager = LoginManager()
login_manager.login_view = "login"
login_manager.init_app(app)

def get_secret(name):
    vault_uri = os.environ.get("KEY_VAULT_URI")
    if not vault_uri:
        return os.environ.get(name.upper().replace("-", "_"))
    credential = DefaultAzureCredential()
    client = SecretClient(vault_url=vault_uri, credential=credential)
    return client.get_secret(name).value

def configure_database():
    if os.environ.get("DATABASE_URL"):
        app.config["SQLALCHEMY_DATABASE_URI"] = os.environ["DATABASE_URL"]
    else:
        connection = get_secret("sql-connection-string")
        if not connection:
            raise RuntimeError("Missing sql-connection-string in Key Vault.")
        app.config["SQLALCHEMY_DATABASE_URI"] = connection
    app.config["SQLALCHEMY_TRACK_MODIFICATIONS"] = False
    db.init_app(app)

class User(UserMixin, db.Model):
    id = db.Column(db.Integer, primary_key=True)
    username = db.Column(db.String(80), unique=True, nullable=False)
    email = db.Column(db.String(160), unique=True, nullable=False)
    password_hash = db.Column(db.String(255), nullable=False)

class ReadingList(db.Model):
    id = db.Column(db.Integer, primary_key=True)
    user_id = db.Column(db.Integer, db.ForeignKey("user.id"), nullable=False)
    work_key = db.Column(db.String(100), nullable=False)
    title = db.Column(db.String(300), nullable=False)
    author = db.Column(db.String(300), nullable=True)

@login_manager.user_loader
def load_user(user_id):
    return db.session.get(User, int(user_id))

def openlibrary_search(query="", page=1):
    # Search in response-sized pages; do not bulk-harvest Open Library.
    url = "https://openlibrary.org/search.json"
    fields = "key,title,author_name,first_publish_year,cover_i,has_fulltext,ia"
    headers = {
        "User-Agent": f"Project01WebAppSetup/1.0 (contact: {os.environ.get('OPENLIBRARY_CONTACT_EMAIL', 'configure-contact-email@example.com')})"
    }
    response = requests.get(url, params={"q": query or "subject:fiction", "page": page,
                                         "limit": 20, "fields": fields},
                            headers=headers, timeout=20)
    response.raise_for_status()
    return response.json()

@app.route("/")
def index():
    q = request.args.get("q", "").strip()
    page = max(1, request.args.get("page", 1, type=int))
    try:
        data = openlibrary_search(q, page)
        books = data.get("docs", [])
        total = data.get("numFound", data.get("num_found", 0))
    except requests.RequestException:
        books, total = [], 0
        flash("Open Library is temporarily unavailable. Please retry.", "warning")
    return render_template("index.html", books=books, q=q, page=page,
                           total=total, pages=min(50, (total + 19)//20))

@app.route("/register", methods=["GET", "POST"])
def register():
    if request.method == "POST":
        username = request.form.get("username", "").strip()
        email = request.form.get("email", "").strip().lower()
        password = request.form.get("password", "")
        if len(password) < 10:
            flash("Use a password with at least 10 characters.", "danger")
        elif not username or not email:
            flash("Username and email are required.", "danger")
        elif User.query.filter((User.username == username) | (User.email == email)).first():
            flash("That username or email is already registered.", "danger")
        else:
            user = User(username=username, email=email,
                        password_hash=generate_password_hash(password))
            db.session.add(user)
            db.session.commit()
            login_user(user)
            return redirect(url_for("index"))
    return render_template("register.html")

@app.route("/login", methods=["GET", "POST"])
def login():
    if request.method == "POST":
        user = User.query.filter_by(username=request.form.get("username", "").strip()).first()
        if user and check_password_hash(user.password_hash, request.form.get("password", "")):
            login_user(user)
            return redirect(url_for("index"))
        flash("Invalid username or password.", "danger")
    return render_template("login.html")

@app.route("/logout")
@login_required
def logout():
    logout_user()
    return redirect(url_for("index"))

@app.route("/save/<path:work_key>")
@login_required
def save_book(work_key):
    work_key = "/" + work_key.lstrip("/")
    if not work_key.startswith("/works/"):
        abort(400)
    title = request.args.get("title", "Untitled")[:300]
    author = request.args.get("author", "")[:300]
    exists = ReadingList.query.filter_by(user_id=current_user.id, work_key=work_key).first()
    if not exists:
        db.session.add(ReadingList(user_id=current_user.id, work_key=work_key,
                                   title=title, author=author))
        db.session.commit()
    flash("Book added to your reading list.", "success")
    return redirect(url_for("my_books"))

@app.route("/my-books")
@login_required
def my_books():
    books = ReadingList.query.filter_by(user_id=current_user.id).all()
    return render_template("my_books.html", books=books)

@app.route("/read/<path:work_key>")
@login_required
def read_book(work_key):
    work_key = "/" + work_key.lstrip("/")
    if not work_key.startswith("/works/"):
        abort(400)
    # Open Library/Internet Archive determines whether online reading or borrowing is available.
    return redirect("https://openlibrary.org" + work_key)

@app.route("/health")
def health():
    return {"status": "ok"}

configure_database()
with app.app_context():
    # Small, safe schema bootstrap for this training project.
    for attempt in range(8):
        try:
            db.create_all()
            break
        except Exception:
            if attempt == 7:
                raise
            time.sleep(10)

if __name__ == "__main__":
    app.run(host="0.0.0.0", port=8000, debug=True)
