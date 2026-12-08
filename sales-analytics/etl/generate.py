"""Generates a realistic, deliberately messy raw sales CSV (duplicates, bad dates, blanks, mixed case)."""
import csv
import random
from datetime import date, timedelta

REGIONS = ["North", "South", "East", "West"]
PRODUCTS = {"Laptop": 55000, "Phone": 22000, "Headphones": 3500, "Monitor": 14000, "Keyboard": 1800}


def generate(path: str, n: int = 2000, seed: int = 7) -> None:
    rnd = random.Random(seed)
    start = date(2026, 1, 1)
    rows = []
    for i in range(n):
        p = rnd.choice(list(PRODUCTS))
        d = start + timedelta(days=rnd.randrange(365))
        rows.append({
            "order_id": f"ORD{10000 + i}",
            "order_date": d.isoformat() if rnd.random() > 0.02 else "31/02/2026",
            "region": rnd.choice(REGIONS).upper() if rnd.random() < 0.1 else rnd.choice(REGIONS),
            "product": p,
            "qty": rnd.choice([1, 1, 1, 2, 3]) if rnd.random() > 0.01 else "",
            "unit_price": PRODUCTS[p] * rnd.uniform(0.9, 1.05),
        })
    rows += rnd.sample(rows, 40)  # duplicate rows
    with open(path, "w", newline="") as f:
        w = csv.DictWriter(f, fieldnames=rows[0].keys())
        w.writeheader()
        w.writerows(rows)


if __name__ == "__main__":
    generate("data/raw_sales.csv")
