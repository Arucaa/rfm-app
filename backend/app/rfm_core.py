"""Fungsi inti: transaksi mentah -> fitur RFM -> klaster K-Means.

Mengikuti pipeline penelitian(script 04 dan 10):
log1p -> StandardScaler -> KMeans(random_state=42, n_init=10).
"""
from dataclasses import dataclass
from typing import Optional

import numpy as np
import pandas as pd
from sklearn.cluster import KMeans
from sklearn.preprocessing import StandardScaler

RANDOM_STATE = 42
N_INIT = 10
RFM_FEATURES = ["Recency", "Frequency", "Monetary"]


@dataclass
class ColumnMapping:
    customer_id: str
    date: str
    invoice_id: str
    # Isi SALAH SATU: kolom nilai transaksi, atau pasangan quantity + harga.
    amount: Optional[str] = None
    quantity: Optional[str] = None
    unit_price: Optional[str] = None
    # Opsional: baris yang nilainya diawali "C" dianggap pembatalan.
    cancellation: Optional[str] = None


def build_rfm(df: pd.DataFrame, m: ColumnMapping) -> pd.DataFrame:
    """Hitung Recency, Frequency, Monetary per pelanggan."""
    needed = [m.customer_id, m.date, m.invoice_id]
    if m.amount is None and not (m.quantity and m.unit_price):
        raise ValueError("Isi kolom nilai transaksi, atau kolom quantity dan harga.")
    for col in (m.amount, m.quantity, m.unit_price, m.cancellation):
        if col:
            needed.append(col)
    missing = [c for c in needed if c not in df.columns]
    if missing:
        raise ValueError(f"Kolom tidak ditemukan: {missing}")

    df = df.drop_duplicates().copy()
    df = df.dropna(subset=[m.customer_id]).copy()
    df[m.customer_id] = df[m.customer_id].astype(str).str.replace(r"\.0$", "", regex=True)

    if m.cancellation:
        is_cancel = df[m.cancellation].astype(str).str.upper().str.startswith("C")
        df = df.loc[~is_cancel].copy()

    if m.quantity and m.unit_price:
        df[m.quantity] = pd.to_numeric(df[m.quantity], errors="coerce")
        df[m.unit_price] = pd.to_numeric(df[m.unit_price], errors="coerce")
        df = df.loc[(df[m.quantity] > 0) & (df[m.unit_price] > 0)].copy()
        df["_value"] = df[m.quantity] * df[m.unit_price]
    else:
        df[m.amount] = pd.to_numeric(df[m.amount], errors="coerce")
        df = df.loc[df[m.amount] > 0].copy()
        df["_value"] = df[m.amount]

    df[m.date] = pd.to_datetime(df[m.date], errors="coerce")
    df = df.dropna(subset=[m.date]).copy()
    if df.empty:
        raise ValueError("Tidak ada baris valid setelah pembersihan.")

    # Satu hari setelah transaksi terakhir, agar Recency minimum positif.
    reference = df[m.date].max().normalize() + pd.Timedelta(days=1)

    rfm = df.groupby(m.customer_id).agg(
        LastPurchase=(m.date, "max"),
        Frequency=(m.invoice_id, "nunique"),
        Monetary=("_value", "sum"),
    ).reset_index().rename(columns={m.customer_id: "CustomerID"})
    rfm["Recency"] = (reference - rfm["LastPurchase"].dt.normalize()).dt.days
    rfm = rfm.loc[(rfm["Frequency"] > 0) & (rfm["Monetary"] > 0)]
    return rfm[["CustomerID", "Recency", "Frequency", "Monetary"]].reset_index(drop=True)


def segment(rfm: pd.DataFrame, k: int = 2) -> pd.DataFrame:
    """Jalankan K-Means pada RFM; kembalikan RFM + kolom Cluster."""
    if k < 2 or k > 10:
        raise ValueError("K harus antara 2 dan 10.")
    if len(rfm) <= k:
        raise ValueError("Jumlah pelanggan terlalu sedikit untuk K ini.")
    X = np.log1p(rfm[RFM_FEATURES].to_numpy(dtype=float))
    X = StandardScaler().fit_transform(X)
    labels = KMeans(n_clusters=k, random_state=RANDOM_STATE, n_init=N_INIT).fit_predict(X)
    out = rfm.copy()
    out["Cluster"] = labels
    return out


def one_time_buyer_share(rfm: pd.DataFrame) -> float:
    """Proporsi pelanggan yang hanya sekali beli (untuk peringatan > 90%)."""
    return float((rfm["Frequency"] == 1).mean())