#!/usr/bin/env python3
"""
Adds comprehensive suite of Dry Fruits & Nuts to:
- assets/food_nutrition_db.json
- assets/food_data/india.json
- assets/food_data/usa.json
Standardized on ICMR-NIN & USDA nutritional reference values.
"""

import json
import os

DRY_FRUITS_AND_NUTS = [
    {
        "name": "Almonds (Badam)",
        "region": "Pan-India / Global",
        "diet": "Veg",
        "meal_type": "Snack / Breakfast",
        "archetype": "snack",
        "serving_unit": "1 handful (25-30 almonds)",
        "serving_weight_g": 30,
        "calories_per_100g": 579,
        "protein_g": 21.2,
        "carbs_g": 21.6,
        "fats_g": 49.9,
        "fiber_g": 12.5,
        "healthy_score": 98.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 1.0, "vitamin_c_mg": 0.0, "vitamin_b6_mg": 0.14,
            "calcium_mg": 269.0, "iron_mg": 3.71, "potassium_mg": 733.0,
            "magnesium_mg": 270.0, "sodium_mg": 1.0, "zinc_mg": 3.12
        }
    },
    {
        "name": "Walnuts (Akhrot)",
        "region": "Kashmir / Global",
        "diet": "Veg",
        "meal_type": "Snack / Breakfast",
        "archetype": "snack",
        "serving_unit": "4 halves (12g) / 1 handful (30g)",
        "serving_weight_g": 30,
        "calories_per_100g": 654,
        "protein_g": 15.2,
        "carbs_g": 13.7,
        "fats_g": 65.2,
        "fiber_g": 6.7,
        "healthy_score": 99.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 2.0, "vitamin_c_mg": 1.3, "vitamin_b6_mg": 0.54,
            "calcium_mg": 98.0, "iron_mg": 2.91, "potassium_mg": 441.0,
            "magnesium_mg": 158.0, "sodium_mg": 2.0, "zinc_mg": 3.09
        }
    },
    {
        "name": "Cashews (Kaju)",
        "region": "Goa / Kerala / Global",
        "diet": "Veg",
        "meal_type": "Snack",
        "archetype": "snack",
        "serving_unit": "1 handful (15-20 cashews)",
        "serving_weight_g": 30,
        "calories_per_100g": 553,
        "protein_g": 18.2,
        "carbs_g": 30.2,
        "fats_g": 43.8,
        "fiber_g": 3.3,
        "healthy_score": 95.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 0.0, "vitamin_c_mg": 0.5, "vitamin_b6_mg": 0.42,
            "calcium_mg": 37.0, "iron_mg": 6.68, "potassium_mg": 660.0,
            "magnesium_mg": 292.0, "sodium_mg": 12.0, "zinc_mg": 5.78
        }
    },
    {
        "name": "Pistachios (Pista)",
        "region": "Pan-India / Global",
        "diet": "Veg",
        "meal_type": "Snack",
        "archetype": "snack",
        "serving_unit": "1 handful in-shell / 30 kernels",
        "serving_weight_g": 30,
        "calories_per_100g": 562,
        "protein_g": 20.2,
        "carbs_g": 27.2,
        "fats_g": 45.3,
        "fiber_g": 10.6,
        "healthy_score": 96.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 21.0, "vitamin_c_mg": 5.6, "vitamin_b6_mg": 1.7,
            "calcium_mg": 105.0, "iron_mg": 3.92, "potassium_mg": 1025.0,
            "magnesium_mg": 121.0, "sodium_mg": 1.0, "zinc_mg": 2.2
        }
    },
    {
        "name": "Raisins (Kishmish)",
        "region": "Maharashtra / Global",
        "diet": "Veg",
        "meal_type": "Snack / Breakfast",
        "archetype": "snack",
        "serving_unit": "1 tbsp (15g) / 1 handful (30g)",
        "serving_weight_g": 30,
        "calories_per_100g": 299,
        "protein_g": 3.1,
        "carbs_g": 79.2,
        "fats_g": 0.5,
        "fiber_g": 3.7,
        "healthy_score": 90.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 0.0, "vitamin_c_mg": 2.3, "vitamin_b6_mg": 0.17,
            "calcium_mg": 50.0, "iron_mg": 1.88, "potassium_mg": 749.0,
            "magnesium_mg": 32.0, "sodium_mg": 11.0, "zinc_mg": 0.22
        }
    },
    {
        "name": "Black Raisins (Munakka / Kali Kishmish)",
        "region": "Pan-India",
        "diet": "Veg",
        "meal_type": "Snack / Breakfast",
        "archetype": "snack",
        "serving_unit": "8-10 soaked munakka (20g)",
        "serving_weight_g": 30,
        "calories_per_100g": 285,
        "protein_g": 2.8,
        "carbs_g": 74.0,
        "fats_g": 0.4,
        "fiber_g": 4.2,
        "healthy_score": 94.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 0.0, "vitamin_c_mg": 3.0, "vitamin_b6_mg": 0.19,
            "calcium_mg": 62.0, "iron_mg": 3.2, "potassium_mg": 780.0,
            "magnesium_mg": 35.0, "sodium_mg": 14.0, "zinc_mg": 0.35
        }
    },
    {
        "name": "Dried Figs (Sukha Anjeer)",
        "region": "Maharashtra / Pan-India",
        "diet": "Veg",
        "meal_type": "Snack / Breakfast",
        "archetype": "snack",
        "serving_unit": "2 dried figs (25g)",
        "serving_weight_g": 25,
        "calories_per_100g": 249,
        "protein_g": 3.3,
        "carbs_g": 63.9,
        "fats_g": 0.9,
        "fiber_g": 9.8,
        "healthy_score": 96.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 0.0, "vitamin_c_mg": 1.2, "vitamin_b6_mg": 0.11,
            "calcium_mg": 162.0, "iron_mg": 2.03, "potassium_mg": 680.0,
            "magnesium_mg": 68.0, "sodium_mg": 10.0, "zinc_mg": 0.55
        }
    },
    {
        "name": "Dates (Khajoor)",
        "region": "Middle East / Pan-India",
        "diet": "Veg",
        "meal_type": "Snack / Breakfast",
        "archetype": "snack",
        "serving_unit": "2 dates (30g)",
        "serving_weight_g": 30,
        "calories_per_100g": 277,
        "protein_g": 1.8,
        "carbs_g": 75.0,
        "fats_g": 0.2,
        "fiber_g": 6.7,
        "healthy_score": 94.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 7.0, "vitamin_c_mg": 0.0, "vitamin_b6_mg": 0.25,
            "calcium_mg": 64.0, "iron_mg": 1.02, "potassium_mg": 696.0,
            "magnesium_mg": 54.0, "sodium_mg": 1.0, "zinc_mg": 0.44
        }
    },
    {
        "name": "Dry Dates (Chuhara)",
        "region": "Pan-India",
        "diet": "Veg",
        "meal_type": "Snack",
        "archetype": "snack",
        "serving_unit": "2 dry dates (25g)",
        "serving_weight_g": 25,
        "calories_per_100g": 315,
        "protein_g": 2.5,
        "carbs_g": 80.0,
        "fats_g": 0.4,
        "fiber_g": 8.0,
        "healthy_score": 92.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 5.0, "vitamin_c_mg": 0.0, "vitamin_b6_mg": 0.22,
            "calcium_mg": 80.0, "iron_mg": 2.2, "potassium_mg": 750.0,
            "magnesium_mg": 58.0, "sodium_mg": 2.0, "zinc_mg": 0.5
        }
    },
    {
        "name": "Dried Apricots (Khubani / Jardalu)",
        "region": "Ladakh / Kashmir / Global",
        "diet": "Veg",
        "meal_type": "Snack",
        "archetype": "snack",
        "serving_unit": "4 dried apricots (28g)",
        "serving_weight_g": 28,
        "calories_per_100g": 241,
        "protein_g": 3.4,
        "carbs_g": 62.6,
        "fats_g": 0.5,
        "fiber_g": 7.3,
        "healthy_score": 96.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 180.0, "vitamin_c_mg": 1.0, "vitamin_b6_mg": 0.14,
            "calcium_mg": 55.0, "iron_mg": 2.66, "potassium_mg": 1162.0,
            "magnesium_mg": 32.0, "sodium_mg": 10.0, "zinc_mg": 0.39
        }
    },
    {
        "name": "Prunes (Dried Plums)",
        "region": "Global",
        "diet": "Veg",
        "meal_type": "Snack / Breakfast",
        "archetype": "snack",
        "serving_unit": "3 prunes (28g)",
        "serving_weight_g": 28,
        "calories_per_100g": 240,
        "protein_g": 2.2,
        "carbs_g": 63.9,
        "fats_g": 0.4,
        "fiber_g": 7.1,
        "healthy_score": 95.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 39.0, "vitamin_c_mg": 0.6, "vitamin_b6_mg": 0.21,
            "calcium_mg": 43.0, "iron_mg": 0.93, "potassium_mg": 732.0,
            "magnesium_mg": 41.0, "sodium_mg": 2.0, "zinc_mg": 0.44
        }
    },
    {
        "name": "Dried Cranberries",
        "region": "Global",
        "diet": "Veg",
        "meal_type": "Snack / Breakfast",
        "archetype": "snack",
        "serving_unit": "1 tbsp (15g) / 1 handful (30g)",
        "serving_weight_g": 30,
        "calories_per_100g": 308,
        "protein_g": 0.2,
        "carbs_g": 82.4,
        "fats_g": 1.4,
        "fiber_g": 5.7,
        "healthy_score": 90.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 2.0, "vitamin_c_mg": 0.2, "vitamin_b6_mg": 0.04,
            "calcium_mg": 10.0, "iron_mg": 0.53, "potassium_mg": 49.0,
            "magnesium_mg": 5.0, "sodium_mg": 3.0, "zinc_mg": 0.11
        }
    },
    {
        "name": "Pine Nuts (Chilgoza)",
        "region": "Himachal / Kashmir",
        "diet": "Veg",
        "meal_type": "Snack",
        "archetype": "snack",
        "serving_unit": "1 tbsp (15g) / 1 handful (30g)",
        "serving_weight_g": 30,
        "calories_per_100g": 673,
        "protein_g": 13.7,
        "carbs_g": 13.1,
        "fats_g": 68.4,
        "fiber_g": 3.7,
        "healthy_score": 95.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 1.0, "vitamin_c_mg": 0.8, "vitamin_b6_mg": 0.09,
            "calcium_mg": 16.0, "iron_mg": 5.53, "potassium_mg": 597.0,
            "magnesium_mg": 251.0, "sodium_mg": 2.0, "zinc_mg": 6.45
        }
    },
    {
        "name": "Hazelnuts",
        "region": "Global",
        "diet": "Veg",
        "meal_type": "Snack",
        "archetype": "snack",
        "serving_unit": "1 handful (15-20 nuts)",
        "serving_weight_g": 30,
        "calories_per_100g": 628,
        "protein_g": 15.0,
        "carbs_g": 16.7,
        "fats_g": 60.8,
        "fiber_g": 9.7,
        "healthy_score": 96.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 1.0, "vitamin_c_mg": 6.3, "vitamin_b6_mg": 0.56,
            "calcium_mg": 114.0, "iron_mg": 4.7, "potassium_mg": 680.0,
            "magnesium_mg": 163.0, "sodium_mg": 0.0, "zinc_mg": 2.45
        }
    },
    {
        "name": "Brazil Nuts",
        "region": "Global",
        "diet": "Veg",
        "meal_type": "Snack",
        "archetype": "snack",
        "serving_unit": "2 nuts (10g)",
        "serving_weight_g": 20,
        "calories_per_100g": 659,
        "protein_g": 14.3,
        "carbs_g": 12.3,
        "fats_g": 67.1,
        "fiber_g": 7.5,
        "healthy_score": 97.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 0.0, "vitamin_c_mg": 0.7, "vitamin_b6_mg": 0.1,
            "calcium_mg": 160.0, "iron_mg": 2.43, "potassium_mg": 659.0,
            "magnesium_mg": 376.0, "sodium_mg": 3.0, "zinc_mg": 4.06
        }
    },
    {
        "name": "Pecan Nuts",
        "region": "Global",
        "diet": "Veg",
        "meal_type": "Snack",
        "archetype": "snack",
        "serving_unit": "5 pecan halves (15g)",
        "serving_weight_g": 30,
        "calories_per_100g": 691,
        "protein_g": 9.2,
        "carbs_g": 13.9,
        "fats_g": 72.0,
        "fiber_g": 9.6,
        "healthy_score": 95.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 3.0, "vitamin_c_mg": 1.1, "vitamin_b6_mg": 0.21,
            "calcium_mg": 70.0, "iron_mg": 2.53, "potassium_mg": 410.0,
            "magnesium_mg": 121.0, "sodium_mg": 0.0, "zinc_mg": 4.53
        }
    },
    {
        "name": "Roasted Makhana (Foxnuts / Phool Makhana)",
        "region": "Bihar / Pan-India",
        "diet": "Veg",
        "meal_type": "Snack",
        "archetype": "snack",
        "serving_unit": "1 bowl / cup (25g)",
        "serving_weight_g": 25,
        "calories_per_100g": 347,
        "protein_g": 9.7,
        "carbs_g": 76.9,
        "fats_g": 1.5,
        "fiber_g": 7.6,
        "healthy_score": 98.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 0.0, "vitamin_c_mg": 0.0, "vitamin_b6_mg": 0.18,
            "calcium_mg": 60.0, "iron_mg": 1.4, "potassium_mg": 500.0,
            "magnesium_mg": 65.0, "sodium_mg": 15.0, "zinc_mg": 1.1
        }
    },
    {
        "name": "Mixed Dry Fruits (Trail Mix / Panch Meva)",
        "region": "Pan-India / Global",
        "diet": "Veg",
        "meal_type": "Snack / Breakfast",
        "archetype": "snack",
        "serving_unit": "1 handful (30g)",
        "serving_weight_g": 30,
        "calories_per_100g": 540,
        "protein_g": 16.5,
        "carbs_g": 35.0,
        "fats_g": 42.0,
        "fiber_g": 8.5,
        "healthy_score": 98.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 10.0, "vitamin_c_mg": 2.0, "vitamin_b6_mg": 0.35,
            "calcium_mg": 140.0, "iron_mg": 3.4, "potassium_mg": 720.0,
            "magnesium_mg": 210.0, "sodium_mg": 10.0, "zinc_mg": 3.0
        }
    }
]

def update_db(db_path, items):
    if not os.path.exists(db_path):
        print(f"File not found: {db_path}")
        return
    with open(db_path, 'r', encoding='utf-8') as f:
        existing = json.load(f)

    existing_names = {x['name'].lower().strip(): i for i, x in enumerate(existing)}
    added = 0
    updated = 0
    for item in items:
        key = item['name'].lower().strip()
        if key in existing_names:
            existing[existing_names[key]] = item
            updated += 1
        else:
            existing.append(item)
            existing_names[key] = len(existing) - 1
            added += 1

    with open(db_path, 'w', encoding='utf-8') as f:
        json.dump(existing, f, indent=2, ensure_ascii=False)
    print(f"Updated {db_path}: {len(existing)} total items (+{added} added, {updated} updated)")

def main():
    print("Adding dry fruits and nuts suite to databases...")
    update_db('assets/food_nutrition_db.json', DRY_FRUITS_AND_NUTS)
    update_db('assets/food_data/india.json', DRY_FRUITS_AND_NUTS)
    update_db('assets/food_data/usa.json', DRY_FRUITS_AND_NUTS)

    meta_path = 'assets/food_data/categories_meta.json'
    if os.path.exists(meta_path):
        with open(meta_path, 'r', encoding='utf-8') as f:
            meta = json.load(f)
        for cat in meta:
            asset = cat.get('asset')
            if asset and os.path.exists(asset):
                with open(asset, 'r', encoding='utf-8') as af:
                    cat['count'] = len(json.load(af))
        with open(meta_path, 'w', encoding='utf-8') as f:
            json.dump(meta, f, indent=2, ensure_ascii=False)
        print("Updated categories_meta.json counts successfully.")

if __name__ == '__main__':
    main()
