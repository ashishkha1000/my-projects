"""Builds a self-contained HTML dashboard (Chart.js via CDN) from the cleaned data."""
import json
from pathlib import Path

from .pipeline import run

TEMPLATE = """<!doctype html><html><head><meta charset="utf-8"><title>Sales Dashboard</title>
<script src="https://cdn.jsdelivr.net/npm/chart.js@4"></script>
<style>body{font-family:system-ui,sans-serif;background:#f5f7fb;margin:0;padding:24px;color:#1d2433}
h1{margin:0 0 16px}.kpis{display:grid;grid-template-columns:repeat(auto-fit,minmax(170px,1fr));gap:12px}
.k{background:#fff;border-radius:12px;padding:14px;box-shadow:0 1px 3px #0001}.k b{display:block;font-size:22px;margin-top:4px}
.grid{display:grid;grid-template-columns:1fr 1fr;gap:16px;margin-top:16px}.card{background:#fff;border-radius:12px;padding:16px;box-shadow:0 1px 3px #0001}
.wide{grid-column:1/-1}small{color:#667}@media(max-width:800px){.grid{grid-template-columns:1fr}}</style></head>
<body><h1>Sales Dashboard 2026</h1><div class="kpis">__KPIS__</div>
<div class="grid"><div class="card wide"><h3>Monthly revenue</h3><canvas id="m" height="90"></canvas></div>
<div class="card"><h3>Revenue by product</h3><canvas id="p"></canvas></div>
<div class="card"><h3>Revenue by region</h3><div style="max-width:340px;margin:auto"><canvas id="r"></canvas></div></div>
<div class="card wide"><h3>Data quality</h3><small>__DQ__</small></div></div>
<script>const D=__DATA__;const inr=v=>'₹'+Math.round(v).toLocaleString('en-IN');
new Chart(m,{type:'line',data:{labels:D.month.l,datasets:[{data:D.month.v,borderColor:'#3b5bdb',fill:true,backgroundColor:'#3b5bdb22',tension:.3}]},options:{plugins:{legend:{display:false}},scales:{y:{ticks:{callback:inr}}}}});
new Chart(p,{type:'bar',data:{labels:D.prod.l,datasets:[{data:D.prod.v,backgroundColor:'#3b5bdb'}]},options:{indexAxis:'y',plugins:{legend:{display:false}},scales:{x:{ticks:{callback:inr}}}}});
new Chart(r,{type:'doughnut',data:{labels:D.reg.l,datasets:[{data:D.reg.v,backgroundColor:['#3b5bdb','#12b886','#fab005','#fa5252']}]}});
</script></body></html>"""


def series(s):
    return {"l": list(s.index), "v": [round(float(x), 2) for x in s.values]}


def build(out: str = "report/dashboard.html") -> str:
    df, info = run()
    data = {"month": series(df.groupby("month")["revenue"].sum()),
            "prod": series(df.groupby("product")["revenue"].sum().sort_values(ascending=False)),
            "reg": series(df.groupby("region")["revenue"].sum())}
    def fmt(v):
        """Indian digit grouping: 5,81,59,558"""
        s = f"{round(v):d}"
        head, tail = s[:-3], s[-3:]
        groups = []
        while len(head) > 2:
            groups.insert(0, head[-2:]); head = head[:-2]
        return "₹" + ",".join(([head] if head else []) + groups + [tail])
    cards = [("Total revenue", fmt(info["total_revenue"])), ("Orders", f"{info['orders']:,}"),
             ("Avg order value", fmt(info["avg_order_value"])), ("Top product", info["top_product"]),
             ("Top region", info["top_region"]), ("Last month growth", f"{info['last_month_growth_pct']}%")]
    dq = (f"{info['raw_rows']} raw rows → removed {info['duplicates_removed']} duplicates, "
          f"dropped {info['invalid_rows_dropped']} invalid rows → {info['clean_rows']} clean rows.")
    html = (TEMPLATE.replace("__KPIS__", "".join(f'<div class="k"><small>{a}</small><b>{b}</b></div>' for a, b in cards))
            .replace("__DQ__", dq).replace("__DATA__", json.dumps(data)))
    Path(out).parent.mkdir(parents=True, exist_ok=True)
    Path(out).write_text(html, encoding="utf-8")
    return out


if __name__ == "__main__":
    print(build())
