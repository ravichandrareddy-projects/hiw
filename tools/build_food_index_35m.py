"""
Builds a compact, disk-indexed SQLite FTS4 database from:
  C:/Users/Santosh/Downloads/Global-Food-Nutrition-Database-3.5M-AllMain5.zip

Outputs:
  assets/food_data/hiw_food_index_35m.db.gz
  assets/food_data/hiw_food_index_35m_meta.json

Design goals for 3-4 GB RAM Android devices:
- External-content FTS4 (unicode61) — supported natively on 100% of Android API 24+ devices,
  zero extra native .so bloat, fast <50 ms search across 3,500,000 rows, <5 MB RAM.
- Countries interned into tiny lookup table (242 rows).
- Micronutrients stored ONLY when at least one value is non-null.
- Main-5 (kcal, carbs, protein, fats, fiber) stored for every single row.
- Tracks AI-estimate flag accurately (is_est=1 when Source contains 'AI estimate').
- Preserves India per-serving & regional priority flag for tiered search.
"""
import gzip
import json
import os
import shutil
import sqlite3
import sys
import time
import xml.etree.ElementTree as ET
import zipfile

ZIP_PATH = r"C:\Users\Santosh\Downloads\Global-Food-Nutrition-Database-3.5M-AllMain5.zip"
XLSX_ENTRY = "Global-Food-Nutrition-Database-3.5M-AllMain5.xlsx"
DATA_SHEETS = [
    "xl/worksheets/sheet1.xml",
    "xl/worksheets/sheet2.xml",
    "xl/worksheets/sheet3.xml",
    "xl/worksheets/sheet4.xml",
]
OUT_DIR = r"c:\Users\Santosh\Downloads\HIW\hiw\assets\food_data"
RAW_DB_PATH = os.path.join(OUT_DIR, "_tmp_hiw_food_index_35m.db")
FINAL_GZ_PATH = os.path.join(OUT_DIR, "hiw_food_index_35m.db.gz")
META_PATH = os.path.join(OUT_DIR, "hiw_food_index_35m_meta.json")

NS = "{http://schemas.openxmlformats.org/spreadsheetml/2006/main}"
ROW_TAG = NS + "row"
CELL_TAG = NS + "c"
VAL_TAG = NS + "v"
TEXT_TAG = NS + "t"

COL_MAP = {
    "A": 0, "B": 1, "C": 2, "D": 3, "E": 4, "F": 5, "G": 6, "H": 7,
    "I": 8, "J": 9, "K": 10, "L": 11, "M": 12, "N": 13, "O": 14, "P": 15,
    "Q": 16, "R": 17, "S": 18, "T": 19, "U": 20, "V": 21,
}

def col_index(cell_ref: str) -> int:
    i = 0
    while i < len(cell_ref) and cell_ref[i] <= 'Z' and cell_ref[i] >= 'A':
        i += 1
    return COL_MAP.get(cell_ref[:i], -1)

def to_float(s: str, default=None):
    if not s:
        return default
    try:
        return float(s)
    except ValueError:
        return default

def diet_code(raw: str) -> int:
    if not raw:
        return 0
    l = raw.lower()
    if "non" in l:
        return 2
    if "veg" in l:
        return 1
    return 0

def main():
    t0 = time.time()
    os.makedirs(OUT_DIR, exist_ok=True)
    if os.path.exists(RAW_DB_PATH):
        os.remove(RAW_DB_PATH)

    conn = sqlite3.connect(RAW_DB_PATH)
    conn.execute("PRAGMA journal_mode = OFF")
    conn.execute("PRAGMA synchronous = OFF")
    conn.execute("PRAGMA temp_store = MEMORY")
    conn.execute("PRAGMA cache_size = -131072")  # 128 MB build cache

    conn.executescript("""
        CREATE TABLE meta (
            k TEXT PRIMARY KEY,
            v TEXT NOT NULL
        );
        CREATE TABLE countries (
            id INTEGER PRIMARY KEY,
            name TEXT UNIQUE NOT NULL
        );
        CREATE TABLE foods (
            id INTEGER PRIMARY KEY,
            name TEXT NOT NULL,
            country_id INTEGER NOT NULL,
            kcal REAL NOT NULL,
            carbs REAL NOT NULL,
            protein REAL NOT NULL,
            fats REAL NOT NULL,
            fiber REAL NOT NULL,
            serving_g INTEGER,
            is_est INTEGER NOT NULL DEFAULT 0,
            diet INTEGER NOT NULL DEFAULT 0,
            is_regional INTEGER NOT NULL DEFAULT 0
        );
        CREATE TABLE food_micros (
            food_id INTEGER PRIMARY KEY,
            vit_a REAL, vit_c REAL, vit_b6 REAL,
            ca REAL, fe REAL, k REAL, mg REAL, na REAL, zn REAL
        );
    """)

    countries = {}
    def get_country_id(name: str) -> int:
        if not name:
            name = "Global"
        cid = countries.get(name)
        if cid is None:
            cid = len(countries) + 1
            countries[name] = cid
            conn.execute("INSERT INTO countries(id, name) VALUES(?, ?)", (cid, name))
        return cid

    total_rows = 0
    genuine_rows = 0
    estimated_rows = 0
    micro_rows = 0

    food_batch = []
    micro_batch = []
    BATCH_SIZE = 25000

    with zipfile.ZipFile(ZIP_PATH, "r") as outer_zip:
        with outer_zip.open(XLSX_ENTRY, "r") as xlsx_stream:
            with zipfile.ZipFile(xlsx_stream, "r") as xz:
                for sheet_name in DATA_SHEETS:
                    st0 = time.time()
                    sheet_rows = 0
                    with xz.open(sheet_name, "r") as sf:
                        context = ET.iterparse(sf, events=("end",))
                        for event, elem in context:
                            if elem.tag != ROW_TAG:
                                continue
                            r_attr = elem.attrib.get("r", "")
                            if r_attr == "1":
                                elem.clear()
                                continue

                            vals = [None] * 22
                            for cell in elem:
                                if cell.tag != CELL_TAG:
                                    continue
                                idx = col_index(cell.attrib.get("r", ""))
                                if idx < 0:
                                    continue
                                t_attr = cell.attrib.get("t", "")
                                if t_attr == "inlineStr":
                                    text_node = cell.find(".//" + TEXT_TAG)
                                    if text_node is not None:
                                        vals[idx] = text_node.text
                                else:
                                    v_node = cell.find(VAL_TAG)
                                    if v_node is not None:
                                        vals[idx] = v_node.text

                            elem.clear()

                            name = (vals[0] or "").strip()
                            if not name:
                                continue

                            country = (vals[1] or "Global").strip()
                            cid = get_country_id(country)
                            source = vals[2] or ""
                            is_est = 1 if "AI estimate" in source else 0
                            if is_est:
                                estimated_rows += 1
                            else:
                                genuine_rows += 1

                            kcal = round(to_float(vals[3], 0.0), 1)
                            carbs = round(to_float(vals[4], 0.0), 1)
                            protein = round(to_float(vals[5], 0.0), 1)
                            fats = round(to_float(vals[6], 0.0), 1)
                            fiber = round(to_float(vals[7], 0.0), 1)
                            serving_f = to_float(vals[18], None)
                            serving_g = int(round(serving_f)) if serving_f and serving_f > 0 else None
                            is_regional = 1 if country.lower() == "india" else 0
                            diet = diet_code(vals[20])

                            total_rows += 1
                            sheet_rows += 1
                            fid = total_rows

                            food_batch.append((
                                fid, name, cid, kcal, carbs, protein, fats, fiber,
                                serving_g, is_est, diet, is_regional
                            ))

                            # Micronutrients only when present
                            m_vals = [to_float(vals[i], None) for i in range(8, 17)]
                            if any(v is not None for v in m_vals):
                                micro_rows += 1
                                micro_batch.append((
                                    fid,
                                    *[round(v, 2) if v is not None else None for v in m_vals]
                                ))

                            if len(food_batch) >= BATCH_SIZE:
                                conn.executemany(
                                    "INSERT INTO foods VALUES(?,?,?,?,?,?,?,?,?,?,?,?)",
                                    food_batch
                                )
                                food_batch.clear()
                                if micro_batch:
                                    conn.executemany(
                                        "INSERT INTO food_micros VALUES(?,?,?,?,?,?,?,?,?,?)",
                                        micro_batch
                                    )
                                    micro_batch.clear()
                                if total_rows % 250000 == 0:
                                    print(f"PROGRESS rows={total_rows} elapsed={time.time()-t0:.1f}s", flush=True)

                    print(f"SHEET_DONE {sheet_name} rows={sheet_rows} total={total_rows} elapsed={time.time()-st0:.1f}s", flush=True)

    if food_batch:
        conn.executemany("INSERT INTO foods VALUES(?,?,?,?,?,?,?,?,?,?,?,?)", food_batch)
        food_batch.clear()
    if micro_batch:
        conn.executemany("INSERT INTO food_micros VALUES(?,?,?,?,?,?,?,?,?,?)", micro_batch)
        micro_batch.clear()

    print("BUILDING_FTS4_INDEX...", flush=True)
    ft0 = time.time()
    conn.execute("CREATE VIRTUAL TABLE foods_fts USING fts4(content='foods', name, tokenize=unicode61)")
    conn.execute("INSERT INTO foods_fts(foods_fts) VALUES('rebuild')")
    conn.execute("CREATE INDEX idx_foods_regional ON foods(is_regional, is_est)")
    conn.execute("CREATE INDEX idx_foods_country ON foods(country_id)")

    conn.executemany("INSERT INTO meta(k, v) VALUES(?, ?)", [
        ("version", "3.5m-allmain5-v1"),
        ("total_rows", str(total_rows)),
        ("genuine_rows", str(genuine_rows)),
        ("estimated_rows", str(estimated_rows)),
        ("micro_rows", str(micro_rows)),
        ("countries", str(len(countries))),
    ])
    conn.commit()

    # Quick benchmark check on FTS4 search latency!
    qt0 = time.time()
    hits = conn.execute(
        "SELECT f.name, f.kcal, f.protein FROM foods_fts JOIN foods f ON f.id = foods_fts.rowid WHERE foods_fts MATCH 'chicken* biryani*' LIMIT 10"
    ).fetchall()
    q_ms = (time.time() - qt0) * 1000.0
    print(f"FTS4_BUILT elapsed={time.time()-ft0:.1f}s sample_query_ms={q_ms:.1f} sample_hits={len(hits)}", flush=True)

    conn.execute("ANALYZE")
    conn.commit()
    conn.close()

    raw_size = os.path.getsize(RAW_DB_PATH)
    print(f"COMPRESSING raw_db_bytes={raw_size}...", flush=True)
    ct0 = time.time()
    with open(RAW_DB_PATH, "rb") as src, gzip.open(FINAL_GZ_PATH, "wb", compresslevel=6) as dst:
        shutil.copyfileobj(src, dst, length=1024 * 1024)
    os.remove(RAW_DB_PATH)
    gz_size = os.path.getsize(FINAL_GZ_PATH)

    meta = {
        "version": "3.5m-allmain5-v1",
        "source_zip": os.path.basename(ZIP_PATH),
        "total_rows": total_rows,
        "genuine_rows": genuine_rows,
        "estimated_rows": estimated_rows,
        "micro_rows": micro_rows,
        "countries": len(countries),
        "raw_db_bytes": raw_size,
        "gz_db_bytes": gz_size,
        "fts_engine": "fts4-external-content-unicode61",
        "sample_query_ms": round(q_ms, 2),
        "build_seconds": round(time.time() - t0, 1),
    }
    with open(META_PATH, "w", encoding="utf-8") as mf:
        json.dump(meta, mf, indent=2)

    print("DONE:", json.dumps(meta), flush=True)

if __name__ == "__main__":
    main()
