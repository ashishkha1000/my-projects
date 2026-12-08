from fastapi import APIRouter, HTTPException, Query, status
from sqlalchemy import select
from sqlalchemy.orm import selectinload

from ..deps import DB, AdminUser, CurrentUser
from ..models import TRANSITIONS, CartItem, Order, OrderItem, OrderStatus, Product, Role
from ..pricing import price_lines
from ..schemas import CheckoutIn, OrderOut, StatusIn

router = APIRouter(prefix="/orders", tags=["orders"])


@router.post("/checkout", response_model=OrderOut, status_code=status.HTTP_201_CREATED)
def checkout(body: CheckoutIn, db: DB, user: CurrentUser):
    """Turn the cart into an order in one transaction: check and reserve stock, snapshot prices, clear the cart."""
    cart = db.scalars(select(CartItem).where(CartItem.user_id == user.id).order_by(CartItem.id)).all()
    if not cart:
        raise HTTPException(status.HTTP_400_BAD_REQUEST, "Cart is empty")
    # Lock product rows (Postgres: SELECT ... FOR UPDATE) so concurrent checkouts can't oversell.
    ids = [c.product_id for c in cart]
    products = {p.id: p for p in db.scalars(select(Product).where(Product.id.in_(ids)).with_for_update()).all()}
    problems = []
    for c in cart:
        p = products.get(c.product_id)
        if not p or not p.is_active:
            problems.append(f"product {c.product_id} is no longer available")
        elif p.stock < c.quantity:
            problems.append(f"{p.name}: only {p.stock} left")
    if problems:
        db.rollback()
        raise HTTPException(status.HTTP_409_CONFLICT, "Cannot place order: " + "; ".join(problems))

    totals = price_lines([(products[c.product_id].price_paise, c.quantity) for c in cart])
    order = Order(user_id=user.id, shipping_address=body.shipping_address.strip(), **totals)
    for c in cart:
        p = products[c.product_id]
        p.stock -= c.quantity
        order.items.append(OrderItem(
            product_id=p.id, product_name=p.name, unit_price_paise=p.price_paise,
            quantity=c.quantity, line_total_paise=p.price_paise * c.quantity,
        ))
        db.delete(c)
    db.add(order)
    db.commit()
    db.refresh(order)
    return order


@router.get("", response_model=list[OrderOut])
def list_orders(
    db: DB,
    user: CurrentUser,
    status_filter: OrderStatus | None = Query(None, alias="status"),
    all_users: bool = Query(False, description="Admins only: include every customer's orders"),
):
    stmt = select(Order).options(selectinload(Order.items)).order_by(Order.id.desc())
    if not (all_users and user.role == Role.admin):
        stmt = stmt.where(Order.user_id == user.id)
    if status_filter:
        stmt = stmt.where(Order.status == status_filter)
    return db.scalars(stmt).all()


def _load(db, order_id: int, user) -> Order:
    order = db.get(Order, order_id)
    # 404 (not 403) for other people's orders, so IDs can't be probed.
    if not order or (order.user_id != user.id and user.role != Role.admin):
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Order not found")
    return order


@router.get("/{order_id}", response_model=OrderOut)
def get_order(order_id: int, db: DB, user: CurrentUser):
    return _load(db, order_id, user)


def _transition(db, order: Order, new: OrderStatus) -> Order:
    if new not in TRANSITIONS[order.status]:
        raise HTTPException(status.HTTP_409_CONFLICT, f"Cannot change order from {order.status.value} to {new.value}")
    if new == OrderStatus.cancelled:
        for item in order.items:  # put reserved stock back
            product = db.get(Product, item.product_id)
            if product:
                product.stock += item.quantity
    order.status = new
    db.commit()
    db.refresh(order)
    return order


@router.post("/{order_id}/cancel", response_model=OrderOut)
def cancel_order(order_id: int, db: DB, user: CurrentUser):
    """Customers can cancel their own order until it ships."""
    return _transition(db, _load(db, order_id, user), OrderStatus.cancelled)


@router.patch("/{order_id}/status", response_model=OrderOut)
def set_status(order_id: int, body: StatusIn, db: DB, admin: AdminUser):
    return _transition(db, _load(db, order_id, admin), body.status)
