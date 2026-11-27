"""
Generator Standalone: DATA_PEGAWAI_CLIENT.xlsx (10 Sheets: Modul 1 s/d 10)
--------------------------------------------------------------------------
Membuat / memperbarui workbook utama dengan 10 sheet lengkap (Modul 1 s/d 10)
mengikuti struktur tabel di aplikasi Prompt Search Builder & gaya visual
generate_monitoring_esp.py. Jika file sudah ada dan berisi data, seluruh baris
data lama otomatis dipertahankan (tidak terhapus).

Cara menjalankan:
    python generate_pegawai_client.py
    python generate_pegawai_client.py "D:\\Path\\Custom\\DATA_PEGAWAI_CLIENT.xlsx"
"""

from __future__ import annotations

import os
import sys
from pathlib import Path

import openpyxl
import xlsxwriter
from xlsxwriter.utility import xl_col_to_name

from excel_local_server import MODULES, extract_sheet_rows, find_sheet_name


def _resolve_default_output() -> Path:
    env_file = Path(__file__).parent / ".env"
    if env_file.exists():
        for line in env_file.read_text(encoding="utf-8").splitlines():
            if line.strip().startswith("EXCEL_MAIN_PATH="):
                val = line.split("=", 1)[1].strip().strip('"')
                if val:
                    return Path(val)
    env_val = os.environ.get("EXCEL_MAIN_PATH")
    if env_val:
        return Path(env_val)
    return Path(__file__).parent / "DATA_PEGAWAI_CLIENT.xlsx"


DEFAULT_OUTPUT = _resolve_default_output()
MAX_ROWS = 500

TAB_COLORS = [
    "#1F4E78", "#2E75B6", "#385723", "#548235", "#2F5597",
    "#833C0C", "#C55A11", "#7030A0", "#006666", "#BF8F00",
]


def _load_existing_data(excel_path: Path) -> dict[int, list[list[str]]]:
    preserved: dict[int, list[list[str]]] = {}
    if not excel_path.exists():
        return preserved
    wb = openpyxl.load_workbook(excel_path, data_only=False)
    try:
        for mod_num, cfg in MODULES.items():
            actual = find_sheet_name(wb, cfg)
            if actual:
                _, rows = extract_sheet_rows(ws=wb[actual], col_count=len(cfg["headers"]))
                if rows:
                    preserved[mod_num] = rows
    finally:
        wb.close()
    return preserved


def build_workbook(output_path: Path) -> None:
    output_path.parent.mkdir(parents=True, exist_ok=True)
    preserved = _load_existing_data(output_path)

    wb = xlsxwriter.Workbook(str(output_path))
    wb.set_properties({
        "title": "Database Utama Prompt Search Builder (10 Sheet)",
        "author": "Prompt Search Builder",
        "comments": "10 Sheet lengkap sesuai Modul 1 s/d 10 (bebas duplikat & sinkron dengan aplikasi)",
    })

    fmt_title = wb.add_format({
        "font_name": "Arial", "font_size": 15, "bold": True,
        "font_color": "#FFFFFF", "bg_color": "#1F4E78",
        "align": "left", "valign": "vcenter", "indent": 1,
    })
    fmt_subtitle = wb.add_format({
        "font_name": "Arial", "font_size": 10, "italic": True,
        "font_color": "#595959", "align": "left", "valign": "vcenter",
    })
    fmt_tbl_hdr = wb.add_format({
        "font_name": "Arial", "font_size": 11, "bold": True,
        "font_color": "#FFFFFF", "bg_color": "#1F4E78",
        "align": "center", "valign": "vcenter", "text_wrap": True,
        "border": 1, "border_color": "#D9E1F2",
    })

    base_data = {
        "font_name": "Arial", "font_size": 10, "valign": "vcenter",
        "border": 1, "border_color": "#E2E8F0",
    }
    fmt_text = wb.add_format({**base_data, "align": "left", "text_wrap": True})
    fmt_center = wb.add_format({**base_data, "align": "center"})
    fmt_phone = wb.add_format({**base_data, "align": "left", "num_format": "@"})

    for idx_m, mod_num in enumerate(sorted(MODULES.keys())):
        cfg = MODULES[mod_num]
        headers = cfg["headers"]
        col_count = len(headers)
        last_col = xl_col_to_name(col_count - 1)
        existing_rows = preserved.get(mod_num, [])
        row_capacity = max(MAX_ROWS, len(existing_rows) + 100)
        last_row = 4 + row_capacity

        ws = wb.add_worksheet(cfg["sheet"])
        ws.set_tab_color(TAB_COLORS[idx_m % len(TAB_COLORS)])
        ws.freeze_panes(4, 3)

        ws.set_row(0, 30)
        ws.set_row(1, 20)
        ws.set_row(2, 8)
        ws.set_row(3, 28)

        for c_i, h in enumerate(headers):
            col_ltr = xl_col_to_name(c_i)
            width = 7 if c_i == 0 else (
                40 if any(k in h for k in ("URL", "Link", "Website")) else 26
            )
            ws.set_column(f"{col_ltr}:{col_ltr}", width)

        ws.merge_range(f"A1:{last_col}1", cfg["title"], fmt_title)
        ws.merge_range(
            f"A2:{last_col}2",
            f"Sheet {mod_num}/10 ({cfg['sheet']}) — Terhubung otomatis dengan aplikasi Prompt Search Builder (Sync, Sort/Filter & Anti-Duplikat).",
            fmt_subtitle,
        )

        for r_idx in range(row_capacity):
            r = 4 + r_idx
            excel_r = r + 1
            cached_no = r_idx + 1 if r_idx < len(existing_rows) else ""
            ws.write_formula(
                r, 0,
                f'=IF(OR(B{excel_r}<>"",C{excel_r}<>""),ROW()-4,"")',
                fmt_center,
                cached_no,
            )
            for c in range(1, col_count):
                is_phone_col = "Telepon" in headers[c] or "Kontak" in headers[c]
                cell_fmt = fmt_phone if is_phone_col else fmt_text
                val = existing_rows[r_idx][c] if (r_idx < len(existing_rows) and c < len(existing_rows[r_idx])) else ""
                if val:
                    ws.write_string(r, c, val, cell_fmt)
                else:
                    ws.write_blank(r, c, None, cell_fmt)

        ws.add_table(f"A4:{last_col}{last_row}", {
            "name": cfg["table"],
            "style": "Table Style Medium 2",
            "columns": [{"header": h, "header_format": fmt_tbl_hdr} for h in headers],
        })

    wb.close()
    print(f"[OK] Berhasil membuat 10 Sheet di: {output_path}")
    for mod_num in sorted(MODULES.keys()):
        cfg = MODULES[mod_num]
        cnt = len(preserved.get(mod_num, []))
        print(f"     - Sheet {mod_num:2d}: {cfg['sheet']:24s} ({len(cfg['headers'])} kolom, {cnt} data dipertahankan)")


if __name__ == "__main__":
    out_file = Path(sys.argv[1]) if len(sys.argv) > 1 else DEFAULT_OUTPUT
    build_workbook(out_file)
