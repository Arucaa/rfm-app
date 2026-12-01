"""Pembuat laporan PDF hasil segmentasi."""
import io
from datetime import datetime, timedelta, timezone

from reportlab.graphics.shapes import Drawing, Rect
from reportlab.lib import colors
from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import ParagraphStyle, getSampleStyleSheet
from reportlab.lib.units import cm
from reportlab.platypus import Paragraph, SimpleDocTemplate, Spacer, Table, TableStyle

PALETTE = ["#10B981", "#F59E0B", "#3B82F6", "#EC4899", "#8B5CF6",
           "#14B8A6", "#EF4444", "#84CC16", "#06B6D4", "#F97316"]
INDIGO = colors.HexColor("#4F46E5")
GREY = colors.HexColor("#6B7280")
LIGHT = colors.HexColor("#F3F4F8")
BORDER = colors.HexColor("#E6E8F0")
MONTHS = ["Januari", "Februari", "Maret", "April", "Mei", "Juni", "Juli",
          "Agustus", "September", "Oktober", "November", "Desember"]
REQUIRED = ["n_customers", "n_rows_uploaded", "k", "one_time_buyer_share", "warnings", "segments"]
PAGE_W = A4[0] - 4 * cm


def fmt_int(v) -> str:
    return f"{round(float(v)):,}".replace(",", ".")


def fmt_dec(v, digits: int = 1) -> str:
    return f"{float(v):.{digits}f}".replace(".", ",")


def fmt_pct(share) -> str:
    return fmt_dec(float(share) * 100) + "%"


def describe(label: str) -> str:
    if label.startswith("Aktif"):
        return "Pelanggan yang belanja baru-baru ini, sering, dan bernilai besar."
    if label.startswith("Jarang"):
        return "Pelanggan yang sudah lama tidak belanja dan jarang bertransaksi."
    return ""


def _now_wib() -> str:
    t = datetime.now(timezone(timedelta(hours=7)))
    return f"{t.day} {MONTHS[t.month - 1]} {t.year}, {t:%H:%M} WIB"


def _styles():
    base = getSampleStyleSheet()["Normal"]
    return {
        "title": ParagraphStyle("t", parent=base, fontName="Helvetica-Bold", fontSize=22, leading=26, textColor=INDIGO),
        "sub": ParagraphStyle("s", parent=base, fontSize=10, leading=14, textColor=GREY),
        "h2": ParagraphStyle("h2", parent=base, fontName="Helvetica-Bold", fontSize=13, leading=16,
                             spaceBefore=16, spaceAfter=8),
        "body": ParagraphStyle("b", parent=base, fontSize=10, leading=14),
        "small": ParagraphStyle("sm", parent=base, fontSize=9, leading=12, textColor=GREY),
        "cell": ParagraphStyle("c", parent=base, fontSize=9.5, leading=12),
    }


def _table(data, widths, header=True):
    t = Table(data, colWidths=widths, repeatRows=1 if header else 0)
    style = [
        ("FONTSIZE", (0, 0), (-1, -1), 9.5),
        ("VALIGN", (0, 0), (-1, -1), "MIDDLE"),
        ("GRID", (0, 0), (-1, -1), 0.5, BORDER),
        ("TOPPADDING", (0, 0), (-1, -1), 6),
        ("BOTTOMPADDING", (0, 0), (-1, -1), 6),
    ]
    if header:
        style += [("BACKGROUND", (0, 0), (-1, 0), INDIGO),
                  ("TEXTCOLOR", (0, 0), (-1, 0), colors.white),
                  ("FONTNAME", (0, 0), (-1, 0), "Helvetica-Bold")]
    t.setStyle(TableStyle(style))
    return t


def _bar(segments) -> Drawing:
    d = Drawing(PAGE_W, 18)
    total = sum(float(s["size"]) for s in segments) or 1.0
    x = 0.0
    for i, s in enumerate(segments):
        w = PAGE_W * float(s["size"]) / total
        rect = Rect(x, 0, w, 18)
        rect.fillColor = colors.HexColor(PALETTE[i % len(PALETTE)])
        rect.strokeColor = None
        d.add(rect)
        x += w
    return d


def _legend(segments):
    rows = [["", f"{s['label']}  ({fmt_pct(s['share'])})"] for s in segments]
    t = Table(rows, colWidths=[0.4 * cm, PAGE_W - 0.4 * cm])
    style = [("FONTSIZE", (0, 0), (-1, -1), 9.5), ("VALIGN", (0, 0), (-1, -1), "MIDDLE"),
             ("LEFTPADDING", (1, 0), (1, -1), 8), ("TOPPADDING", (0, 0), (-1, -1), 3),
             ("BOTTOMPADDING", (0, 0), (-1, -1), 3)]
    for i in range(len(segments)):
        style.append(("BACKGROUND", (0, i), (0, i), colors.HexColor(PALETTE[i % len(PALETTE)])))
        style.append(("LINEBELOW", (0, i), (0, i), 3, colors.white))
    t.setStyle(TableStyle(style))
    return t


def _footer(canvas, doc):
    canvas.saveState()
    canvas.setFont("Helvetica", 8)
    canvas.setFillColor(GREY)
    canvas.drawString(2 * cm, 1.2 * cm, "Laporan dibuat otomatis oleh aplikasi Segmentasi Pelanggan RFM")
    canvas.drawRightString(A4[0] - 2 * cm, 1.2 * cm, f"Halaman {doc.page}")
    canvas.restoreState()


def build_pdf(result: dict, filename: str = "") -> bytes:
    missing = [k for k in REQUIRED if k not in result]
    if missing:
        raise ValueError(f"Data hasil tidak lengkap: {missing}")
    segments = result["segments"]
    warnings = result["warnings"]
    if not segments:
        raise ValueError("Tidak ada segmen pada hasil.")

    st = _styles()
    story = [
        Paragraph("Laporan Segmentasi Pelanggan", st["title"]),
        Spacer(1, 4),
        Paragraph(
            (f"File: {filename}<br/>" if filename else "") + f"Dibuat: {_now_wib()}", st["sub"]),
        Paragraph("Ringkasan", st["h2"]),
    ]

    summary = [
        ["Jumlah pelanggan diproses", fmt_int(result["n_customers"])],
        ["Jumlah baris data diunggah", fmt_int(result["n_rows_uploaded"])],
        ["Jumlah segmen (K)", str(result["k"])],
        ["Pelanggan yang hanya sekali beli", fmt_pct(result["one_time_buyer_share"])],
    ]
    story.append(_table(summary, [PAGE_W * 0.65, PAGE_W * 0.35], header=False))

    if warnings:
        story.append(Paragraph("Peringatan", st["h2"]))
        box = Table([[Paragraph("<br/><br/>".join(warnings), st["cell"])]], colWidths=[PAGE_W])
        box.setStyle(TableStyle([
            ("BACKGROUND", (0, 0), (-1, -1), colors.HexColor("#FFF7E0")),
            ("BOX", (0, 0), (-1, -1), 0.8, colors.HexColor("#F5D88A")),
            ("LEFTPADDING", (0, 0), (-1, -1), 10), ("RIGHTPADDING", (0, 0), (-1, -1), 10),
            ("TOPPADDING", (0, 0), (-1, -1), 8), ("BOTTOMPADDING", (0, 0), (-1, -1), 8)]))
        story.append(box)

    story += [Paragraph("Komposisi pelanggan", st["h2"]), _bar(segments), Spacer(1, 8), _legend(segments)]

    story.append(Paragraph("Profil tiap segmen", st["h2"]))
    rows: list[list[object]] = [
        ["Segmen", "Pelanggan", "Persen", "Recency\n(hari)", "Frequency\n(transaksi)", "Monetary\n(total belanja)"]
    ]
    for s in segments:
        rows.append([Paragraph(s["label"], st["cell"]), fmt_int(s["size"]), fmt_pct(s["share"]),
                     fmt_dec(s["mean_recency"], 0), fmt_dec(s["mean_frequency"]), fmt_int(s["mean_monetary"])])
    w = PAGE_W
    story.append(_table(rows, [w * 0.30, w * 0.13, w * 0.11, w * 0.14, w * 0.15, w * 0.17]))
    story.append(Spacer(1, 4))
    story.append(Paragraph("Semua angka adalah rata-rata per pelanggan dalam segmen.", st["small"]))

    story.append(Paragraph("Interpretasi", st["h2"]))
    for s in segments:
        text = (f"<b>{s['label']}</b>: {fmt_int(s['size'])} pelanggan ({fmt_pct(s['share'])}). "
                f"Rata-rata terakhir berbelanja {fmt_dec(s['mean_recency'], 0)} hari lalu, "
                f"{fmt_dec(s['mean_frequency'])} transaksi, dengan total belanja {fmt_int(s['mean_monetary'])}. "
                f"{describe(s['label'])}")
        story += [Paragraph(text, st["body"]), Spacer(1, 4)]

    story.append(Paragraph("Metode dan catatan", st["h2"]))
    notes = [
        "Tiap pelanggan dihitung dengan tiga ukuran: <b>Recency</b> (hari sejak transaksi terakhir), "
        "<b>Frequency</b> (jumlah invoice/order unik), dan <b>Monetary</b> (total nilai belanja). "
        "Nilainya ditransformasi log1p, distandarisasi, lalu dikelompokkan dengan K-Means "
        "(random_state=42, n_init=10).",
        "Sebelum dihitung, data dibersihkan: baris duplikat, ID pelanggan kosong, baris pembatalan, "
        "quantity atau harga nol/negatif, dan tanggal tidak valid dibuang.",
        "Konfigurasi bawaan (RFM, K=2) dipilih berdasarkan penelitian dan baru divalidasi pada dataset "
        "Online Retail. Pada dataset lain, kualitas segmentasi belum teruji.",
        "Label segmen bersifat deskriptif berdasarkan perilaku belanja, bukan label kebenaran.",
    ]
    for i, n in enumerate(notes):
        story.append(Paragraph(n, st["body"]))
        if i < len(notes) - 1:
            story.append(Spacer(1, 6))

    buf = io.BytesIO()
    SimpleDocTemplate(buf, pagesize=A4, leftMargin=2 * cm, rightMargin=2 * cm,
                      topMargin=1.8 * cm, bottomMargin=2 * cm, title="Laporan Segmentasi Pelanggan"
                      ).build(story, onFirstPage=_footer, onLaterPages=_footer)
    return buf.getvalue()