import math
from typing import Literal

from fastapi import APIRouter, HTTPException, Query, Response, status
from sqlalchemy import func, or_, select

from ..deps import DB, AdminUser
from ..models import Product
from ..schemas import Page, ProductIn, ProductOut, ProductPatch

router = APIRouter(prefix="/products", tags=["products"])

SORTS = {
    "newest": Product.id.desc(),
    "price_asc": Product.price_paise.asc(),
    "price_desc": Product.price_paise.desc(),
    "name": Product.name.asc(),
}


@router.get("", response_model=Page)
def list_products(
    db: DB,
    q: str | None = Query(None, max_length=100, description="Search name, description or SKU"),
    category: str | None = None,
    min_price: int | None = Query(None, ge=0),
    max_price: int | None = Query(None, ge=0),
    in_stock: bool | None = None,
    sort: Literal["newest", "price_asc", "price_desc", "name"] = "newest",
    page: int = Query(1, ge=1),
    size: int = Query(20, ge=1, le=100),
):
    stmt = select(Product).where(Product.is_active.is_(True))
    if q:
        like = f"%{q.strip()}%"
        stmt = stmt.where(or_(Product.name.ilike(like), Product.description.ilike(like), Product.sku.ilike(like)))
    if category:
        stmt = stmt.where(func.lower(Product.category) == category.lower())
    if min_price is not None:
        stmt = stmt.where(Product.price_paise >= min_price)
    if max_price is not None:
        stmt = stmt.where(Product.price_paise <= max_price)
    if in_stock is not None:
        stmt = stmt.where(Product.stock > 0 if in_stock else Product.stock == 0)
    total = db.scalar(select(func.count()).select_from(stmt.subquery()))
    items = db.scalars(stmt.order_by(SORTS[sort], Product.id).offset((page - 1) * size).limit(size)).all()
    return Page(items=items, total=total, page=page, size=size, pages=math.ceil(total / size) if total else 0)


@router.get("/categories", response_model=list[str])
def categories(db: DB):
    return db.scalars(select(Product.category).where(Product.is_active.is_(True)).distinct().order_by(Product.category)).all()


@router.get("/{product_id}", response_model=ProductOut)
def get_product(product_id: int, db: DB):
    product = db.get(Product, product_id)
    if not product or not product.is_active:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Product not found")
    return product


@router.post("", response_model=ProductOut, status_code=status.HTTP_201_CREATED)
def create_product(body: ProductIn, db: DB, _: AdminUser):
    if db.scalar(select(Product).where(Product.sku == body.sku)):
        raise HTTPException(status.HTTP_409_CONFLICT, f"SKU {body.sku} already exists")
    product = Product(**body.model_dump())
    db.add(product)
    db.commit()
    db.refresh(product)
    return product


@router.patch("/{product_id}", response_model=ProductOut)
def update_product(product_id: int, body: ProductPatch, db: DB, _: AdminUser):
    product = db.get(Product, product_id)
    if not product:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Product not found")
    for key, value in body.model_dump(exclude_unset=True).items():
        setattr(product, key, value)
    db.commit()
    db.refresh(product)
    return product


@router.delete("/{product_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_product(product_id: int, db: DB, _: AdminUser):
    """Soft delete: past orders keep referring to the product."""
    product = db.get(Product, product_id)
    if not product:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Product not found")
    product.is_active = False
    db.commit()
    return Response(status_code=status.HTTP_204_NO_CONTENT)
