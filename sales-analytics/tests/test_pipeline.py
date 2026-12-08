import pandas as pd

from etl.pipeline import clean, kpis, transform


def raw():
    return pd.DataFrame({
        "order_id": ["A", "A", "B", "C", "D"],
        "order_date": ["2026-01-05", "2026-01-05", "31/02/2026", "2026-02-10", "2026-02-11"],
        "region": ["north", "north", "South", " EAST ", "West"],
        "product": ["Phone", "Phone", "Laptop", "Laptop", "Phone"],
        "qty": ["2", "2", "1", "1", ""],
        "unit_price": ["100", "100", "500", "500", "100"],
    })


def test_clean_removes_duplicates_and_invalid():
    df, rep = clean(raw())
    assert rep == {"raw_rows": 5, "duplicates_removed": 1, "invalid_rows_dropped": 2, "clean_rows": 2}
    assert set(df["region"]) == {"North", "East"}


def test_transform_and_kpis():
    df = transform(clean(raw())[0])
    assert list(df["revenue"]) == [200.0, 500.0]
    k = kpis(df)
    assert k["total_revenue"] == 700.0 and k["top_product"] == "Laptop"
    assert k["last_month_growth_pct"] == 150.0
