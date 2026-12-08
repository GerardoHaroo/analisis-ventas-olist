"""Perfilado de los CSV de Olist en data/raw (solo biblioteca estándar).

Uso: python -I src/perfilado.py [ruta_raw] > salida.md
Por archivo: filas, columnas, nulos, distintos y rango (min/max) por columna;
y conteos de order_status y payment_type.
"""
import csv
import sys
from collections import Counter
from pathlib import Path

sys.stdout.reconfigure(encoding="utf-8")
raw = Path(sys.argv[1] if len(sys.argv) > 1 else "data/raw")
CATEG = {"olist_orders_dataset.csv": ["order_status"],
         "olist_order_payments_dataset.csv": ["payment_type", "payment_installments"]}


def num(v):
    try:
        return float(v)
    except ValueError:
        return None


for f in sorted(raw.glob("*.csv")):
    with f.open(encoding="utf-8", newline="") as fh:
        rd = csv.DictReader(fh)
        cols = rd.fieldnames
        nulls = Counter(); vals = {c: set() for c in cols}
        mn = {}; mx = {}; cnt = {c: Counter() for c in CATEG.get(f.name, [])}
        n = 0
        for row in rd:
            n += 1
            for c in cols:
                v = row[c]
                if v == "":
                    nulls[c] += 1
                    continue
                if len(vals[c]) <= 100000:
                    vals[c].add(v)
                k = num(v) if v.replace(".", "", 1).replace("-", "", 1).isdigit() else v
                if c not in mn or (type(k) is type(mn[c]) and k < mn[c]):
                    mn[c] = k
                if c not in mx or (type(k) is type(mx[c]) and k > mx[c]):
                    mx[c] = k
                if c in cnt:
                    cnt[c][v] += 1
    print(f"\n## {f.name}\nFilas: {n} · Columnas: {len(cols)}\n")
    print("| Columna | Nulos | Distintos | Mín | Máx |\n|---|---|---|---|---|")
    for c in cols:
        d = len(vals[c]) if len(vals[c]) <= 100000 else ">100000"
        print(f"| {c} | {nulls[c]} | {d} | {str(mn.get(c, ''))[:30]} | {str(mx.get(c, ''))[:30]} |")
    for c, k in cnt.items():
        print(f"\n`{c}`: " + ", ".join(f"{a}={b}" for a, b in sorted(k.items(), key=lambda x: -x[1])))
