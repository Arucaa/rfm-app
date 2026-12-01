"""Uji API dengan TestClient. Pakai: python tests/test_api.py "path\\ke\\Online Retail.xlsx" """
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
from fastapi.testclient import TestClient  # noqa: E402
from app.main import app  # noqa: E402

XLSX = Path(sys.argv[1]) if len(sys.argv) > 1 else Path("Online Retail.xlsx")
client = TestClient(app)

MAPPING = dict(customer_id="CustomerID", date="InvoiceDate", invoice_id="InvoiceNo",
               quantity="Quantity", unit_price="UnitPrice", cancellation="InvoiceNo")

r = client.get("/health"); assert r.json() == {"status": "ok"}; print("health OK")

with open(XLSX, "rb") as f:
    r = client.post("/segment", files={"file": (XLSX.name, f)}, data={"mapping": json.dumps(MAPPING), "k": "2"})
assert r.status_code == 200, r.text
d = r.json()
print({k: d[k] for k in ("n_rows_uploaded", "n_customers", "k", "one_time_buyer_share", "warnings")})
for s in d["segments"]: print(s)
assert sorted(s["size"] for s in d["segments"]) == [1668, 2670]

bad = dict(MAPPING, customer_id="KolomSalah")
with open(XLSX, "rb") as f:
    r = client.post("/segment", files={"file": (XLSX.name, f)}, data={"mapping": json.dumps(bad)})
print("kolom salah ->", r.status_code, r.json()["detail"]); assert r.status_code == 400
print("LULUS")