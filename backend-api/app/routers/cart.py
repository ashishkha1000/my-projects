from fastapi import APIRouter, HTTPException, Response, status
from sqlalchemy import select

from ..deps import DB, CurrentUser
from ..models import CartItem, Product
from ..pricing import price_lines
from ..schemas import CartItemIn, CartLine, CartOut

router = APIRouter(prefix="/cart", tags=["cart"])


def build_cart(user) -> CartOut:
    lines = [
        CartLine(
            product_id=ci.product_id,
            name=ci.product.name,
            unit_price_paise=ci.product.price_paise,
            quantity=ci.quantity,
            line_total_paise=ci.product.price_paise * ci.quantity,
            in_stock=ci.product.is_active and ci.product.stock >= ci.quantity,
        )
        for ci in sorted(user.cart_items, key=lambda c: c.id)
    ]
    totals = price_lines([(line.unit_price_paise, line.quantity) for line in lines])
    return CartOut(items=lines, **totals)


@router.get("", response_model=CartOut)
def get_cart(user: CurrentUser):
    return build_cart(user)


@router.put("/items", response_model=CartOut)
def set_item(body: CartItemIn, db: DB, user: CurrentUser):
    """Add a product or set its quantity (idempotent)."""
    product = db.get(Product, body.product_id)
    if not product or not product.is_active:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Product not found")
    if body.quantity > product.stock:
        raise HTTPException(status.HTTP_409_CONFLICT, f"Only {product.stock} in stock")
    item = db.scalar(select(CartItem).where(CartItem.user_id == user.id, CartItem.product_id == product.id))
    if item:
        item.quantity = body.quantity
    else:
        db.add(CartItem(user_id=user.id, product_id=product.id, quantity=body.quantity))
    db.commit()
    db.refresh(user)
    return build_cart(user)


@router.delete("/items/{product_id}", response_model=CartOut)
def remove_item(product_id: int, db: DB, user: CurrentUser):
    item = db.scalar(select(CartItem).where(CartItem.user_id == user.id, CartItem.product_id == product_id))
    if not item:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Item not in cart")
    db.delete(item)
    db.commit()
    db.refresh(user)
    return build_cart(user)


@router.delete("", status_code=status.HTTP_204_NO_CONTENT)
def clear_cart(db: DB, user: CurrentUser):
    for item in list(user.cart_items):
        db.delete(item)
    db.commit()
    return Response(status_code=status.HTTP_204_NO_CONTENT)
