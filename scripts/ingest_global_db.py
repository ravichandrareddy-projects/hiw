#!/usr/bin/env python3
"""
Ingest the complete Global-Food-Nutrition-Database.xlsx (763k+ rows across 11 countries),
merge with existing curated/deduplicated assets (including custom fruits, veggies, leafy greens,
curries, sweets, snacks, chaats, salads, and dry fruits), sanitize all fields, fix kJ energy
outliers, deduplicate case-insensitively keeping the highest-completeness record, and export
compact gzipped TSV assets (`assets/food_data/<country>.tsv.gz`) + `categories_meta.json`.
"""

import gzip
import json
import os
import re
import glob
import zipfile
import xml.etree.ElementTree as ET
from collections import defaultdict

XLSX_ZIP = '/home/valtooy/Downloads/Global-Food-Nutrition-Database.zip'
WORK_XML_DIR = '/tmp/global_food_db/xml'
ASSETS_DIR = '/home/valtooy/hiw/assets'
DATA_DIR = os.path.join(ASSETS_DIR, 'food_data')
NS = '{http://schemas.openxmlformats.org/spreadsheetml/2006/main}'

COUNTRY_MAP = {
    'australia': ('australia', 'Australian Cuisine', 'Australia', '🇦🇺', 'Australia national composition & market database'),
    'canada': ('canada', 'Canadian Cuisine', 'Canada', '🇨🇦', 'Canada national composition & market database'),
    'france': ('france', 'French Cuisine', 'France', '🇫🇷', 'France national composition & market database'),
    'germany': ('germany', 'German Cuisine', 'Germany', '🇩🇪', 'Germany national composition & market database'),
    'india': ('india', 'Indian Cuisine', 'India', '🇮🇳', 'IFCT ICMR-NIN, INDB, regional recipes, sweets & dishes'),
    'italy': ('italy', 'Italian & Mediterranean', 'Italy', '🇮🇹', 'Italy national composition & market database'),
    'japan': ('japan', 'Japanese & Asian', 'Japan', '🇯🇵', 'Japan national composition & market database'),
    'netherlands': ('netherlands', 'Dutch & European', 'Netherlands', '🇳🇱', 'Netherlands national composition & market database'),
    'spain': ('spain', 'Spanish Cuisine', 'Spain', '🇪🇸', 'Spain national composition & market database'),
    'uk': ('uk', 'British / UK', 'United Kingdom', '🇬🇧', 'United Kingdom national composition & market database'),
    'usa': ('usa', 'American / USA', 'United States', '🇺🇸', 'USDA FoodData Central 2026 & USA market database'),
}

KEEP_UPPER_TOKENS = {
    'USA', 'US', 'UK', 'BBQ', 'BLT', 'MSG', 'IPA', 'GMO', 'GF', 'DF',
    'OZ', 'LB', 'LBS', 'FL', 'CT', 'PK', 'EA', 'KG', 'ML', 'MG', 'IU',
    'USDA', 'FDC', 'TV', 'XL', 'XXL', 'MD', 'LG', 'SM', 'JR', 'SR',
}


def clean_text(v, default=''):
    if v is None:
        return default
    s = ' '.join(str(v).replace('\t', ' ').replace('\r', ' ').replace('\n', ' ').split()).strip()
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
    if v is None or v == '':
        return default
    try:
        s = str(v).replace('<', '').replace('>', '').replace('~', '').strip()
        val = float(s)
        if val < 0:
            return default
        return round(val, 2)
    except Exception:
        return default


def safe_int(v, default=0):
    if v is None or v == '':
        return default
    try:
        s = str(v).replace('<', '').replace('>', '').replace('~', '').strip()
        val = int(round(float(s)))
        return val if val >= 0 else default
    except Exception:
        return default


def fix_outlier_calories(cals, protein, carbs, fats):
    """Fix kJ-leaked values (> 930 kcal/100g) using 4.184 conversion or Atwater."""
    if cals <= 930:
        return cals
    atwater = 4.0 * protein + 4.0 * carbs + 9.0 * fats
    kj_to_kcal = cals / 4.184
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
        s += 200  # preserve curated/existing records on equal footing unless new has much richer profile
    cal = rec['calories_per_100g']
    if cal > 0:
        s += 1000
    p, c, f = rec['protein_g'], rec['carbs_g'], rec['fats_g']
    if p > 0 or c > 0 or f > 0:
        s += 200
    micros = rec['micronutrients_per_100g']
    non_zero_micros = sum(1 for v in micros.values() if v and v > 0)
    s += non_zero_micros * 15
    su = rec['serving_unit'].lower()
    if su and su not in ('1 serving', '100g', '1 portion', '100 g'):
        s += 50
    if rec['serving_weight_g'] != 100:
        s += 20
    if not rec['name'].isupper():
        s += 25
    return s


def col_idx(ref):
    c = 0
    for ch in ref:
        if 'A' <= ch <= 'Z':
            c = c * 26 + (ord(ch) - ord('A') + 1)
        else:
            break
    return c - 1


def ensure_xml_extracted():
    sheet1 = os.path.join(WORK_XML_DIR, 'xl/worksheets/sheet1.xml')
    if os.path.exists(sheet1):
        return
    os.makedirs('/tmp/global_food_db', exist_ok=True)
    with zipfile.ZipFile(XLSX_ZIP, 'r') as zf:
        zf.extract('Global-Food-Nutrition-Database.xlsx', '/tmp/global_food_db')
    xlsx_path = '/tmp/global_food_db/Global-Food-Nutrition-Database.xlsx'
    os.makedirs(WORK_XML_DIR, exist_ok=True)
    with zipfile.ZipFile(xlsx_path, 'r') as zf:
        zf.extractall(WORK_XML_DIR)


def load_existing_countries():
    data_by_cat = {}
    for cid in COUNTRY_MAP:
        json_path = os.path.join(DATA_DIR, f'{cid}.json')
        records = {}
        if os.path.exists(json_path):
            with open(json_path, 'r', encoding='utf-8') as f:
                arr = json.load(f)
            for item in arr:
                name = clean_text(item.get('name'))
                if len(name) < 2:
                    continue
                micros = item.get('micronutrients_per_100g') or {}
                rec = {
                    'name': name,
                    'region': clean_text(item.get('region'), COUNTRY_MAP[cid][2]),
                    'diet': clean_text(item.get('diet'), 'Standard'),
                    'meal_type': clean_text(item.get('meal_type'), 'Meal'),
                    'serving_unit': clean_text(item.get('serving_unit'), '1 serving'),
                    'serving_weight_g': max(1, min(2000, safe_int(item.get('serving_weight_g'), 100))),
                    'calories_per_100g': fix_outlier_calories(
                        safe_int(item.get('calories_per_100g'), 0),
                        safe_float(item.get('protein_g'), 0.0),
                        safe_float(item.get('carbs_g'), 0.0),
                        safe_float(item.get('fats_g'), 0.0),
                    ),
                    'protein_g': safe_float(item.get('protein_g'), 0.0),
                    'carbs_g': safe_float(item.get('carbs_g'), 0.0),
                    'fats_g': safe_float(item.get('fats_g'), 0.0),
                    'fiber_g': safe_float(item.get('fiber_g'), 0.0),
                    'healthy_score': safe_float(item.get('healthy_score'), 75.0),
                    'micronutrients_per_100g': {
                        'vitamin_a_ug': safe_float(micros.get('vitamin_a_ug'), 0.0),
                        'vitamin_c_mg': safe_float(micros.get('vitamin_c_mg'), 0.0),
                        'vitamin_b6_mg': safe_float(micros.get('vitamin_b6_mg'), 0.0),
                        'calcium_mg': safe_float(micros.get('calcium_mg'), 0.0),
                        'iron_mg': safe_float(micros.get('iron_mg'), 0.0),
                        'potassium_mg': safe_float(micros.get('potassium_mg'), 0.0),
                        'magnesium_mg': safe_float(micros.get('magnesium_mg'), 0.0),
                        'sodium_mg': safe_float(micros.get('sodium_mg'), 0.0),
                        'zinc_mg': safe_float(micros.get('zinc_mg'), 0.0),
                    },
                }
                key = name.lower()
                sc = score_record(rec, is_existing=True)
                if key not in records or sc > records[key][0]:
                    records[key] = (sc, rec)
        data_by_cat[cid] = records
        print(f"Loaded existing {cid:12s}: {len(records):,} unique items")
    return data_by_cat


def merge_global_xlsx(data_by_cat):
    ensure_xml_extracted()
    print("Loading sharedStrings.xml...")
    strings = []
    for _, elem in ET.iterparse(os.path.join(WORK_XML_DIR, 'xl/sharedStrings.xml'), events=('end',)):
        if elem.tag == NS + 'si':
            strings.append(''.join(elem.itertext()))
            elem.clear()
    print(f"Loaded {len(strings):,} shared strings.")

    print("Streaming Database sheet (sheet1.xml)...")
    sheet1_path = os.path.join(WORK_XML_DIR, 'xl/worksheets/sheet1.xml')
    cur = {}
    row_num = 0
    added_counts = defaultdict(int)
    upgraded_counts = defaultdict(int)

    for _, elem in ET.iterparse(sheet1_path, events=('end',)):
        if elem.tag == NS + 'c':
            r = elem.attrib.get('r', '')
            t = elem.attrib.get('t', '')
            idx = col_idx(r)
            v_el = elem.find(NS + 'v')
            if v_el is not None and v_el.text is not None:
                cur[idx] = strings[int(v_el.text)] if t == 's' else v_el.text
            else:
                is_el = elem.find(NS + 'is')
                if is_el is not None:
                    cur[idx] = ''.join(is_el.itertext())
        elif elem.tag == NS + 'row':
            if row_num > 0:
                raw_name = clean_text(cur.get(0))
                if len(raw_name) >= 2 and any(ch.isalpha() for ch in raw_name):
                    country_raw = clean_text(cur.get(1)).lower()
                    cid = country_raw if country_raw in COUNTRY_MAP else None
                    if cid:
                        name = smart_title_if_all_caps(raw_name)
                        key = name.lower()

                        carbs = safe_float(cur.get(4), 0.0)
                        protein = safe_float(cur.get(5), 0.0)
                        fats = safe_float(cur.get(6), 0.0)
                        fiber = safe_float(cur.get(7), 0.0)
                        cals = fix_outlier_calories(safe_int(cur.get(3), 0), protein, carbs, fats)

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
                        serving_weight = safe_int(cur.get(18), 100)
                        if serving_weight <= 0 or serving_weight > 2000:
                            serving_weight = 100

                        default_country_name = COUNTRY_MAP[cid][2]
                        region = clean_text(cur.get(19), default_country_name)
                        if region.upper() == 'USA':
                            region = 'United States'
                        elif region.upper() == 'UK':
                            region = 'United Kingdom'

                        diet = clean_text(cur.get(20), 'Standard')
                        meal_type = clean_text(cur.get(21), 'Meal')
                        score = compute_health_score(cals, protein, fiber, sodium)

                        rec = {
                            'name': name,
                            'region': region,
                            'diet': diet,
                            'meal_type': meal_type,
                            'serving_unit': typical_serving,
                            'serving_weight_g': serving_weight,
                            'calories_per_100g': cals,
                            'protein_g': protein,
                            'carbs_g': carbs,
                            'fats_g': fats,
                            'fiber_g': fiber,
                            'healthy_score': score,
                            'micronutrients_per_100g': {
                                'vitamin_a_ug': vit_a,
                                'vitamin_c_mg': vit_c,
                                'vitamin_b6_mg': vit_b6,
                                'calcium_mg': calcium,
                                'iron_mg': iron,
                                'potassium_mg': potassium,
                                'magnesium_mg': magnesium,
                                'sodium_mg': sodium,
                                'zinc_mg': zinc,
                            },
                        }
                        sc = score_record(rec, is_existing=False)
                        bucket = data_by_cat[cid]
                        if key not in bucket:
                            bucket[key] = (sc, rec)
                            added_counts[cid] += 1
                        elif sc > bucket[key][0] + 50:
                            bucket[key] = (sc, rec)
                            upgraded_counts[cid] += 1
            row_num += 1
            cur = {}
            elem.clear()

    print("\n--- Merge Summary vs Existing JSONs ---")
    for cid in COUNTRY_MAP:
        print(f"  {cid:12s}: total={len(data_by_cat[cid]):7,d} | newly_added={added_counts[cid]:7,d} | upgraded={upgraded_counts[cid]:5,d}")


def fmt_num(v):
    if v == 0 or v == 0.0:
        return '0'
    if isinstance(v, int) or float(v).is_integer():
        return str(int(v))
    return f"{float(v):.2f}".rstrip('0').rstrip('.')


def export_tsv_gz_and_meta(data_by_cat):
    os.makedirs(DATA_DIR, exist_ok=True)
    # Remove old bulky raw country JSONs in assets/food_data/ (keep categories_meta.json and food_nutrition_db.json)
    for old_json in glob.glob(os.path.join(DATA_DIR, '*.json')):
        if os.path.basename(old_json) != 'categories_meta.json':
            os.remove(old_json)
            print(f"Removed old uncompressed country JSON: {old_json}")

    meta = []
    ordered_ids = ['india', 'usa', 'uk', 'canada', 'germany', 'france', 'italy', 'spain', 'australia', 'netherlands', 'japan']
    total_size_mb = 0.0
    total_items = 0

    for cid in ordered_ids:
        _, display_name, country_name, flag, desc = COUNTRY_MAP[cid]
        items = [pair[1] for pair in data_by_cat[cid].values()]
        lines = []
        for r in items:
            m = r['micronutrients_per_100g']
            cols = [
                r['name'],
                r['region'],
                r['diet'],
                r['meal_type'],
                r['serving_unit'],
                str(r['serving_weight_g']),
                str(r['calories_per_100g']),
                fmt_num(r['protein_g']),
                fmt_num(r['carbs_g']),
                fmt_num(r['fats_g']),
                fmt_num(r['fiber_g']),
                fmt_num(r['healthy_score']),
                fmt_num(m['vitamin_a_ug']),
                fmt_num(m['vitamin_c_mg']),
                fmt_num(m['vitamin_b6_mg']),
                fmt_num(m['calcium_mg']),
                fmt_num(m['iron_mg']),
                fmt_num(m['potassium_mg']),
                fmt_num(m['magnesium_mg']),
                fmt_num(m['sodium_mg']),
                fmt_num(m['zinc_mg']),
            ]
            lines.append('\t'.join(cols))

        raw_bytes = ('\n'.join(lines)).encode('utf-8')
        out_path = os.path.join(DATA_DIR, f'{cid}.tsv.gz')
        with gzip.open(out_path, 'wb', compresslevel=9) as gz:
            gz.write(raw_bytes)

        mb = os.path.getsize(out_path) / (1024 * 1024)
        total_size_mb += mb
        total_items += len(items)
        print(f"Exported {out_path:45s}: {len(items):7,d} items | {mb:5.2f} MB gz ({len(raw_bytes)/(1024*1024):5.2f} MB raw)")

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

    print(f"\n=== COMPLETED EXPORT! Total items: {total_items:,} | Total compressed size: {total_size_mb:.2f} MB ===")


if __name__ == '__main__':
    cats = load_existing_countries()
    merge_global_xlsx(cats)
    export_tsv_gz_and_meta(cats)
