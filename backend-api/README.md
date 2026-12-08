# ShopCore API — E-commerce Backend (FastAPI)

A production-style REST API for an online store, with JWT auth, roles, product catalogue, cart, transactional checkout and order lifecycle.

## Highlights
- **FastAPI + SQLAlchemy 2.0**: SQLite for development, **PostgreSQL** via Docker Compose
- **Auth**: JWT access tokens, scrypt password hashing, `customer` and `admin` roles
- **Products**: search, filter, sort and pagination; admin CRUD with soft delete
- **Cart → Checkout** in one DB transaction with row locks (`SELECT … FOR UPDATE`) so stock can't oversell
- **Orders**: prices snapshotted at checkout, 18% GST, free shipping above ₹499; status follows a state machine (`pending → paid → shipped → delivered`); cancelling restocks items
- Request-ID middleware, health check, auto-generated **Swagger / OpenAPI docs**
- **13 pytest tests** covering auth, permissions, stock races, pricing and status transitions

## Run
```bash
pip install -r requirements.txt
uvicorn app.main:app --reload        # http://localhost:8000/docs
# or
docker compose up --build            # API + Postgres 16
pytest                               # needs requirements-dev.txt
```
Seed admin: `admin@shopcore.dev` / `Admin@12345` (development only; change it via `.env`).

## Screenshot
<img src="screenshots/swagger.png" width="640"/>
