from app.security import hash_password, verify_password


def test_password_hash_roundtrip():
    h = hash_password("correct horse 1")
    assert h.startswith("scrypt$") and "correct" not in h
    assert verify_password("correct horse 1", h)
    assert not verify_password("wrong", h)
    assert not verify_password("x", "garbage")


def test_register_login_me(client):
    r = client.post("/api/v1/auth/register", json={"email": "A@Example.com", "full_name": "A User", "password": "abcd1234"})
    assert r.status_code == 201
    assert r.json()["email"] == "a@example.com" and r.json()["role"] == "customer"
    assert "password" not in r.text
    dup = client.post("/api/v1/auth/register", json={"email": "a@example.com", "full_name": "Dup", "password": "abcd1234"})
    assert dup.status_code == 409
    token = client.post("/api/v1/auth/login", json={"email": "a@example.com", "password": "abcd1234"}).json()["access_token"]
    me = client.get("/api/v1/auth/me", headers={"Authorization": f"Bearer {token}"})
    assert me.json()["full_name"] == "A User"


def test_weak_password_and_bad_login(client):
    weak = client.post("/api/v1/auth/register", json={"email": "b@example.com", "full_name": "B", "password": "short"})
    assert weak.status_code == 422
    bad = client.post("/api/v1/auth/login", json={"email": "nobody@example.com", "password": "whatever1"})
    assert bad.status_code == 401 and bad.json()["detail"] == "Invalid email or password"


def test_protected_routes_need_valid_token(client):
    assert client.get("/api/v1/auth/me").status_code == 401
    assert client.get("/api/v1/auth/me", headers={"Authorization": "Bearer not-a-jwt"}).status_code == 401


def test_request_id_and_health(client):
    r = client.get("/health", headers={"X-Request-ID": "abc123"})
    assert r.json() == {"status": "ok"} and r.headers["X-Request-ID"] == "abc123"
