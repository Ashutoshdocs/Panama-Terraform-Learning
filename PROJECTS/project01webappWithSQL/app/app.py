import logging
import os
import re
import secrets
import time
from pathlib import Path

import requests
from azure.identity import DefaultAzureCredential
from azure.keyvault.secrets import SecretClient
from flask import Flask, abort, flash, redirect, render_template, request, url_for
from flask_login import (LoginManager, UserMixin, current_user, login_required,
                         login_user, logout_user)
from flask_sqlalchemy import SQLAlchemy
from flask_wtf.csrf import CSRFError, CSRFProtect
from sqlalchemy import text
from sqlalchemy.exc import IntegrityError
from werkzeug.security import check_password_hash, generate_password_hash

logging.basicConfig(level=logging.INFO)
logging.getLogger("azure").setLevel(logging.WARNING)
log = logging.getLogger("library")

KEY_VAULT_URI = os.environ.get("KEY_VAULT_URI")
MAX_PAGES = 50
WORK_KEY = re.compile(r"/works/OL\d+W")

# Written into the package by the deploy workflow, so it can tell when the new build is live.
_version_file = Path(__file__).with_name("VERSION")
VERSION = _version_file.read_text().strip() if _version_file.exists() else "local"

app = Flask(__name__)
db = SQLAlchemy()
csrf = CSRFProtect()
login_manager = LoginManager()
login_manager.login_view = "login"
login_manager.login_message_category = "warning"


def retry(action, what, attempts=8, delay=10):
    """Azure role assignments and private DNS can take a few minutes on first deploy."""
    for attempt in range(1, attempts + 1):
        try:
            return action()
        except Exception as exc:
            if attempt == attempts:
                raise
            log.warning("%s not ready (attempt %d/%d): %s", what, attempt, attempts,
                        type(exc).__name__)
            time.sleep(delay)


def get_secret(name):
    """Read from Key Vault in Azure, or from an environment variable elsewhere."""
    if not KEY_VAULT_URI:
        return os.environ.get(name.upper().replace("-", "_"))
    client = SecretClient(vault_url=KEY_VAULT_URI, credential=DefaultAzureCredential())
    return retry(lambda: client.get_secret(name).value, f"Key Vault secret {name}")


def match_installed_driver(url):
    """Use ODBC Driver 17 if the App Service image has it but not Driver 18."""
    if not url.startswith("mssql+pyodbc"):
        return url
    import pyodbc
    drivers = pyodbc.drivers()
    log.info("Installed ODBC drivers: %s", drivers)
    if "ODBC Driver 18 for SQL Server" in drivers:
        return url
    if "ODBC Driver 17 for SQL Server" in drivers:
        return url.replace("ODBC+Driver+18", "ODBC+Driver+17")
    raise RuntimeError(f"No SQL Server ODBC driver in this image (found: {drivers}). "
                       "Keep python_version on 3.12 in infra/main.tf.")


def configure():
    secret_key = get_secret("flask-secret-key")
    if not secret_key:
        secret_key = secrets.token_hex(32)
        log.warning("FLASK_SECRET_KEY is not set; using a temporary key.")

    url = os.environ.get("DATABASE_URL") or get_secret("sql-connection-string")
    if not url:
        raise RuntimeError("Missing sql-connection-string.")

    app.config.update(
        SECRET_KEY=secret_key,
        SESSION_COOKIE_HTTPONLY=True,
        SESSION_COOKIE_SAMESITE="Lax",
        SESSION_COOKIE_SECURE=bool(KEY_VAULT_URI),
        MAX_CONTENT_LENGTH=64 * 1024,
        SQLALCHEMY_DATABASE_URI=match_installed_driver(url),
        # Azure SQL drops idle connections; check them before use.
        SQLALCHEMY_ENGINE_OPTIONS={"pool_pre_ping": True, "pool_recycle": 1500},
    )
    db.init_app(app)
    csrf.init_app(app)
    login_manager.init_app(app)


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


@app.after_request
def security_headers(response):
    response.headers.setdefault("X-Content-Type-Options", "nosniff")
    response.headers.setdefault("X-Frame-Options", "DENY")
    response.headers.setdefault("Referrer-Policy", "strict-origin-when-cross-origin")
    return response


@app.errorhandler(CSRFError)
def csrf_failed(_error):
    flash("That page had expired. Please try again.", "warning")
    return redirect(url_for("index"))


def clean_work_key(work_key):
    work_key = "/" + work_key.lstrip("/")
    if not WORK_KEY.fullmatch(work_key):
        abort(400)
    return work_key


def openlibrary_search(query="", page=1):
    # Search in response-sized pages; do not bulk-harvest Open Library.
    contact = os.environ.get("OPENLIBRARY_CONTACT_EMAIL", "configure-contact-email@example.com")
    response = requests.get(
        "https://openlibrary.org/search.json",
        params={"q": query or "subject:fiction", "page": page, "limit": 20,
                "fields": "key,title,author_name,first_publish_year,cover_i"},
        headers={"User-Agent": f"Project01WebAppSetup/2.0 (contact: {contact})"},
        timeout=20)
    response.raise_for_status()
    return response.json()


@app.route("/")
def index():
    q = request.args.get("q", "").strip()[:200]
    page = min(MAX_PAGES, max(1, request.args.get("page", 1, type=int)))
    try:
        data = openlibrary_search(q, page)
        books = data.get("docs", [])
        total = data.get("numFound", data.get("num_found", 0))
    except requests.RequestException:
        books, total = [], 0
        flash("Open Library is temporarily unavailable. Please retry.", "warning")
    return render_template("index.html", books=books, q=q, page=page,
                           total=total, pages=min(MAX_PAGES, (total + 19) // 20))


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
        elif len(username) > 80 or len(email) > 160:
            flash("That username or email is too long.", "danger")
        else:
            user = User(username=username, email=email,
                        password_hash=generate_password_hash(password))
            db.session.add(user)
            try:
                db.session.commit()
            except IntegrityError:
                db.session.rollback()
                flash("That username or email is already registered.", "danger")
            else:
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


@app.post("/logout")
@login_required
def logout():
    logout_user()
    return redirect(url_for("index"))


@app.post("/save/<path:work_key>")
@login_required
def save_book(work_key):
    work_key = clean_work_key(work_key)
    title = request.form.get("title", "").strip()[:300] or "Untitled"
    author = request.form.get("author", "").strip()[:300]
    if not ReadingList.query.filter_by(user_id=current_user.id, work_key=work_key).first():
        db.session.add(ReadingList(user_id=current_user.id, work_key=work_key,
                                   title=title, author=author))
        db.session.commit()
    flash("Book added to your reading list.", "success")
    return redirect(url_for("my_books"))


@app.post("/remove/<int:book_id>")
@login_required
def remove_book(book_id):
    book = ReadingList.query.filter_by(id=book_id, user_id=current_user.id).first_or_404()
    db.session.delete(book)
    db.session.commit()
    flash("Book removed from your reading list.", "success")
    return redirect(url_for("my_books"))


@app.route("/my-books")
@login_required
def my_books():
    books = ReadingList.query.filter_by(user_id=current_user.id).all()
    return render_template("my_books.html", books=books)


@app.route("/read/<path:work_key>")
@login_required
def read_book(work_key):
    # Open Library/Internet Archive determines whether online reading or borrowing is available.
    return redirect("https://openlibrary.org" + clean_work_key(work_key))


@app.route("/health")
def health():
    """Process is up. Used by the App Service health check."""
    return {"status": "ok", "version": VERSION}


@app.route("/ready")
def ready():
    """Database is reachable too. Used by the deploy workflow."""
    try:
        db.session.execute(text("SELECT 1"))
    except Exception:
        log.exception("Database check failed")
        return {"status": "database unavailable", "version": VERSION}, 503
    return {"status": "ready", "version": VERSION}


configure()
with app.app_context():
    # Small, safe schema bootstrap for this training project.
    retry(db.create_all, "Database")

if __name__ == "__main__":
    app.run(host="127.0.0.1", port=8000)
