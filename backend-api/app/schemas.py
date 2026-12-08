from datetime import datetime

from pydantic import BaseModel, ConfigDict, EmailStr, Field, field_validator

from .models import OrderStatus, Role


class ORM(BaseModel):
    model_config = ConfigDict(from_attributes=True)


# ---------- auth ----------
class RegisterIn(BaseModel):
    email: EmailStr
    full_name: str = Field(min_length=2, max_length=120)
    password: str = Field(min_length=8, max_length=128)

    @field_validator("password")
    @classmethod
    def strong_password(cls, v: str) -> str:
        if not (any(c.isdigit() for c in v) and any(c.isalpha() for c in v)):
            raise ValueError("Password must contain letters and digits")
        return v


class LoginIn(BaseModel):
    email: EmailStr
    password: str


class TokenOut(BaseModel):
    access_token: str
    token_type: str = "bearer"
    expires_in: int


class UserOut(ORM):
    id: int
    email: EmailStr
    full_name: str
    role: Role
    created_at: datetime


# ---------- products ----------
class ProductIn(BaseModel):
    sku: str = Field(min_length=3, max_length=40, pattern=r"^[A-Z0-9-]+$")
    name: str = Field(min_length=2, max_length=160)
    description: str = Field(default="", max_length=4000)
    category: str = Field(min_length=2, max_length=60)
    price_paise: int = Field(gt=0, le=10_000_000_00, description="Price in paise (₹1 = 100)")
    stock: int = Field(ge=0, le=1_000_000)
    is_active: bool = True


class ProductPatch(BaseModel):
    name: str | None = Field(default=None, min_length=2, max_length=160)
    description: str | None = Field(default=None, max_length=4000)
    category: str | None = Field(default=None, min_length=2, max_length=60)
    price_paise: int | None = Field(default=None, gt=0, le=10_000_000_00)
    stock: int | None = Field(default=None, ge=0, le=1_000_000)
    is_active: bool | None = None


class ProductOut(ORM):
    id: int
    sku: str
    name: str
    description: str
    category: str
    price_paise: int
    stock: int
    is_active: bool


class Page(BaseModel):
    items: list[ProductOut]
    total: int
    page: int
    size: int
    pages: int


# ---------- cart ----------
class CartItemIn(BaseModel):
    product_id: int
    quantity: int = Field(gt=0, le=100)


class CartLine(BaseModel):
    product_id: int
    name: str
    unit_price_paise: int
    quantity: int
    line_total_paise: int
    in_stock: bool


class CartOut(BaseModel):
    items: list[CartLine]
    subtotal_paise: int
    tax_paise: int
    shipping_paise: int
    total_paise: int


# ---------- orders ----------
class CheckoutIn(BaseModel):
    shipping_address: str = Field(min_length=10, max_length=500)


class OrderItemOut(ORM):
    product_id: int
    product_name: str
    unit_price_paise: int
    quantity: int
    line_total_paise: int


class OrderOut(ORM):
    id: int
    status: OrderStatus
    subtotal_paise: int
    tax_paise: int
    shipping_paise: int
    total_paise: int
    shipping_address: str
    created_at: datetime
    items: list[OrderItemOut]


class StatusIn(BaseModel):
    status: OrderStatus
