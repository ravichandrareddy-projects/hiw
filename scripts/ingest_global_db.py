#!/usr/bin/env python3
"""
Ingest the complete 1M+ Global-Food-Nutrition-Database.xlsx (1,048,575 rows across 41 countries
+ India per-serving published sheet + curated assets/food_nutrition_db.json),
ensure clean Big-5 macros (Calories, Carbs, Protein, Fats, Fiber) + all 9 micronutrients when
published, fix kJ outliers, deduplicate intelligently keeping highest-completeness records,
and export compact gzipped TSV assets (`assets/food_data/<country>.tsv.gz`) + `categories_meta.json`.
"""

import glob
import gzip
import html
import io
import json
import os
import re
import sys
import zipfile
from collections import defaultdict

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
REPO_ROOT = os.path.dirname(SCRIPT_DIR)
ASSETS_DIR = os.path.join(REPO_ROOT, 'assets')
DATA_DIR = os.path.join(ASSETS_DIR, 'food_data')

DEFAULT_ZIP_CANDIDATES = [
    os.path.expanduser(r'~\Downloads\Global-Food-Nutrition-Database (1).zip'),
    os.path.expanduser(r'~\Downloads\Global-Food-Nutrition-Database.zip'),
    '/home/valtooy/Downloads/Global-Food-Nutrition-Database (1).zip',
    '/home/valtooy/Downloads/Global-Food-Nutrition-Database.zip',
]

# All 41 countries in Global-Food-Nutrition-Database (1).zip
# key = lowercase country name in sheet1 -> (id, display_name, country_name, flag, description)
COUNTRY_MAP = {
    'india': ('india', 'Indian Cuisine', 'India', '🇮🇳', 'IFCT ICMR-NIN, INDB, regional recipes, sweets & dishes'),
    'usa': ('usa', 'American / USA', 'United States', '🇺🇸', 'USDA FoodData Central 2026 & USA market database'),
    'uk': ('uk', 'British / UK', 'United Kingdom', '🇬🇧', 'United Kingdom national composition & market database'),
    'canada': ('canada', 'Canadian Cuisine', 'Canada', '🇨🇦', 'Canada national composition & market database'),
    'germany': ('germany', 'German Cuisine', 'Germany', '🇩🇪', 'Germany national composition & market database'),
    'france': ('france', 'French Cuisine', 'France', '🇫🇷', 'France national composition & market database'),
    'italy': ('italy', 'Italian & Mediterranean', 'Italy', '🇮🇹', 'Italy national composition & market database'),
    'spain': ('spain', 'Spanish Cuisine', 'Spain', '🇪🇸', 'Spain national composition & market database'),
    'australia': ('australia', 'Australian Cuisine', 'Australia', '🇦🇺', 'Australia national composition & market database'),
    'netherlands': ('netherlands', 'Dutch & European', 'Netherlands', '🇳🇱', 'Netherlands national composition & market database'),
    'japan': ('japan', 'Japanese & Asian', 'Japan', '🇯🇵', 'Japan national composition & market database'),
    'austria': ('austria', 'Austrian Cuisine', 'Austria', '🇦🇹', 'Austria market & food composition database'),
    'belgium': ('belgium', 'Belgian Cuisine', 'Belgium', '🇧🇪', 'Belgium market & food composition database'),
    'brazil': ('brazil', 'Brazilian Cuisine', 'Brazil', '🇧🇷', 'Brazil market & food composition database'),
    'bulgaria': ('bulgaria', 'Bulgarian Cuisine', 'Bulgaria', '🇧🇬', 'Bulgaria market & food composition database'),
    'czech republic': ('czech_republic', 'Czech Cuisine', 'Czech Republic', '🇨🇿', 'Czech Republic market & food composition database'),
    'denmark': ('denmark', 'Danish Cuisine', 'Denmark', '🇩🇰', 'Denmark market & food composition database'),
    'finland': ('finland', 'Finnish Cuisine', 'Finland', '🇫🇮', 'Finland market & food composition database'),
    'hungary': ('hungary', 'Hungarian Cuisine', 'Hungary', '🇭🇺', 'Hungary market & food composition database'),
    'ireland': ('ireland', 'Irish Cuisine', 'Ireland', '🇮🇪', 'Ireland market & food composition database'),
    'israel': ('israel', 'Israeli Cuisine', 'Israel', '🇮🇱', 'Israel market & food composition database'),
    'luxembourg': ('luxembourg', 'Luxembourg Cuisine', 'Luxembourg', '🇱🇺', 'Luxembourg market & food composition database'),
    'mexico': ('mexico', 'Mexican Cuisine', 'Mexico', '🇲🇽', 'Mexico market & food composition database'),
    'new zealand': ('new_zealand', 'New Zealand Cuisine', 'New Zealand', '🇳🇿', 'New Zealand market & food composition database'),
    'norway': ('norway', 'Norwegian Cuisine', 'Norway', '🇳🇴', 'Norway market & food composition database'),
    'poland': ('poland', 'Polish Cuisine', 'Poland', '🇵🇱', 'Poland market & food composition database'),
    'portugal': ('portugal', 'Portuguese Cuisine', 'Portugal', '🇵🇹', 'Portugal market & food composition database'),
    'romania': ('romania', 'Romanian Cuisine', 'Romania', '🇷🇴', 'Romania market & food composition database'),
    'russia': ('russia', 'Russian Cuisine', 'Russia', '🇷🇺', 'Russia market & food composition database'),
    'sweden': ('sweden', 'Swedish Cuisine', 'Sweden', '🇸🇪', 'Sweden market & food composition database'),
    'switzerland': ('switzerland', 'Swiss Cuisine', 'Switzerland', '🇨🇭', 'Switzerland market & food composition database'),
    'thailand': ('thailand', 'Thai Cuisine', 'Thailand', '🇹🇭', 'Thailand market & food composition database'),
    'argentina': ('argentina', 'Argentine Cuisine', 'Argentina', '🇦🇷', 'Argentina market & food composition database'),
    'lithuania': ('lithuania', 'Lithuanian Cuisine', 'Lithuania', '🇱🇹', 'Lithuania market & food composition database'),
    'greece': ('greece', 'Greek Cuisine', 'Greece', '🇬🇷', 'Greece market & food composition database'),
    'singapore': ('singapore', 'Singaporean Cuisine', 'Singapore', '🇸🇬', 'Singapore market & food composition database'),
    'south africa': ('south_africa', 'South African Cuisine', 'South Africa', '🇿🇦', 'South Africa market & food composition database'),
    'colombia': ('colombia', 'Colombian Cuisine', 'Colombia', '🇨🇴', 'Colombia market & food composition database'),
    'estonia': ('estonia', 'Estonian Cuisine', 'Estonia', '🇪🇪', 'Estonia market & food composition database'),
    'saudi arabia': ('saudi_arabia', 'Saudi Arabian Cuisine', 'Saudi Arabia', '🇸🇦', 'Saudi Arabia market & food composition database'),
    'turkey': ('turkey', 'Turkish Cuisine', 'Turkey', '🇹🇷', 'Turkey market & food composition database'),
}

ID_TO_META = {v[0]: v for v in COUNTRY_MAP.values()}

ORDERED_IDS = [
    'india', 'usa', 'uk', 'canada', 'germany', 'france', 'italy', 'spain',
    'australia', 'netherlands', 'japan',
    'austria', 'belgium', 'brazil', 'bulgaria', 'czech_republic', 'denmark',
    'finland', 'hungary', 'ireland', 'israel', 'luxembourg', 'mexico',
    'new_zealand', 'norway', 'poland', 'portugal', 'romania', 'russia',
    'sweden', 'switzerland', 'thailand', 'argentina', 'lithuania', 'greece',
    'singapore', 'south_africa', 'colombia', 'estonia', 'saudi_arabia', 'turkey',
]

KEEP_UPPER_TOKENS = {
    'USA', 'US', 'UK', 'BBQ', 'BLT', 'MSG', 'IPA', 'GMO', 'GF', 'DF',
    'OZ', 'LB', 'LBS', 'FL', 'CT', 'PK', 'EA', 'KG', 'ML', 'MG', 'IU',
    'USDA', 'FDC', 'TV', 'XL', 'XXL', 'MD', 'LG', 'SM', 'JR', 'SR',
}

ZERO_CAL_KEYWORDS = (
    'water', 'tea', 'coffee', 'espresso', 'diet', 'zero', 'sugar free',
    'sparkling', 'seltzer', 'soda', 'club soda', 'tonic', 'vinegar',
    'salt', 'baking soda', 'ice', 'broth', 'stevia', 'sweetener',
)

COL_LETTER_MAP = {
    b'A': 0, b'B': 1, b'C': 2, b'D': 3, b'E': 4, b'F': 5, b'G': 6, b'H': 7,
    b'I': 8, b'J': 9, b'K': 10, b'L': 11, b'M': 12, b'N': 13, b'O': 14,
    b'P': 15, b'Q': 16, b'R': 17, b'S': 18, b'T': 19, b'U': 20, b'V': 21,
}

CELL_RE = re.compile(
    rb'<c r="([A-Z]+)\d+"[^>]*?(?:t="([^"]+)")?[^>]*>(?:<is><t[^>]*>(.*?)</t></is>|<v>([^<]*)</v>)?'
)


def clean_text(v, default=''):
    if v is None:
        return default
    if isinstance(v, bytes):
        v = v.decode('utf-8', 'ignore')
    if '&' in v:
        v = html.unescape(v)
    s = ' '.join(v.replace('\t', ' ').replace('\r', ' ').replace('\n', ' ').split()).strip()
    return s if s else default


def smart_title_if_all_caps(name):
    """Turn screaming ALL-CAPS USDA branded names into readable Title Case while preserving units/acronyms."""
    letters = [c for c in name if c.isalpha()]
    if len(letters) < 4 or not all(c.isupper() for c in letters):
        return name
    words = name.split(' ')
    out = []
    for w in words:
        stripped = w.strip(',.()/-')
        if stripped in KEEP_UPPER_TOKENS or re.match(r'^\d+(\.\d+)?(OZ|CT|LB|LBS|PK|G|ML|MG|KG)$', stripped):
            out.append(w)
        else:
            out.append(w.capitalize())
    return ' '.join(out)


def safe_float(v, default=0.0):
    if v is None or v == '' or v == b'':
        return default
    try:
        if isinstance(v, bytes):
            v = v.decode('utf-8', 'ignore')
        s = str(v).replace('<', '').replace('>', '').replace('~', '').strip()
        if not s or s.lower() == 'nan':
            return default
        val = float(s)
        if val < 0:
            return default
        return round(val, 2)
    except Exception:
        return default


def safe_int(v, default=0):
    if v is None or v == '' or v == b'':
        return default
    try:
        if isinstance(v, bytes):
            v = v.decode('utf-8', 'ignore')
        s = str(v).replace('<', '').replace('>', '').replace('~', '').strip()
        if not s or s.lower() == 'nan':
            return default
        val = int(round(float(s)))
        return val if val >= 0 else default
    except Exception:
        return default


def fix_and_fill_calories(raw_cals, protein, carbs, fats):
    """Fix kJ-leaked values (>930 kcal/100g) or fill blank calories via Atwater if macros present."""
    atwater = 4.0 * protein + 4.0 * carbs + 9.0 * fats
    if raw_cals <= 0 and atwater > 0:
        return min(900, int(round(atwater)))
    if raw_cals <= 930:
        return raw_cals
    kj_to_kcal = raw_cals / 4.184
    if 0 < atwater <= 930:
        if kj_to_kcal <= 930 and abs(kj_to_kcal - atwater) <= max(45.0, 0.25 * atwater):
            return int(round(kj_to_kcal))
        return int(round(atwater))
    if kj_to_kcal <= 930:
        return int(round(kj_to_kcal))
    return 900


def compute_health_score(calories, protein, fiber, sodium):
    score = 75.0
    if calories > 450:
        score -= min(25.0, (calories - 450) / 20.0)
    elif calories < 150:
        score += 5.0
    if fiber > 3.0:
        score += min(15.0, fiber * 2.0)
    if protein > 10.0:
        score += min(15.0, (protein - 10.0) * 1.5)
    if sodium > 600:
        score -= min(20.0, (sodium - 600) / 50.0)
    return round(max(20.0, min(100.0, score)), 1)


def score_record(rec, is_existing=False):
    s = 0
    if is_existing:
        s += 250
    if rec[6] > 0:  # calories
        s += 1000
    if rec[7] > 0 or rec[8] > 0 or rec[9] > 0:  # protein, carbs, fats
        s += 250
    if rec[10] > 0:  # fiber
        s += 100
    non_zero_micros = sum(1 for v in rec[12:21] if v > 0)
    s += non_zero_micros * 20
    su = rec[4].lower()
    if su and su not in ('1 serving', '100g', '1 portion', '100 g'):
        s += 50
    if rec[5] != 100:
        s += 20
    if not rec[0].isupper():
        s += 25
    return s


def fmt_num(v):
    if v == 0 or v == 0.0:
        return '0'
    if isinstance(v, int) or float(v).is_integer():
        return str(int(v))
    return f"{float(v):.2f}".rstrip('0').rstrip('.')


def make_tuple(
    name, region, diet, meal_type, serving_unit, serving_weight_g,
    cals, protein, carbs, fats, fiber, score,
    vit_a, vit_c, vit_b6, calcium, iron, potassium, magnesium, sodium, zinc,
):
    return (
        name, region, diet, meal_type, serving_unit, serving_weight_g,
        cals, protein, carbs, fats, fiber, score,
        vit_a, vit_c, vit_b6, calcium, iron, potassium, magnesium, sodium, zinc,
    )


def load_curated_india():
    """Load curated primary Indian dishes from assets/food_nutrition_db.json."""
    records = {}
    json_path = os.path.join(ASSETS_DIR, 'food_nutrition_db.json')
    if not os.path.exists(json_path):
        return records
    with open(json_path, 'r', encoding='utf-8') as f:
        arr = json.load(f)
    for item in arr:
        name = clean_text(item.get('name'))
        if len(name) < 2:
            continue
        m = item.get('micronutrients_per_100g') or {}
        protein = safe_float(item.get('protein_g'), 0.0)
        carbs = safe_float(item.get('carbs_g'), 0.0)
        fats = safe_float(item.get('fats_g'), 0.0)
        fiber = safe_float(item.get('fiber_g'), 0.0)
        cals = fix_and_fill_calories(safe_int(item.get('calories_per_100g'), 0), protein, carbs, fats)
        rec = make_tuple(
            name,
            clean_text(item.get('region'), 'India'),
            clean_text(item.get('diet'), 'Veg'),
            clean_text(item.get('meal_type'), 'Meal'),
            clean_text(item.get('serving_unit'), '1 serving'),
            max(1, min(2000, safe_int(item.get('serving_weight_g'), 100))),
            cals, protein, carbs, fats, fiber,
            safe_float(item.get('healthy_score'), 75.0),
            safe_float(m.get('vitamin_a_ug'), 0.0),
            safe_float(m.get('vitamin_c_mg'), 0.0),
            safe_float(m.get('vitamin_b6_mg'), 0.0),
            safe_float(m.get('calcium_mg'), 0.0),
            safe_float(m.get('iron_mg'), 0.0),
            safe_float(m.get('potassium_mg'), 0.0),
            safe_float(m.get('magnesium_mg'), 0.0),
            safe_float(m.get('sodium_mg'), 0.0),
            safe_float(m.get('zinc_mg'), 0.0),
        )
        key = (name.lower(), cals, round(protein, 1), round(carbs, 1), round(fats, 1))
        sc = score_record(rec, is_existing=True)
        if key not in records or sc > records[key][0]:
            records[key] = (sc, rec)
    print(f"Loaded curated India JSON: {len(records):,} items")
    return records


def stream_xlsx_rows(xf, sheet_path):
    """Fast chunked XML row generator for inlineStr/numeric Excel sheets."""
    f = xf.open(sheet_path)
    buf = b''
    first = True
    while True:
        chunk = f.read(4 * 1024 * 1024)
        if not chunk:
            break
        buf += chunk
        parts = buf.split(b'</row>')
        buf = parts[-1]
        for row in parts[:-1]:
            idx_row = row.find(b'<row ')
            if idx_row == -1:
                continue
            if first:
                first = False
                continue
            cols = {}
            for m in CELL_RE.finditer(row, idx_row):
                col_idx = COL_LETTER_MAP.get(m.group(1))
                if col_idx is None:
                    continue
                val = m.group(3) if m.group(3) is not None else m.group(4)
                if val:
                    cols[col_idx] = val
            yield cols


def find_zip_path():
    if len(sys.argv) > 1 and os.path.exists(sys.argv[1]):
        return sys.argv[1]
    for p in DEFAULT_ZIP_CANDIDATES:
        if os.path.exists(p):
            return p
    raise FileNotFoundError("Could not locate Global-Food-Nutrition-Database zip archive.")


def ingest_all(zip_path):
    print(f"Reading archive: {zip_path}")
    data_by_cat = {cid: {} for cid in ORDERED_IDS}
    # 1. Seed curated India dishes first
    data_by_cat['india'] = load_curated_india()
    curated_india_names = {pair[1][0].lower() for pair in data_by_cat['india'].values()}

    with zipfile.ZipFile(zip_path, 'r') as outer:
        xlsx_name = next(n for n in outer.namelist() if n.endswith('.xlsx'))
        xlsx_bytes = outer.read(xlsx_name)

    with zipfile.ZipFile(io.BytesIO(xlsx_bytes), 'r') as xf:
        # 2. Stream sheet1.xml (1,048,575 rows across 41 countries)
        print("Streaming Database sheet (sheet1.xml)...")
        total_rows = 0
        kept_rows = 0
        skipped_empty_macros = 0
        skipped_unknown_country = 0
        dedup_collapsed = 0

        for cur in stream_xlsx_rows(xf, 'xl/worksheets/sheet1.xml'):
            total_rows += 1
            raw_name = clean_text(cur.get(0))
            if len(raw_name) < 2 or not any(ch.isalpha() for ch in raw_name):
                continue

            country_raw = clean_text(cur.get(1)).lower()
            meta = COUNTRY_MAP.get(country_raw)
            if not meta:
                skipped_unknown_country += 1
                continue
            cid, _, default_country_name, _, _ = meta

            name = smart_title_if_all_caps(raw_name)
            name_lower = name.lower()

            carbs = safe_float(cur.get(4), 0.0)
            protein = safe_float(cur.get(5), 0.0)
            fats = safe_float(cur.get(6), 0.0)
            fiber = safe_float(cur.get(7), 0.0)
            raw_cals = safe_int(cur.get(3), 0)
            cals = fix_and_fill_calories(raw_cals, protein, carbs, fats)

            # Ensure Big-5 nutrition presence: drop only rows where ALL Big-5 cells are blank
            # (keep genuine 0-kcal items like water/tea/diet drinks in any language where 0 was published)
            has_published_big5 = any(col in cur for col in (3, 4, 5, 6, 7))
            if not has_published_big5:
                skipped_empty_macros += 1
                continue

            vit_a = safe_float(cur.get(8), 0.0)
            vit_c = safe_float(cur.get(9), 0.0)
            vit_b6 = safe_float(cur.get(10), 0.0)
            calcium = safe_float(cur.get(11), 0.0)
            iron = safe_float(cur.get(12), 0.0)
            potassium = safe_float(cur.get(13), 0.0)
            magnesium = safe_float(cur.get(14), 0.0)
            sodium = safe_float(cur.get(15), 0.0)
            zinc = safe_float(cur.get(16), 0.0)

            typical_serving = clean_text(cur.get(17), '1 serving')
            if typical_serving.lower() == 'nan':
                typical_serving = '1 serving'
            serving_weight = safe_int(cur.get(18), 100)
            if serving_weight <= 0 or serving_weight > 2000:
                serving_weight = 100

            region = clean_text(cur.get(19), default_country_name)
            if region.upper() == 'USA':
                region = 'United States'
            elif region.upper() == 'UK':
                region = 'United Kingdom'

            diet = clean_text(cur.get(20), 'Standard')
            meal_type = clean_text(cur.get(21), 'Meal')
            score = compute_health_score(cals, protein, fiber, sodium)

            rec = make_tuple(
                name, region, diet, meal_type, typical_serving, serving_weight,
                cals, protein, carbs, fats, fiber, score,
                vit_a, vit_c, vit_b6, calcium, iron, potassium, magnesium, sodium, zinc,
            )

            # Dedupe exact duplicate (name + Big-5 profile + serving weight) while keeping distinct branded products
            dedup_key = (
                name_lower,
                cals,
                round(protein, 1),
                round(carbs, 1),
                round(fats, 1),
                round(fiber, 1),
                serving_weight,
            )
            sc = score_record(rec, is_existing=False)
            bucket = data_by_cat[cid]
            if dedup_key not in bucket:
                bucket[dedup_key] = (sc, rec)
                kept_rows += 1
            else:
                dedup_collapsed += 1
                if sc > bucket[dedup_key][0]:
                    bucket[dedup_key] = (sc, rec)

        print(
            f"Sheet1 streamed: {total_rows:,} rows | kept={kept_rows:,} | "
            f"dedup_collapsed={dedup_collapsed:,} | skipped_empty_macros={skipped_empty_macros:,} | "
            f"skipped_unknown_country={skipped_unknown_country:,}"
        )

        # 3. Also merge sheet4.xml (India per-serving published, 8,309 dishes) for dishes not already in India
        if 'xl/worksheets/sheet4.xml' in xf.namelist():
            print("Streaming India per-serving sheet (sheet4.xml)...")
            india_bucket = data_by_cat['india']
            existing_india_names = {pair[1][0].lower() for pair in india_bucket.values()} | curated_india_names
            added_s4 = 0
            for cur in stream_xlsx_rows(xf, 'xl/worksheets/sheet4.xml'):
                raw_name = clean_text(cur.get(0))
                if len(raw_name) < 2 or not any(ch.isalpha() for ch in raw_name):
                    continue
                if raw_name.lower() in existing_india_names:
                    continue
                # sheet4 columns:
                # 0:Item name, 1:Category, 2:Serving(pub), 3:Typical serving, 4:Serving weight(g),
                # 5:Calories, 6:Carbs, 7:Protein, 8:Fats, 9:Fiber,
                # 10:VitA, 11:VitC, 12:VitB6, 13:Calcium, 14:Iron, 15:Potassium, 16:Magnesium, 17:Sodium, 18:Zinc
                cat = clean_text(cur.get(1), 'Indian')
                typical_serving = clean_text(cur.get(3)) or clean_text(cur.get(2), '1 serving')
                serv_w = safe_int(cur.get(4), 150)
                if serv_w <= 0 or serv_w > 2000:
                    serv_w = 150
                carbs = safe_float(cur.get(6), 0.0)
                protein = safe_float(cur.get(7), 0.0)
                fats = safe_float(cur.get(8), 0.0)
                fiber = safe_float(cur.get(9), 0.0)
                cals = fix_and_fill_calories(safe_int(cur.get(5), 0), protein, carbs, fats)
                if cals == 0 and protein == 0 and carbs == 0 and fats == 0 and fiber == 0:
                    continue
                # Convert per-serving published values to per-100g normalized scale for uniform FoodNutritionRecord math
                scale = 100.0 / serv_w if serv_w > 0 else 1.0
                cals_100 = min(900, int(round(cals * scale)))
                p_100 = min(100.0, round(protein * scale, 2))
                c_100 = min(100.0, round(carbs * scale, 2))
                f_100 = min(100.0, round(fats * scale, 2))
                fib_100 = min(100.0, round(fiber * scale, 2))
                sodium_100 = round(safe_float(cur.get(17), 0.0) * scale, 2)
                score = compute_health_score(cals_100, p_100, fib_100, sodium_100)
                diet = 'Non-Veg' if any(w in raw_name.lower() for w in ('chicken', 'mutton', 'fish', 'prawn', 'egg', 'lamb', 'keema', 'meat')) else 'Veg'
                rec = make_tuple(
                    raw_name, cat.title(), diet, 'Meal', typical_serving, serv_w,
                    cals_100, p_100, c_100, f_100, fib_100, score,
                    round(safe_float(cur.get(10), 0.0) * scale, 2),
                    round(safe_float(cur.get(11), 0.0) * scale, 2),
                    round(safe_float(cur.get(12), 0.0) * scale, 2),
                    round(safe_float(cur.get(13), 0.0) * scale, 2),
                    round(safe_float(cur.get(14), 0.0) * scale, 2),
                    round(safe_float(cur.get(15), 0.0) * scale, 2),
                    round(safe_float(cur.get(16), 0.0) * scale, 2),
                    sodium_100,
                    round(safe_float(cur.get(18), 0.0) * scale, 2),
                )
                key = (raw_name.lower(), cals_100, round(p_100, 1), round(c_100, 1), round(f_100, 1))
                india_bucket[key] = (score_record(rec), rec)
                existing_india_names.add(raw_name.lower())
                added_s4 += 1
            print(f"Added {added_s4:,} unique Indian recipes from India per-serving sheet.")

    return data_by_cat


def export_tsv_gz_and_meta(data_by_cat):
    os.makedirs(DATA_DIR, exist_ok=True)
    # Remove old country .json or stale .tsv.gz files
    for old_f in glob.glob(os.path.join(DATA_DIR, '*.json')):
        if os.path.basename(old_f) != 'categories_meta.json':
            os.remove(old_f)
    for old_gz in glob.glob(os.path.join(DATA_DIR, '*.tsv.gz')):
        os.remove(old_gz)

    meta = []
    total_size_mb = 0.0
    total_items = 0

    for cid in ORDERED_IDS:
        _, display_name, country_name, flag, desc = ID_TO_META[cid]
        items = [pair[1] for pair in data_by_cat[cid].values()]
        if not items:
            continue
        lines = []
        for r in items:
            cols = [
                r[0], r[1], r[2], r[3], r[4],
                str(r[5]), str(r[6]),
                fmt_num(r[7]), fmt_num(r[8]), fmt_num(r[9]), fmt_num(r[10]), fmt_num(r[11]),
                fmt_num(r[12]), fmt_num(r[13]), fmt_num(r[14]), fmt_num(r[15]), fmt_num(r[16]),
                fmt_num(r[17]), fmt_num(r[18]), fmt_num(r[19]), fmt_num(r[20]),
            ]
            lines.append('\t'.join(cols))

        raw_bytes = ('\n'.join(lines)).encode('utf-8')
        out_path = os.path.join(DATA_DIR, f'{cid}.tsv.gz')
        with gzip.open(out_path, 'wb', compresslevel=6) as gz:
            gz.write(raw_bytes)

        mb = os.path.getsize(out_path) / (1024 * 1024)
        total_size_mb += mb
        total_items += len(items)
        print(f"Exported {cid:16s}: {len(items):7,d} items | {mb:5.2f} MB gz ({len(raw_bytes)/(1024*1024):5.2f} MB raw)")

        meta.append({
            'id': cid,
            'name': display_name,
            'country': country_name,
            'flag': flag,
            'count': len(items),
            'description': desc,
            'asset': f'assets/food_data/{cid}.tsv.gz',
        })

    meta_path = os.path.join(DATA_DIR, 'categories_meta.json')
    with open(meta_path, 'w', encoding='utf-8') as f:
        json.dump(meta, f, indent=2, ensure_ascii=False)

    print(f"\n=== COMPLETED 1M+ EXPORT! Countries: {len(meta)} | Total items: {total_items:,} | Total gz size: {total_size_mb:.2f} MB ===")


if __name__ == '__main__':
    zp = find_zip_path()
    cats = ingest_all(zp)
    export_tsv_gz_and_meta(cats)
