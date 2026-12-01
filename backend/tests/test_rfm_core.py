"""Uji: hasil harus sama dengan penelitian (Online Retail, RFM, K=2)."""
import sys
from pathlib import Path

import pandas as pd

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
from app.rfm_core import ColumnMapping, build_rfm, segment, one_time_buyer_share  # noqa: E402

# Pakai: python tests/test_rfm_core.py "path\ke\Online Retail.xlsx"
XLSX = Path(sys.argv[1]) if len(sys.argv) > 1 else Path("Online Retail.xlsx")
REF_CSV = XLSX.parent / "online_retail_customer_features.csv"


def main():
    df = pd.read_excel(XLSX, engine="openpyxl")
    m = ColumnMapping(
        customer_id="CustomerID", date="InvoiceDate", invoice_id="InvoiceNo",
        quantity="Quantity", unit_price="UnitPrice", cancellation="InvoiceNo",
    )
    rfm = build_rfm(df, m)
    print("Jumlah pelanggan:", len(rfm), "(harus 4338)")
    print(f"Sekali beli: {one_time_buyer_share(rfm):.1%} (harus 34,4%)")

    ref = pd.read_csv(REF_CSV, dtype={"CustomerID": str})
    merged = rfm.merge(ref, on="CustomerID", suffixes=("", "_ref"))
    for c in ["Recency", "Frequency", "Monetary"]:
        diff = (merged[c] - merged[c + "_ref"]).abs().max()
        print(f"Selisih maks {c} vs skrip 04: {diff}")

    sizes = sorted(segment(rfm, k=2)["Cluster"].value_counts().tolist())
    print("Ukuran klaster:", sizes, "(harus [1668, 2670])")
    assert len(rfm) == 4338
    assert sizes == [1668, 2670], sizes
    print("LULUS")


if __name__ == "__main__":
    main()