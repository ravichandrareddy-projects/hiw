import json
import glob
import os
from collections import defaultdict

def deduplicate_primary_db():
    db_path = 'assets/food_nutrition_db.json'
    with open(db_path, 'r', encoding='utf-8') as f:
        db = json.load(f)
    
    initial_count = len(db)
    print(f"[food_nutrition_db] Initial count: {initial_count}")
    
    # Intra-state duplicate indices
    # [0] "Vegetable Samosas" (Andaman) duplicate of [3] "Vegetable Samosa" (Andaman)
    # [951] "Kashmiri Veg Pakoras" (J&K) duplicate of [931] "Kashmiri Veg Pakora" (J&K)
    # [1925] "Pithas" (Odisha) duplicate of [1947] "Pitha" (Odisha)
    # [2414] "Bamboo Shoot Stir-Fry" (Tripura) duplicate of [2406] "Bamboo Shoot Stir Fry" (Tripura)
    remove_indices = {0, 951, 1925, 2414}
    
    cleaned_db = [item for i, item in enumerate(db) if i not in remove_indices]
    
    # Verify exact lowercase names are 100% unique
    names = set()
    final_db = []
    removed_items = []
    for item in cleaned_db:
        name_key = item['name'].strip().lower()
        if name_key in names:
            removed_items.append(item['name'])
        else:
            names.add(name_key)
            final_db.append(item)
            
    with open(db_path, 'w', encoding='utf-8') as f:
        json.dump(final_db, f, indent=2, ensure_ascii=False)
        
    print(f"[food_nutrition_db] Deduplicated: {initial_count} -> {len(final_db)} (removed {initial_count - len(final_db)} duplicates)")
    return initial_count, len(final_db), initial_count - len(final_db)

def score_record(x):
    s = 0
    # Prefer non-zero calories
    cal = x.get('calories_per_100g', 0) or 0
    if cal > 0:
        s += 1000
    # Prefer valid archetype
    arch = x.get('archetype')
    if arch and arch != 'None' and arch != 'none':
        s += 500
    # Prefer non-zero macros
    p = x.get('protein_g', 0) or 0
    c = x.get('carbs_g', 0) or 0
    f = x.get('fats_g', 0) or 0
    if p > 0 or c > 0 or f > 0:
        s += 200
    # Prefer rich micronutrients
    micros = x.get('micronutrients_per_100g') or {}
    if len(micros) > 0:
        s += 100
    # Prefer specific serving unit
    su = (x.get('serving_unit') or '').lower()
    if su and su not in ['1 serving', '100g', '1 portion', '100 g']:
        s += 50
    # Prefer Title Case over ALL CAPS
    name = x.get('name', '')
    if not name.isupper():
        s += 25
    return s

def deduplicate_country_files():
    country_files = sorted(glob.glob('assets/food_data/*.json'))
    meta_path = 'assets/food_data/categories_meta.json'
    
    with open(meta_path, 'r', encoding='utf-8') as f:
        categories_meta = json.load(f)
        
    stats = []
    
    for cf in country_files:
        if 'meta' in cf:
            continue
        cid = os.path.splitext(os.path.basename(cf))[0]
        with open(cf, 'r', encoding='utf-8') as f:
            data = json.load(f)
            
        before = len(data)
        
        name_map = defaultdict(list)
        for idx, item in enumerate(data):
            key = item.get('name', '').strip().lower()
            name_map[key].append((idx, item))
            
        clean_data = []
        for key, candidates in name_map.items():
            if len(candidates) == 1:
                clean_data.append(candidates[0][1])
            else:
                sorted_cand = sorted(candidates, key=lambda c: score_record(c[1]), reverse=True)
                clean_data.append(sorted_cand[0][1])
                
        after = len(clean_data)
        dups = before - after
        stats.append({
            'id': cid,
            'name': cid.capitalize(),
            'before': before,
            'removed': dups,
            'after': after
        })
        
        with open(cf, 'w', encoding='utf-8') as f:
            json.dump(clean_data, f, indent=2, ensure_ascii=False)
            
        # Update categories_meta
        for cat in categories_meta:
            if cat['id'] == cid:
                cat['count'] = after
                
    with open(meta_path, 'w', encoding='utf-8') as f:
        json.dump(categories_meta, f, indent=2, ensure_ascii=False)
        
    print("\n--- Country Deduplication Summary ---")
    for s in stats:
        print(f"{s['name']}: {s['before']:,} -> {s['after']:,} (removed {s['removed']:,})")
        
    return stats

if __name__ == '__main__':
    deduplicate_primary_db()
    deduplicate_country_files()
