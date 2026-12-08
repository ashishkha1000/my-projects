"""Creates the admin account and a demo catalogue on first start."""
from sqlalchemy import select
from sqlalchemy.orm import Session

from .config import get_settings
from .models import Product, Role, User
from .security import hash_password

DEMO_PRODUCTS = [
    ("KB-MECH-87", "Mechanical Keyboard 87-key", "Hot-swappable switches, PBT keycaps, USB-C.", "Electronics", 459900, 25),
    ("MS-ERGO-01", "Ergonomic Wireless Mouse", "Vertical grip, 4000 DPI, silent clicks.", "Electronics", 189900, 40),
    ("HP-ANC-300", "Noise-Cancelling Headphones", "40 h battery, multipoint Bluetooth.", "Electronics", 899900, 12),
    ("BK-CLEAN-CODE", "Clean Architecture (paperback)", "Software design principles.", "Books", 64900, 30),
    ("BK-DDIA", "Designing Data-Intensive Applications", "Distributed systems classic.", "Books", 129900, 18),
    ("HM-DESK-LAMP", "LED Desk Lamp", "Adjustable colour temperature, USB charging port.", "Home", 149900, 35),
    ("HM-MUG-350", "Ceramic Coffee Mug 350 ml", "Dishwasher safe.", "Home", 39900, 100),
    ("FT-YOGA-MAT", "Yoga Mat 6 mm", "Non-slip, with carry strap.", "Fitness", 99900, 0),
]


def seed(db: Session) -> None:
    s = get_settings()
    if not db.scalar(select(User).where(User.email == s.admin_email)):
        db.add(User(email=s.admin_email, full_name="Store Admin", password_hash=hash_password(s.admin_password), role=Role.admin))
    if s.seed_demo_data and not db.scalar(select(Product).limit(1)):
        for sku, name, desc, cat, price, stock in DEMO_PRODUCTS:
            db.add(Product(sku=sku, name=name, description=desc, category=cat, price_paise=price, stock=stock))
    db.commit()
