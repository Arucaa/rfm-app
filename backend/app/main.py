"""API: GET /health dan POST /segment."""
import io
import json
from pathlib import Path
from typing import Optional

import numpy as np
import pandas as pd
from fastapi import FastAPI, File, Form, HTTPException, Response, UploadFile
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel

from .report import build_pdf
from .rfm_core import ColumnMapping, build_rfm, one_time_buyer_share, segment

app = FastAPI(title="RFM Segmentation API")
# Izin untuk demo web di Chrome; di HP lewat adb reverse tidak diperlukan.
app.add_middleware(CORSMiddleware, allow_origins=["*"], allow_methods=["*"], allow_headers=["*"])

ONE_TIME_WARNING_THRESHOLD = 0.90
MAX_UPLOAD_BYTES = 50 * 1024 * 1024


def read_table(filename: Optional[str], content: bytes, nrows: Optional[int] = None) -> pd.DataFrame:
    suffix = Path(filename or "").suffix.lower()
    try:
        if suffix == ".csv":
            return pd.read_csv(io.BytesIO(content), encoding_errors="replace", sep=None, engine="python", nrows=nrows)
        if suffix in (".xlsx", ".xlsm"):
            return pd.read_excel(io.BytesIO(content), engine="openpyxl", nrows=nrows)
    except Exception as e:
        raise HTTPException(400, f"File tidak bisa dibaca: {e}")
    raise HTTPException(400, "Format file harus .csv atau .xlsx.")


def label_clusters(result: pd.DataFrame, k: int) -> dict:
    """Beri label berbasis perilaku. Skor tinggi = baru belanja, sering, bernilai besar."""
    g = result.groupby("Cluster")[["Recency", "Frequency", "Monetary"]].mean()
    vals = np.log1p(g.to_numpy(dtype=float))
    std = vals.std(axis=0)
    std[std == 0] = 1.0
    z = (vals - vals.mean(axis=0)) / std
    score = -z[:, 0] + z[:, 1] + z[:, 2]
    ids = g.index.to_numpy()
    order = [int(ids[i]) for i in np.argsort(-score)]
    if k == 2:
        return {order[0]: "Aktif bernilai tinggi", order[1]: "Jarang / lama tidak belanja"}
    return {c: f"Segmen {i + 1}" + (" (paling aktif)" if i == 0 else "") for i, c in enumerate(order)}


GUESS_KEYWORDS = {
    "customer_id": ["customerid", "customer", "pelanggan", "member", "userid", "cust"],
    "date": ["invoicedate", "date", "tanggal", "tgl", "timestamp", "waktu", "time"],
    "invoice_id": ["invoiceno", "invoice", "orderid", "order", "transaction", "transaksi"],
    "quantity": ["quantity", "qty", "jumlah"],
    "unit_price": ["unitprice", "price", "harga"],
    "amount": ["amount", "revenue", "sales", "total", "nilai", "monetary", "value"],
}


def guess_mapping(columns: list) -> dict:
    """Tebak pemetaan dari nama kolom; tiap kolom dipakai paling banyak sekali."""
    used = set()
    guess = {}
    for field, words in GUESS_KEYWORDS.items():
        for col in columns:
            norm = col.lower().replace(" ", "").replace("_", "")
            if col not in used and any(w in norm for w in words):
                guess[field] = col
                used.add(col)
                break
    return guess


@app.get("/health")
def health():
    return {"status": "ok"}


@app.post("/segment")
async def segment_endpoint(
    file: UploadFile = File(...),
    mapping: str = Form(...),
    k: int = Form(2),
):
    content = await file.read()
    if len(content) > MAX_UPLOAD_BYTES:
        raise HTTPException(413, "File terlalu besar (maks 50 MB).")
    try:
        m = ColumnMapping(**json.loads(mapping))
    except Exception:
        raise HTTPException(400, "Pemetaan kolom tidak valid.")

    df = read_table(file.filename, content)
    rows_before = len(df)
    try:
        rfm = build_rfm(df, m)
        result = segment(rfm, k=k)
    except ValueError as e:
        raise HTTPException(400, str(e))

    share = one_time_buyer_share(rfm)
    warnings = []
    if share > ONE_TIME_WARNING_THRESHOLD:
        warnings.append(
            f"{share:.1%} pelanggan hanya membeli sekali. Segmentasi berbasis RFM "
            "kurang bermakna pada data seperti ini."
        )
    if k != 2:
        warnings.append("K selain 2 belum divalidasi pada penelitian; baca hasilnya dengan hati-hati.")

    labels = label_clusters(result, k)
    segments = []
    for c in sorted(int(x) for x in result["Cluster"].unique()):
        grp = result[result["Cluster"] == c]
        segments.append({
            "cluster": c,
            "label": labels[c],
            "size": int(len(grp)),
            "share": round(len(grp) / len(result), 4),
            "mean_recency": round(float(grp["Recency"].mean()), 2),
            "mean_frequency": round(float(grp["Frequency"].mean()), 2),
            "mean_monetary": round(float(grp["Monetary"].mean()), 2),
        })
    segments.sort(key=lambda s: s["mean_recency"])

    return {
        "filename": file.filename or "",
        "n_rows_uploaded": rows_before,
        "n_customers": int(len(result)),
        "k": k,
        "one_time_buyer_share": round(share, 4),
        "warnings": warnings,
        "segments": segments,
        "customers": [
            {"customer_id": str(cid), "cluster": int(cl), "label": labels[int(cl)]}
            for cid, cl in zip(result["CustomerID"], result["Cluster"])
        ],
    }


@app.post("/columns")
async def columns_endpoint(file: UploadFile = File(...)):
    """Baca nama kolom (hanya beberapa baris awal) untuk layar pemetaan."""
    content = await file.read()
    if len(content) > MAX_UPLOAD_BYTES:
        raise HTTPException(413, "File terlalu besar (maks 50 MB).")
    df = read_table(file.filename, content, nrows=5)
    cols = [str(c) for c in df.columns]
    if not cols:
        raise HTTPException(400, "File tidak memiliki kolom.")
    return {"columns": cols, "suggested": guess_mapping(cols)}


class ReportRequest(BaseModel):
    result: dict


@app.post("/report/pdf")
def report_pdf(req: ReportRequest):
    """Buat laporan PDF dari hasil /segment (tanpa daftar pelanggan)."""
    try:
        pdf = build_pdf(req.result, str(req.result.get("filename", "")))
    except (ValueError, KeyError, TypeError) as e:
        raise HTTPException(400, f"Laporan tidak bisa dibuat: {e}")
    return Response(
        content=pdf,
        media_type="application/pdf",
        headers={"Content-Disposition": 'attachment; filename="laporan_segmentasi.pdf"'},
    )
