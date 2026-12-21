"""Agrega ventas_detalle.csv por día, región, categoría, segmento, canal de venta y estado para el
trimestre en curso (T4 2026) y el anterior (T3 2026). Escribe JSON {rows, meta}."""
import json, sys
import pandas as pd

src, out = sys.argv[1], sys.argv[2]
v = pd.read_csv(src, parse_dates=["FECHA_PEDIDO"])
ultimo = v["FECHA_PEDIDO"].max()
q_act = ultimo.to_period("Q")
q_ant = q_act - 1
v["Q"] = v["FECHA_PEDIDO"].dt.to_period("Q")
v = v[v["Q"].isin([q_act, q_ant])].copy()
v["trimestre"] = v["Q"].map({q_act: "actual", q_ant: "anterior"})
v["dia_trimestre"] = (v["FECHA_PEDIDO"] - v["Q"].dt.start_time).dt.days + 1
g = (v.groupby(["FECHA_PEDIDO", "trimestre", "dia_trimestre", "REGION", "CATEGORIA", "SEGMENTO", "CANAL_VENTA", "ESTADO"])
       .agg(importe_neto_eur=("IMPORTE_NETO_EUR", "sum"), pedidos=("PEDIDO_ID", "count"))
       .reset_index())
rows = [{
    "fecha": r.FECHA_PEDIDO.strftime("%Y-%m-%d"),
    "trimestre": r.trimestre,
    "etiqueta_trimestre": str(q_act if r.trimestre == "actual" else q_ant).replace("Q", " T"),
    "dia_trimestre": int(r.dia_trimestre),
    "region": r.REGION,
    "categoria": r.CATEGORIA,
    "segmento": r.SEGMENTO,
    "canal_venta": r.CANAL_VENTA,
    "estado": r.ESTADO,
    "importe_neto_eur": round(float(r.importe_neto_eur), 2),
    "pedidos": int(r.pedidos),
} for r in g.itertuples()]
code = open(__file__, encoding="utf-8").read()
meta = [
    {"label": "agregar_ventas.py", "value": code, "type": "code", "lang": "python"},
    {"label": "Entrada", "value": "ventas_detalle.csv (54.939 pedidos, 2025-01-01 a 2026-12-06)"},
    {"label": "Último día con datos", "value": ultimo.strftime("%Y-%m-%d")},
]
json.dump({"rows": rows, "meta": meta}, open(out, "w", encoding="utf-8"), ensure_ascii=False)
print(len(rows), ultimo.date(), q_act, q_ant)
