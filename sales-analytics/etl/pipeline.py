"""Extract -> clean/validate -> transform -> load (SQLite + CSV) with a data-quality report."""
import sqlite3
from pathlib import Path

import pandas as pd


def extract(path: str) -> pd.DataFrame:
    return pd.read_csv(path, dtype=str)


def clean(df: pd.DataFrame) -> tuple[pd.DataFrame, dict]:
    report = {"raw_rows": len(df)}
    df = df.drop_duplicates()
    report["duplicates_removed"] = report["raw_rows"] - len(df)
    df["order_date"] = pd.to_datetime(df["order_date"], format="%Y-%m-%d", errors="coerce")
    df["qty"] = pd.to_numeric(df["qty"], errors="coerce")
    df["unit_price"] = pd.to_numeric(df["unit_price"], errors="coerce").round(2)
    df["region"] = df["region"].str.strip().str.title()
    bad = df["order_date"].isna() | df["qty"].isna() | df["unit_price"].isna() | (df["qty"] <= 0)
    report["invalid_rows_dropped"] = int(bad.sum())
    df = df[~bad].copy()
    df["qty"] = df["qty"].astype(int)
    report["clean_rows"] = len(df)
    return df, report


def transform(df: pd.DataFrame) -> pd.DataFrame:
    df = df.copy()
    df["revenue"] = (df["qty"] * df["unit_price"]).round(2)
    df["month"] = df["order_date"].dt.to_period("M").astype(str)
    return df


def kpis(df: pd.DataFrame) -> dict:
    monthly = df.groupby("month")["revenue"].sum()
    growth = (monthly.iloc[-1] / monthly.iloc[-2] - 1) * 100 if len(monthly) > 1 else 0.0
    return {
        "total_revenue": round(float(df["revenue"].sum()), 2),
        "orders": int(df["order_id"].nunique()),
        "avg_order_value": round(float(df["revenue"].sum() / df["order_id"].nunique()), 2),
        "top_product": df.groupby("product")["revenue"].sum().idxmax(),
        "top_region": df.groupby("region")["revenue"].sum().idxmax(),
        "last_month_growth_pct": round(float(growth), 1),
    }


def load(df: pd.DataFrame, out_dir: str) -> None:
    out = Path(out_dir)
    out.mkdir(parents=True, exist_ok=True)
    df.to_csv(out / "clean_sales.csv", index=False)
    with sqlite3.connect(out / "sales.db") as con:
        df.to_sql("sales", con, if_exists="replace", index=False)


def run(raw: str = "data/raw_sales.csv", out_dir: str = "data") -> tuple[pd.DataFrame, dict]:
    df, report = clean(extract(raw))
    df = transform(df)
    load(df, out_dir)
    return df, {**report, **kpis(df)}


if __name__ == "__main__":
    import json
    print(json.dumps(run()[1], indent=2, default=str))
