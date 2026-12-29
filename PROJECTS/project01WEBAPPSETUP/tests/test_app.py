import os
import re
import sys
import tempfile
from pathlib import Path

import pytest
import requests

os.environ.pop("KEY_VAULT_URI", None)
os.environ["DATABASE_URL"] = "sqlite:///" + os.path.join(tempfile.mkdtemp(), "test.db")
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "app"))

import app as library  # noqa: E402

BOOK = {"key": "/works/OL1W", "title": "Tom & \"Huck\"", "author_name": ["A. Writer"]}


@pytest.fixture
def client(monkeypatch):
    monkeypatch.setattr(library, "openlibrary_search",
                        lambda q="", page=1: {"docs": [BOOK], "numFound": 5000})
    with library.app.app_context():
        library.db.drop_all()
        library.db.create_all()
    return library.app.test_client()


def post(client, url, page="/login", **data):
    token = re.search(r'name="csrf_token" value="([^"]+)"', client.get(page).text).group(1)
    return client.post(url, data={"csrf_token": token, **data}, follow_redirects=True)


def register(client, name="reader"):
    return post(client, "/register", "/register", username=name, email=f"{name}@example.com",
                password="long-password")


def test_health_and_ready(client):
    assert client.get("/health").json["status"] == "ok"
    assert client.get("/ready").status_code == 200


def test_search_page(client):
    page = client.get("/?q=twain&page=999")
    assert page.status_code == 200
    assert "Page 50" in page.text


def test_search_survives_openlibrary_outage(client, monkeypatch):
    def down(*_args):
        raise requests.ConnectionError
    monkeypatch.setattr(library, "openlibrary_search", down)
    page = client.get("/")
    assert page.status_code == 200
    assert "temporarily unavailable" in page.text


def test_register_save_remove_logout_login(client):
    assert "Logout" in register(client).text
    saved = post(client, "/save/works/OL1W", "/", title=BOOK["title"], author="A. Writer")
    assert "Tom &amp; &#34;Huck&#34;" in saved.text
    assert client.get("/read/works/OL1W").location == "https://openlibrary.org/works/OL1W"
    assert "not saved any books" in post(client, "/remove/1", "/my-books").text
    assert "Login" in post(client, "/logout", "/").text
    assert "Logout" in post(client, "/login", username="reader", password="long-password").text


def test_duplicate_user_is_rejected(client):
    register(client)
    post(client, "/logout", "/")
    assert "already registered" in register(client).text


def test_cannot_remove_another_users_book(client):
    register(client, "first")
    post(client, "/save/works/OL1W", "/", title="Mine")
    post(client, "/logout", "/")
    register(client, "second")
    assert post(client, "/remove/1", "/").status_code == 404


def test_post_without_csrf_token_changes_nothing(client):
    client.post("/register", data={"username": "x", "email": "x@example.com",
                                   "password": "long-password"})
    with library.app.app_context():
        assert library.User.query.count() == 0


def test_bad_work_key_is_rejected(client):
    register(client)
    assert client.get("/read/works/../evil").status_code in (400, 404)
    assert client.get("/read/authors/OL1A").status_code == 400
