from app.pricing import price_lines

ADDR = {"shipping_address": "12 MG Road, Bengaluru 560001"}


def pid(client, sku):
    return next(p["id"] for p in client.get("/api/v1/products", params={"q": sku}).json()["items"])


def test_pricing_rules():
    assert price_lines([(39900, 1)]) == {"subtotal_paise": 39900, "tax_paise": 7182, "shipping_paise": 4900, "total_paise": 51982}
    assert price_lines([(49900, 1)])["shipping_paise"] == 0
    assert price_lines([])["total_paise"] == 0
    assert price_lines([(5, 1)])["tax_paise"] == 1  # 0.9 paise rounds half up to 1


def test_cart_and_checkout_reserves_stock(client, customer):
    kb, mug = pid(client, "KB-MECH-87"), pid(client, "HM-MUG-350")
    client.put("/api/v1/cart/items", json={"product_id": kb, "quantity": 2}, headers=customer)
    cart = client.put("/api/v1/cart/items", json={"product_id": mug, "quantity": 3}, headers=customer).json()
    assert cart["subtotal_paise"] == 2 * 459900 + 3 * 39900
    assert cart["total_paise"] == cart["subtotal_paise"] + cart["tax_paise"]  # free shipping
    order = client.post("/api/v1/orders/checkout", json=ADDR, headers=customer)
    assert order.status_code == 201
    o = order.json()
    assert o["status"] == "pending" and len(o["items"]) == 2 and o["total_paise"] == cart["total_paise"]
    assert client.get(f"/api/v1/products/{kb}").json()["stock"] == 23
    assert client.get("/api/v1/cart", headers=customer).json()["items"] == []
    assert client.post("/api/v1/orders/checkout", json=ADDR, headers=customer).status_code == 400


def test_cannot_oversell(client, customer, admin):
    hp = pid(client, "HP-ANC-300")
    assert client.put("/api/v1/cart/items", json={"product_id": hp, "quantity": 13}, headers=customer).status_code == 409
    client.put("/api/v1/cart/items", json={"product_id": hp, "quantity": 10}, headers=customer)
    client.patch(f"/api/v1/products/{hp}", json={"stock": 4}, headers=admin)  # stock drops after it was carted
    r = client.post("/api/v1/orders/checkout", json=ADDR, headers=customer)
    assert r.status_code == 409 and "only 4 left" in r.json()["detail"]
    assert client.get(f"/api/v1/products/{hp}").json()["stock"] == 4


def test_price_snapshot_survives_product_edit(client, customer, admin):
    lamp = pid(client, "HM-DESK-LAMP")
    client.put("/api/v1/cart/items", json={"product_id": lamp, "quantity": 1}, headers=customer)
    order = client.post("/api/v1/orders/checkout", json=ADDR, headers=customer).json()
    client.patch(f"/api/v1/products/{lamp}", json={"price_paise": 1, "name": "Renamed"}, headers=admin)
    again = client.get(f"/api/v1/orders/{order['id']}", headers=customer).json()
    assert again["items"][0]["unit_price_paise"] == 149900 and again["items"][0]["product_name"] == "LED Desk Lamp"


def test_status_workflow_cancel_restocks_and_privacy(client, customer, admin):
    mouse = pid(client, "MS-ERGO-01")
    client.put("/api/v1/cart/items", json={"product_id": mouse, "quantity": 5}, headers=customer)
    oid = client.post("/api/v1/orders/checkout", json=ADDR, headers=customer).json()["id"]
    assert client.get(f"/api/v1/products/{mouse}").json()["stock"] == 35
    # another customer can't see it
    client.post("/api/v1/auth/register", json={"email": "z@example.com", "full_name": "Zed", "password": "zzzz1111"})
    tok = client.post("/api/v1/auth/login", json={"email": "z@example.com", "password": "zzzz1111"}).json()["access_token"]
    assert client.get(f"/api/v1/orders/{oid}", headers={"Authorization": f"Bearer {tok}"}).status_code == 404
    # customer can't change status; admin moves it along; illegal jumps are rejected
    assert client.patch(f"/api/v1/orders/{oid}/status", json={"status": "paid"}, headers=customer).status_code == 403
    assert client.patch(f"/api/v1/orders/{oid}/status", json={"status": "delivered"}, headers=admin).status_code == 409
    assert client.patch(f"/api/v1/orders/{oid}/status", json={"status": "paid"}, headers=admin).json()["status"] == "paid"
    cancelled = client.post(f"/api/v1/orders/{oid}/cancel", headers=customer)
    assert cancelled.json()["status"] == "cancelled"
    assert client.get(f"/api/v1/products/{mouse}").json()["stock"] == 40
    assert client.post(f"/api/v1/orders/{oid}/cancel", headers=customer).status_code == 409
    mine = client.get("/api/v1/orders", params={"status": "cancelled"}, headers=customer).json()
    assert [o["id"] for o in mine] == [oid]
    everyone = client.get("/api/v1/orders", params={"all_users": True}, headers=admin).json()
    assert any(o["id"] == oid for o in everyone)
