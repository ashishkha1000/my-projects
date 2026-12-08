NEW = {"sku": "TEST-001", "name": "Test Product", "category": "Testing", "price_paise": 12345, "stock": 5}


def test_list_search_filter_sort_paginate(client):
    r = client.get("/api/v1/products", params={"size": 3}).json()
    assert r["total"] == 8 and len(r["items"]) == 3 and r["pages"] == 3
    books = client.get("/api/v1/products", params={"category": "books"}).json()
    assert {p["sku"] for p in books["items"]} == {"BK-CLEAN-CODE", "BK-DDIA"}
    found = client.get("/api/v1/products", params={"q": "keyboard"}).json()
    assert [p["sku"] for p in found["items"]] == ["KB-MECH-87"]
    cheap = client.get("/api/v1/products", params={"sort": "price_asc", "max_price": 100000}).json()["items"]
    prices = [p["price_paise"] for p in cheap]
    assert prices == sorted(prices) and max(prices) <= 100000
    out = client.get("/api/v1/products", params={"in_stock": False}).json()
    assert [p["sku"] for p in out["items"]] == ["FT-YOGA-MAT"]
    assert client.get("/api/v1/products/categories").json() == ["Books", "Electronics", "Fitness", "Home"]


def test_only_admin_can_write(client, customer, admin):
    assert client.post("/api/v1/products", json=NEW).status_code == 401
    assert client.post("/api/v1/products", json=NEW, headers=customer).status_code == 403
    created = client.post("/api/v1/products", json=NEW, headers=admin)
    assert created.status_code == 201
    pid = created.json()["id"]
    assert client.post("/api/v1/products", json=NEW, headers=admin).status_code == 409
    patched = client.patch(f"/api/v1/products/{pid}", json={"price_paise": 9999}, headers=admin)
    assert patched.json()["price_paise"] == 9999 and patched.json()["name"] == "Test Product"
    assert client.delete(f"/api/v1/products/{pid}", headers=admin).status_code == 204
    assert client.get(f"/api/v1/products/{pid}").status_code == 404


def test_validation_errors(client, admin):
    bad = dict(NEW, sku="lower case", price_paise=0, stock=-1)
    r = client.post("/api/v1/products", json=bad, headers=admin)
    assert r.status_code == 422
    fields = {e["loc"][-1] for e in r.json()["detail"]}
    assert {"sku", "price_paise", "stock"} <= fields
