# Sales Analytics — ETL Pipeline + Dashboard

An end-to-end data project. It turns a messy raw sales export into clean data, a SQLite warehouse table, KPIs and an interactive HTML dashboard.

## Pipeline
| Step | What happens |
|---|---|
| Extract | Reads raw CSV (2,040 rows, generated with realistic dirt) |
| Clean | Removes duplicates, rejects invalid dates, blank or negative quantities and bad prices, normalises region names |
| Transform | Revenue per line, monthly periods |
| Load | `data/clean_sales.csv` and a `sales` table in `data/sales.db` (SQLite) |
| Report | KPIs (revenue, orders, AOV, top product and region, month-on-month growth), plus a data-quality summary and a Chart.js dashboard |

## Run
```bash
pip install -r requirements.txt
python -m etl.generate     # creates data/raw_sales.csv
python -m etl.pipeline     # cleans + loads, prints KPIs and data-quality report
python -m etl.report       # writes report/dashboard.html
pytest
```

<img src="screenshots/dashboard.png" width="720"/>
