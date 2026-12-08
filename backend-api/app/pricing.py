"""Order pricing rules, kept pure so they're easy to test."""
GST_BPS = 1800                     # 18% GST
FREE_SHIPPING_FROM = 49900         # ₹499
SHIPPING_FEE = 4900                # ₹49


def round_half_up(numerator: int, denominator: int) -> int:
    return (2 * numerator + denominator) // (2 * denominator)


def price_lines(lines: list[tuple[int, int]]) -> dict[str, int]:
    """lines: [(unit_price_paise, quantity)] -> subtotal, tax, shipping, total (paise)."""
    subtotal = sum(price * qty for price, qty in lines)
    tax = round_half_up(subtotal * GST_BPS, 10_000)
    shipping = 0 if subtotal == 0 or subtotal >= FREE_SHIPPING_FROM else SHIPPING_FEE
    return {"subtotal_paise": subtotal, "tax_paise": tax, "shipping_paise": shipping, "total_paise": subtotal + tax + shipping}
