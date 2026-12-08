import os
import tempfile

_db = os.path.join(tempfile.mkdtemp(), "test.db")
os.environ["DATABASE_URL"] = "sqlite:///" + _db
os.environ["JWT_SECRET"] = "test-secret-with-enough-length-for-hs256!"
os.environ["SEED_DEMO_DATA"] = "true"

import pytest  # noqa: E402
from fastapi.testclient import TestClient  # noqa: E402

from app.db import Base, SessionLocal, engine  # noqa: E402
from app.main import app  # noqa: E402
from app.seed import seed  # noqa: E402

ADMIN = {"email": "admin@shopcore.dev", "password": "Admin@12345"}


@pytest.fixture()
def client():
    Base.metadata.drop_all(engine)
    Base.metadata.create_all(engine)
    with SessionLocal() as db:
        seed(db)
    with TestClient(app) as c:
        yield c


def auth_header(client, email, password):
    r = client.post("/api/v1/auth/login", json={"email": email, "password": password})
    assert r.status_code == 200, r.text
    return {"Authorization": "Bearer " + r.json()["access_token"]}


@pytest.fixture()
def admin(client):
    return auth_header(client, **ADMIN)


@pytest.fixture()
def customer(client):
    body = {"email": "riya@example.com", "full_name": "Riya Kapoor", "password": "secret123"}
    assert client.post("/api/v1/auth/register", json=body).status_code == 201
    return auth_header(client, body["email"], body["password"])
