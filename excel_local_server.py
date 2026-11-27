"""
Local Web + Excel Sync Server (Prompt Search Builder)
-----------------------------------------------------
Serves `build/web` on http://localhost:8080 AND provides `/api/excel` endpoints
to read and merge/append rows directly into the main `.xlsx` workbook (configured
via `.env` EXCEL_MAIN_PATH) across Modules 1..10 without downloading new files.
"""

from __future__ import annotations

import getpass
import hashlib
import hmac
import json
import os
import re
import sys
import threading
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import parse_qs, urlparse

import openpyxl
from openpyxl.styles import Alignment, Border, Font, PatternFill, Side
from openpyxl.utils import get_column_letter
from openpyxl.worksheet.table import Table, TableStyleInfo

ROOT_DIR = Path(__file__).resolve().parent
WEB_DIR = ROOT_DIR / "build" / "web"
EXCEL_LOCK = threading.Lock()  # ponytail: global workbook lock; single local user

MODULES: dict[int, dict] = {
    1: {
        "sheet": "PEGAWAI_CLIENT",
        "aliases": ["PEGAWAI_CLIENT", "DATA_KARYAWAN"],
        "table": "tblPegawaiClient",
        "title": "DATABASE PEGAWAI CLIENT (MODUL 1)",
        "headers": [
            "No.", "Perusahaan", "Nama Peserta", "Posisi", "Keahlian",
            "Pengalaman", "Lokasi", "Nomor Telepon / WA", "Email",
            "LinkedIn URL", "Source URL",
        ],
        "url_keys": [9],
        "txt_keys": [2, 1],
    },
    2: {
        "sheet": "2_KARYAWAN_PT",
        "aliases": ["2_KARYAWAN_PT"],
        "table": "tblModul2",
        "title": "DATA KARYAWAN PERUSAHAAN (MODUL 2)",
        "headers": [
            "No.", "Perusahaan", "Nama", "Jabatan", "Departemen",
            "Lokasi", "Status Kerja", "LinkedIn URL", "Source URL",
        ],
        "url_keys": [7],
        "txt_keys": [2, 1],
    },
    3: {
        "sheet": "3_INSTRUKTUR",
        "aliases": ["3_INSTRUKTUR"],
        "table": "tblModul3",
        "title": "DATA INSTRUKTUR, TRAINER & AHLI (MODUL 3)",
        "headers": [
            "No.", "Nama", "Keahlian", "Topik Training", "Jabatan",
            "Perusahaan", "Pengalaman Training", "Sertifikasi", "Lokasi",
            "LinkedIn URL", "Source URL",
        ],
        "url_keys": [9],
        "txt_keys": [1, 5],
    },
    4: {
        "sheet": "4_DECISION_MAKER",
        "aliases": ["4_DECISION_MAKER"],
        "table": "tblModul4",
        "title": "DATA KLIEN & DECISION MAKER (MODUL 4)",
        "headers": [
            "No.", "Perusahaan", "Nama", "Jabatan", "Departemen",
            "Relevansi Bisnis", "Lokasi", "Kontak Bisnis", "LinkedIn URL",
            "Source URL",
        ],
        "url_keys": [8],
        "txt_keys": [2, 1],
    },
    5: {
        "sheet": "5_PERUSAHAAN",
        "aliases": ["5_PERUSAHAAN"],
        "table": "tblModul5",
        "title": "PEMETAAN PERUSAHAAN & INDUSTRI (MODUL 5)",
        "headers": [
            "No.", "Perusahaan", "Industri", "Deskripsi Bisnis", "Lokasi",
            "Sektor Bisnis", "Website", "LinkedIn Company Page", "Source URL",
        ],
        "url_keys": [7, 6],
        "txt_keys": [1],
    },
    6: {
        "sheet": "6_SUPPLIER_VENDOR",
        "aliases": ["6_SUPPLIER_VENDOR"],
        "table": "tblModul6",
        "title": "DATA SUPPLIER, VENDOR & PENYEDIA JASA (MODUL 6)",
        "headers": [
            "No.", "Vendor", "Tipe Supplier", "Produk / Jasa", "Spesifikasi",
            "Harga", "Lokasi", "Website", "Kontak Bisnis", "Source URL",
        ],
        "url_keys": [7],
        "txt_keys": [1, 3],
    },
    7: {
        "sheet": "7_PRODUK_ALAT",
        "aliases": ["7_PRODUK_ALAT"],
        "table": "tblModul7",
        "title": "DATA PRODUK & PERALATAN (MODUL 7)",
        "headers": [
            "No.", "Produk", "Merek", "Model", "Spesifikasi", "Harga",
            "Penjual / Merchant", "Lokasi", "Link Produk", "Alternatif",
            "Source URL",
        ],
        "url_keys": [8],
        "txt_keys": [1, 2, 3, 6],
    },
    8: {
        "sheet": "8_HOTEL_VENUE",
        "aliases": ["8_HOTEL_VENUE"],
        "table": "tblModul8",
        "title": "DATA HOTEL, VENUE & LOKASI ACARA (MODUL 8)",
        "headers": [
            "No.", "Hotel / Venue", "Lokasi", "Kapasitas", "Paket", "Harga",
            "Fasilitas", "Akomodasi", "Website", "Kontak", "Source URL",
        ],
        "url_keys": [8],
        "txt_keys": [1, 2],
    },
    9: {
        "sheet": "9_TRAINING_SERTIFIKASI",
        "aliases": ["9_TRAINING_SERTIFIKASI"],
        "table": "tblModul9",
        "title": "DATA TRAINING, SERTIFIKASI & REGULASI (MODUL 9)",
        "headers": [
            "No.", "Training", "Penyedia / Provider", "Lembaga Sertifikasi",
            "Skema", "Persyaratan", "Durasi", "Jadwal", "Harga",
            "Regulasi / Standar", "Website", "Source URL",
        ],
        "url_keys": [],
        "txt_keys": [1, 2, 4],
    },
    10: {
        "sheet": "10_TENDER_PROYEK",
        "aliases": ["10_TENDER_PROYEK"],
        "table": "tblModul10",
        "title": "DATA PELUANG BISNIS, TENDER & PROYEK (MODUL 10)",
        "headers": [
            "No.", "Peluang / Tender", "Perusahaan", "Jenis Peluang",
            "Industri", "Lokasi", "Status", "Deadline", "Persyaratan",
            "Link Resmi", "Source URL",
        ],
        "url_keys": [9],
        "txt_keys": [1, 2],
    },
}

PLACEHOLDERS = {
    "", "-", "not publicly listed", "needs verification",
    "request quote", "n/a", "tidak tersedia",
}


def resolve_excel_path() -> Path:
    env_file = ROOT_DIR / ".env"
    if env_file.exists():
        for line in env_file.read_text(encoding="utf-8").splitlines():
            if line.strip().startswith("EXCEL_MAIN_PATH="):
                val = line.split("=", 1)[1].strip().strip('"')
                if val:
                    return Path(val)
    env_val = os.environ.get("EXCEL_MAIN_PATH")
    if env_val:
        return Path(env_val)
    return ROOT_DIR / "DATA_PEGAWAI_CLIENT.xlsx"


def is_placeholder(val: str) -> bool:
    return val.strip().lower() in PLACEHOLDERS


def normalize_url_key(raw: str) -> str:
    s = (raw or "").strip().lower()
    if is_placeholder(s):
        return ""
    s = re.sub(r"^https?://", "", s)
    s = re.sub(r"^www\.", "", s)
    s = re.sub(r"^[a-z]{2,3}\.linkedin\.com/", "linkedin.com/", s)
    s = s.split("?", 1)[0].split("#", 1)[0].rstrip("/")
    return s.strip()


def normalize_txt_key(raw: str) -> str:
    s = re.sub(r"\s+", " ", (raw or "").strip().lower())
    return "" if is_placeholder(s) else s


def find_sheet_name(wb: openpyxl.Workbook, mod_cfg: dict) -> str | None:
    for alias in mod_cfg["aliases"]:
        if alias in wb.sheetnames:
            return alias
    return None


def detect_header_row(ws, col_count: int) -> int:
    for r in (4, 1, 2, 3):
        v = str(ws.cell(row=r, column=1).value or "").strip().lower()
        if v in ("no", "no."):
            return r
    return 4


def extract_sheet_rows(ws, col_count: int) -> tuple[int, list[list[str]]]:
    hdr_row = detect_header_row(ws, col_count)
    rows: list[list[str]] = []
    max_r = ws.max_row or hdr_row
    for r in range(hdr_row + 1, max_r + 1):
        vals: list[str] = []
        non_empty = False
        for c in range(1, col_count + 1):
            raw = ws.cell(row=r, column=c).value
            s = "" if raw is None else str(raw).strip()
            if c == 1 and s.startswith("="):
                s = ""
            if c > 1 and s:
                non_empty = True
            vals.append(s)
        if non_empty:
            vals[0] = str(len(rows) + 1)
            rows.append(vals)
    return hdr_row, rows


def read_module_data(excel_path: Path, module_num: int) -> dict:
    mod_cfg = MODULES.get(module_num, MODULES[1])
    headers = mod_cfg["headers"]
    if not excel_path.exists():
        return {
            "ok": True,
            "exists": False,
            "fileExists": False,
            "module": module_num,
            "sheetName": mod_cfg["sheet"],
            "headers": headers,
            "rows": [],
            "sheetsPresent": [],
        }

    wb = openpyxl.load_workbook(excel_path, data_only=False)
    try:
        present = list(wb.sheetnames)
        actual_sheet = find_sheet_name(wb, mod_cfg)
        if not actual_sheet:
            return {
                "ok": True,
                "exists": False,
                "fileExists": True,
                "module": module_num,
                "sheetName": mod_cfg["sheet"],
                "headers": headers,
                "rows": [],
                "sheetsPresent": present,
            }
        ws = wb[actual_sheet]
        _, rows = extract_sheet_rows(ws, len(headers))
        return {
            "ok": True,
            "exists": True,
            "fileExists": True,
            "module": module_num,
            "sheetName": actual_sheet,
            "headers": headers,
            "rows": rows,
            "sheetsPresent": present,
        }
    finally:
        wb.close()


def _create_styled_sheet(wb: openpyxl.Workbook, mod_cfg: dict):
    ws = wb.create_sheet(title=mod_cfg["sheet"])
    ws.sheet_properties.tabColor = "385723"
    ws.freeze_panes = "D5"

    headers = mod_cfg["headers"]
    col_count = len(headers)
    last_col = get_column_letter(col_count)

    ws.row_dimensions[1].height = 30
    ws.row_dimensions[2].height = 20
    ws.row_dimensions[3].height = 8
    ws.row_dimensions[4].height = 28

    for idx, h in enumerate(headers, start=1):
        col_ltr = get_column_letter(idx)
        width = 7 if idx == 1 else (38 if "URL" in h or "Link" in h or "Website" in h else 26)
        ws.column_dimensions[col_ltr].width = width

    ws.merge_cells(f"A1:{last_col}1")
    c_title = ws["A1"]
    c_title.value = mod_cfg["title"]
    c_title.font = Font(name="Arial", size=15, bold=True, color="FFFFFF")
    c_title.fill = PatternFill("solid", fgColor="1F4E78")
    c_title.alignment = Alignment(horizontal="left", vertical="center", indent=1)

    ws.merge_cells(f"A2:{last_col}2")
    c_sub = ws["A2"]
    c_sub.value = "Dikelola otomatis oleh Prompt Search Builder (sinkronisasi & anti-duplikat aktif)."
    c_sub.font = Font(name="Arial", size=10, italic=True, color="595959")
    c_sub.alignment = Alignment(horizontal="left", vertical="center")

    hdr_fill = PatternFill("solid", fgColor="1F4E78")
    hdr_font = Font(name="Arial", size=11, bold=True, color="FFFFFF")
    hdr_align = Alignment(horizontal="center", vertical="center", wrap_text=True)
    thin = Side(border_style="thin", color="D9E1F2")
    hdr_border = Border(left=thin, right=thin, top=thin, bottom=thin)

    for idx, h in enumerate(headers, start=1):
        cell = ws.cell(row=4, column=idx, value=h)
        cell.fill = hdr_fill
        cell.font = hdr_font
        cell.alignment = hdr_align
        cell.border = hdr_border

    return ws


def merge_rows_logic(
    existing: list[list[str]],
    incoming: list[list[str]],
    mod_cfg: dict,
) -> tuple[list[list[str]], int, int, int]:
    col_count = len(mod_cfg["headers"])

    def pad(r: list[str]) -> list[str]:
        return (list(r) + [""] * col_count)[:col_count]

    merged = [pad(r) for r in existing]
    added = updated = skipped = 0

    def url_key(row: list[str]) -> str | None:
        for idx in mod_cfg["url_keys"]:
            if idx < len(row):
                k = normalize_url_key(row[idx])
                if k:
                    return f"url:{idx}:{k}"
        return None

    def txt_key(row: list[str]) -> str | None:
        idxs = mod_cfg["txt_keys"]
        if not idxs:
            return None
        parts = [normalize_txt_key(row[i]) if i < len(row) else "" for i in idxs]
        if not parts[0]:
            return None
        return "txt:" + "|".join(parts)

    for raw_inc in incoming:
        inc = pad([str(x or "").strip() for x in raw_inc])
        if not any(inc[1:]):
            continue
        iu = url_key(inc)
        it = txt_key(inc)

        match_idx = -1
        for i, ex in enumerate(merged):
            eu = url_key(ex)
            if iu and eu and iu == eu:
                match_idx = i
                break
            if (not iu or not eu) and it and txt_key(ex) == it:
                match_idx = i
                break

        if match_idx == -1:
            merged.append(inc)
            added += 1
        else:
            target = merged[match_idx]
            changed = False
            for c in range(1, col_count):
                if is_placeholder(target[c]) and not is_placeholder(inc[c]):
                    target[c] = inc[c]
                    changed = True
            if changed:
                updated += 1
            else:
                skipped += 1

    for i, row in enumerate(merged):
        row[0] = str(i + 1)
    return merged, added, updated, skipped


def import_module_rows(
    excel_path: Path,
    module_num: int,
    incoming_rows: list[list[str]],
) -> dict:
    mod_cfg = MODULES.get(module_num, MODULES[1])
    headers = mod_cfg["headers"]
    col_count = len(headers)
    last_col = get_column_letter(col_count)

    excel_path.parent.mkdir(parents=True, exist_ok=True)
    if excel_path.exists():
        wb = openpyxl.load_workbook(excel_path)
    else:
        wb = openpyxl.Workbook()
        default_ws = wb.active
        wb.remove(default_ws)

    actual_sheet = find_sheet_name(wb, mod_cfg)
    if actual_sheet:
        ws = wb[actual_sheet]
    else:
        ws = _create_styled_sheet(wb, mod_cfg)
        actual_sheet = ws.title

    hdr_row, existing_rows = extract_sheet_rows(ws, col_count)
    merged_rows, added, updated, skipped = merge_rows_logic(
        existing_rows, incoming_rows, mod_cfg
    )

    thin = Side(border_style="thin", color="E2E8F0")
    data_border = Border(left=thin, right=thin, top=thin, bottom=thin)
    data_font = Font(name="Arial", size=10)
    align_left = Alignment(horizontal="left", vertical="center", wrap_text=True)
    align_center = Alignment(horizontal="center", vertical="center")

    start_row = hdr_row + 1
    write_limit = max(len(merged_rows), 50)
    for idx in range(write_limit):
        r = start_row + idx
        c_no = ws.cell(row=r, column=1)
        if hdr_row == 4:
            c_no.value = f'=IF(OR(B{r}<>"",C{r}<>""),ROW()-4,"")'
        else:
            c_no.value = str(idx + 1) if idx < len(merged_rows) else None
        c_no.font = data_font
        c_no.alignment = align_center
        c_no.border = data_border

        for c in range(2, col_count + 1):
            cell = ws.cell(row=r, column=c)
            val = merged_rows[idx][c - 1] if idx < len(merged_rows) else None
            cell.value = val if val else None
            cell.font = data_font
            cell.alignment = align_left
            cell.border = data_border

    # Update or create Excel Table definition
    table_end_row = max(start_row, hdr_row + max(len(merged_rows), 50))
    table_ref = f"A{hdr_row}:{last_col}{table_end_row}"
    if ws.tables:
        first_tbl_name = next(iter(ws.tables.keys()))
        ws.tables[first_tbl_name].ref = table_ref
    elif hdr_row == 4:
        tbl = Table(displayName=mod_cfg["table"], ref=table_ref)
        tbl.tableStyleInfo = TableStyleInfo(
            name="TableStyleMedium2",
            showFirstColumn=False,
            showLastColumn=False,
            showRowStripes=True,
            showColumnStripes=False,
        )
        ws.add_table(tbl)

    wb.save(excel_path)
    present_sheets = list(wb.sheetnames)
    wb.close()

    return {
        "ok": True,
        "module": module_num,
        "sheetName": actual_sheet,
        "added": added,
        "updated": updated,
        "skipped": skipped,
        "total": len(merged_rows),
        "headers": headers,
        "rows": merged_rows,
        "sheetsPresent": present_sheets,
    }


def _read_env_map() -> dict[str, str]:
    env_map: dict[str, str] = {}
    env_file = ROOT_DIR / ".env"
    if env_file.exists():
        for line in env_file.read_text(encoding="utf-8").splitlines():
            line = line.strip()
            if not line or line.startswith("#") or "=" not in line:
                continue
            k, v = line.split("=", 1)
            env_map[k.strip()] = v.strip().strip('"')
    return env_map


def _check_sync_auth(headers) -> bool:
    env_map = _read_env_map()
    expected_user = env_map.get("SYNC_USER") or os.environ.get("SYNC_USER", "")
    expected_hash = env_map.get("SYNC_PASSWORD_HASH") or os.environ.get("SYNC_PASSWORD_HASH", "")
    if not expected_hash:
        raw_pw = env_map.get("SYNC_PASSWORD") or os.environ.get("SYNC_PASSWORD", "")
        if expected_user and raw_pw:
            expected_hash = hashlib.sha256(f"{expected_user}:{raw_pw}".encode("utf-8")).hexdigest()
    if not expected_user or not expected_hash:
        return True
    got_user = (headers.get("X-Sync-User") or "").strip()
    got_hash = (headers.get("X-Sync-Auth") or "").strip().lower()
    return hmac.compare_digest(got_user, expected_user) and hmac.compare_digest(
        got_hash, expected_hash.lower()
    )


class AppRequestHandler(SimpleHTTPRequestHandler):
    def __init__(self, *args, **kwargs):
        directory = str(WEB_DIR) if WEB_DIR.exists() else str(ROOT_DIR)
        super().__init__(*args, directory=directory, **kwargs)

    def _send_json(self, status: int, payload: dict) -> None:
        raw = json.dumps(payload, ensure_ascii=False).encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(raw)))
        self.send_header("Access-Control-Allow-Origin", "*")
        self.send_header("Access-Control-Allow-Methods", "GET, POST, OPTIONS")
        self.send_header("Access-Control-Allow-Headers", "Content-Type, X-Sync-User, X-Sync-Auth")
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(raw)

    def do_OPTIONS(self) -> None:
        self._send_json(200, {"ok": True})

    def do_GET(self) -> None:
        parsed = urlparse(self.path)
        if parsed.path == "/api/excel":
            if not _check_sync_auth(self.headers):
                self._send_json(
                    401,
                    {
                        "ok": False,
                        "authRequired": True,
                        "error": "Akses ditolak. Silakan masukkan Username & Password di Setting Sync Excel.",
                    },
                )
                return
            qs = parse_qs(parsed.query)
            try:
                mod_num = int(qs.get("module", ["1"])[0])
            except ValueError:
                mod_num = 1
            excel_path = resolve_excel_path()
            try:
                with EXCEL_LOCK:
                    data = read_module_data(excel_path, mod_num)
                self._send_json(200, data)
            except PermissionError:
                self._send_json(
                    423,
                    {
                        "ok": False,
                        "error": "File Excel utama sedang terbuka di Microsoft Excel. Mohon tutup dulu file Excel-nya lalu tekan Sync Excel.",
                    },
                )
            except Exception as exc:
                self._send_json(500, {"ok": False, "error": str(exc)})
            return
        super().do_GET()

    def do_POST(self) -> None:
        parsed = urlparse(self.path)
        if parsed.path == "/api/excel/import":
            if not _check_sync_auth(self.headers):
                self._send_json(
                    401,
                    {
                        "ok": False,
                        "authRequired": True,
                        "error": "Akses ditolak. Silakan masukkan Username & Password di Setting Sync Excel.",
                    },
                )
                return
            length = int(self.headers.get("Content-Length", "0"))
            body = self.rfile.read(length).decode("utf-8") if length > 0 else "{}"
            try:
                payload = json.loads(body)
                mod_num = int(payload.get("module", 1))
                rows = payload.get("rows", [])
                excel_path = resolve_excel_path()
                with EXCEL_LOCK:
                    result = import_module_rows(excel_path, mod_num, rows)
                self._send_json(200, result)
            except PermissionError:
                self._send_json(
                    423,
                    {
                        "ok": False,
                        "error": "File Excel utama sedang terbuka di Microsoft Excel. Mohon tutup dulu file Excel-nya lalu klik Simpan lagi.",
                    },
                )
            except Exception as exc:
                self._send_json(500, {"ok": False, "error": str(exc)})
            return
        self._send_json(404, {"ok": False, "error": "Not found"})


def run_server(port: int = 8080) -> None:
    excel_path = resolve_excel_path()
    print(f"[INFO] Excel Utama : {excel_path}")
    print(f"[INFO] Web Folder  : {WEB_DIR}")
    print(f"[INFO] Server URL  : http://localhost:{port}")
    server = ThreadingHTTPServer(("0.0.0.0", port), AppRequestHandler)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        print("\n[INFO] Server dihentikan.")
        server.server_close()


def configure_sync_auth() -> None:
    user = input("Masukkan Username Sync: ").strip()
    pw = getpass.getpass("Masukkan Password Sync (disimpan sebagai SHA-256 hash): ")
    pw_hash = hashlib.sha256(f"{user}:{pw}".encode("utf-8")).hexdigest()
    env_file = ROOT_DIR / ".env"
    lines = env_file.read_text(encoding="utf-8").splitlines() if env_file.exists() else []
    filtered = [
        ln for ln in lines
        if not ln.strip().startswith(("SYNC_USER=", "SYNC_PASSWORD=", "SYNC_PASSWORD_HASH="))
    ]
    filtered.append(f"SYNC_USER={user}")
    filtered.append(f"SYNC_PASSWORD_HASH={pw_hash}")
    env_file.write_text("\n".join(filtered) + "\n", encoding="utf-8")
    print("[OK] Username & SHA-256 hash tersimpan di .env (password asli tidak disimpan).")


if __name__ == "__main__":
    if len(sys.argv) > 1 and sys.argv[1] == "--set-auth":
        configure_sync_auth()
    else:
        p = int(sys.argv[1]) if len(sys.argv) > 1 else 8080
        run_server(p)
