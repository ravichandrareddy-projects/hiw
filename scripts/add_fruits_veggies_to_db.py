#!/usr/bin/env python3
"""
Adds comprehensive suite of raw, sliced, and whole Fruits & Vegetables
into assets/food_nutrition_db.json, assets/food_data/india.json, and assets/food_data/usa.json.
Standardized on ICMR-NIN & USDA nutritional references.
"""

import json
import os

FRUITS_AND_VEGGIES = [
    # ==================== FRUITS ====================
    # --- Apple ---
    {
        "name": "Apple",
        "region": "Global / Kashmir / Himachal",
        "diet": "Veg",
        "meal_type": "Snack",
        "archetype": "fruit_whole",
        "serving_unit": "1 medium fruit",
        "serving_weight_g": 182,
        "calories_per_100g": 52,
        "protein_g": 0.3,
        "carbs_g": 13.8,
        "fats_g": 0.2,
        "fiber_g": 2.4,
        "healthy_score": 96.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 3.0, "vitamin_c_mg": 4.6, "vitamin_b6_mg": 0.04,
            "calcium_mg": 6.0, "iron_mg": 0.12, "potassium_mg": 107.0,
            "magnesium_mg": 5.0, "sodium_mg": 1.0, "zinc_mg": 0.04
        }
    },
    {
        "name": "Apple Slices",
        "region": "Global",
        "diet": "Veg",
        "meal_type": "Snack",
        "archetype": "fruit_slices",
        "serving_unit": "10 slices",
        "serving_weight_g": 100,
        "calories_per_100g": 52,
        "protein_g": 0.3,
        "carbs_g": 13.8,
        "fats_g": 0.2,
        "fiber_g": 2.4,
        "healthy_score": 96.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 3.0, "vitamin_c_mg": 4.6, "vitamin_b6_mg": 0.04,
            "calcium_mg": 6.0, "iron_mg": 0.12, "potassium_mg": 107.0,
            "magnesium_mg": 5.0, "sodium_mg": 1.0, "zinc_mg": 0.04
        }
    },
    {
        "name": "Green Apple",
        "region": "Global",
        "diet": "Veg",
        "meal_type": "Snack",
        "archetype": "fruit_whole",
        "serving_unit": "1 medium fruit",
        "serving_weight_g": 180,
        "calories_per_100g": 52,
        "protein_g": 0.4,
        "carbs_g": 13.6,
        "fats_g": 0.2,
        "fiber_g": 2.8,
        "healthy_score": 96.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 5.0, "vitamin_c_mg": 5.0, "vitamin_b6_mg": 0.04,
            "calcium_mg": 6.0, "iron_mg": 0.15, "potassium_mg": 120.0,
            "magnesium_mg": 6.0, "sodium_mg": 1.0, "zinc_mg": 0.05
        }
    },

    # --- Banana ---
    {
        "name": "Banana",
        "region": "India / Tropical",
        "diet": "Veg",
        "meal_type": "Breakfast / Snack",
        "archetype": "fruit_whole",
        "serving_unit": "1 medium banana",
        "serving_weight_g": 118,
        "calories_per_100g": 89,
        "protein_g": 1.1,
        "carbs_g": 22.8,
        "fats_g": 0.3,
        "fiber_g": 2.6,
        "healthy_score": 94.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 4.0, "vitamin_c_mg": 8.7, "vitamin_b6_mg": 0.37,
            "calcium_mg": 5.0, "iron_mg": 0.26, "potassium_mg": 358.0,
            "magnesium_mg": 27.0, "sodium_mg": 1.0, "zinc_mg": 0.15
        }
    },
    {
        "name": "Banana Slices",
        "region": "Global",
        "diet": "Veg",
        "meal_type": "Breakfast / Snack",
        "archetype": "fruit_slices",
        "serving_unit": "1 cup sliced",
        "serving_weight_g": 150,
        "calories_per_100g": 89,
        "protein_g": 1.1,
        "carbs_g": 22.8,
        "fats_g": 0.3,
        "fiber_g": 2.6,
        "healthy_score": 94.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 4.0, "vitamin_c_mg": 8.7, "vitamin_b6_mg": 0.37,
            "calcium_mg": 5.0, "iron_mg": 0.26, "potassium_mg": 358.0,
            "magnesium_mg": 27.0, "sodium_mg": 1.0, "zinc_mg": 0.15
        }
    },
    {
        "name": "Elaichi Banana (Yellaki)",
        "region": "South India",
        "diet": "Veg",
        "meal_type": "Snack",
        "archetype": "fruit_whole",
        "serving_unit": "1 small banana",
        "serving_weight_g": 65,
        "calories_per_100g": 90,
        "protein_g": 1.2,
        "carbs_g": 23.0,
        "fats_g": 0.3,
        "fiber_g": 2.5,
        "healthy_score": 94.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 5.0, "vitamin_c_mg": 9.0, "vitamin_b6_mg": 0.38,
            "calcium_mg": 6.0, "iron_mg": 0.3, "potassium_mg": 365.0,
            "magnesium_mg": 28.0, "sodium_mg": 1.0, "zinc_mg": 0.16
        }
    },

    # --- Watermelon ---
    {
        "name": "Watermelon",
        "region": "Global / India",
        "diet": "Veg",
        "meal_type": "Snack",
        "archetype": "fruit_slices",
        "serving_unit": "1 cup diced",
        "serving_weight_g": 152,
        "calories_per_100g": 30,
        "protein_g": 0.6,
        "carbs_g": 7.6,
        "fats_g": 0.2,
        "fiber_g": 0.4,
        "healthy_score": 95.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 28.0, "vitamin_c_mg": 8.1, "vitamin_b6_mg": 0.05,
            "calcium_mg": 7.0, "iron_mg": 0.24, "potassium_mg": 112.0,
            "magnesium_mg": 10.0, "sodium_mg": 1.0, "zinc_mg": 0.1
        }
    },
    {
        "name": "Watermelon Slices",
        "region": "Global / India",
        "diet": "Veg",
        "meal_type": "Snack",
        "archetype": "fruit_slices",
        "serving_unit": "1 wedge / slice",
        "serving_weight_g": 280,
        "calories_per_100g": 30,
        "protein_g": 0.6,
        "carbs_g": 7.6,
        "fats_g": 0.2,
        "fiber_g": 0.4,
        "healthy_score": 95.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 28.0, "vitamin_c_mg": 8.1, "vitamin_b6_mg": 0.05,
            "calcium_mg": 7.0, "iron_mg": 0.24, "potassium_mg": 112.0,
            "magnesium_mg": 10.0, "sodium_mg": 1.0, "zinc_mg": 0.1
        }
    },

    # --- Mango ---
    {
        "name": "Mango",
        "region": "India / Tropical",
        "diet": "Veg",
        "meal_type": "Snack / Dessert",
        "archetype": "fruit_whole",
        "serving_unit": "1 medium mango",
        "serving_weight_g": 200,
        "calories_per_100g": 60,
        "protein_g": 0.8,
        "carbs_g": 15.0,
        "fats_g": 0.4,
        "fiber_g": 1.6,
        "healthy_score": 93.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 54.0, "vitamin_c_mg": 36.4, "vitamin_b6_mg": 0.12,
            "calcium_mg": 11.0, "iron_mg": 0.16, "potassium_mg": 168.0,
            "magnesium_mg": 10.0, "sodium_mg": 1.0, "zinc_mg": 0.09
        }
    },
    {
        "name": "Mango Slices",
        "region": "India / Global",
        "diet": "Veg",
        "meal_type": "Snack",
        "archetype": "fruit_slices",
        "serving_unit": "1 cup sliced",
        "serving_weight_g": 165,
        "calories_per_100g": 60,
        "protein_g": 0.8,
        "carbs_g": 15.0,
        "fats_g": 0.4,
        "fiber_g": 1.6,
        "healthy_score": 93.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 54.0, "vitamin_c_mg": 36.4, "vitamin_b6_mg": 0.12,
            "calcium_mg": 11.0, "iron_mg": 0.16, "potassium_mg": 168.0,
            "magnesium_mg": 10.0, "sodium_mg": 1.0, "zinc_mg": 0.09
        }
    },
    {
        "name": "Raw Mango Slices (Kacha Aam)",
        "region": "India",
        "diet": "Veg",
        "meal_type": "Snack",
        "archetype": "fruit_slices",
        "serving_unit": "10 slices",
        "serving_weight_g": 80,
        "calories_per_100g": 44,
        "protein_g": 0.7,
        "carbs_g": 10.5,
        "fats_g": 0.3,
        "fiber_g": 2.0,
        "healthy_score": 94.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 30.0, "vitamin_c_mg": 45.0, "vitamin_b6_mg": 0.1,
            "calcium_mg": 14.0, "iron_mg": 0.3, "potassium_mg": 150.0,
            "magnesium_mg": 12.0, "sodium_mg": 2.0, "zinc_mg": 0.1
        }
    },

    # --- Orange & Citrus ---
    {
        "name": "Orange",
        "region": "Global / Nagpur",
        "diet": "Veg",
        "meal_type": "Snack",
        "archetype": "fruit_whole",
        "serving_unit": "1 medium orange",
        "serving_weight_g": 131,
        "calories_per_100g": 47,
        "protein_g": 0.9,
        "carbs_g": 11.8,
        "fats_g": 0.1,
        "fiber_g": 2.4,
        "healthy_score": 96.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 11.0, "vitamin_c_mg": 53.2, "vitamin_b6_mg": 0.06,
            "calcium_mg": 40.0, "iron_mg": 0.1, "potassium_mg": 181.0,
            "magnesium_mg": 10.0, "sodium_mg": 0.0, "zinc_mg": 0.07
        }
    },
    {
        "name": "Orange Slices / Segments",
        "region": "Global",
        "diet": "Veg",
        "meal_type": "Snack",
        "archetype": "fruit_slices",
        "serving_unit": "10 segments",
        "serving_weight_g": 120,
        "calories_per_100g": 47,
        "protein_g": 0.9,
        "carbs_g": 11.8,
        "fats_g": 0.1,
        "fiber_g": 2.4,
        "healthy_score": 96.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 11.0, "vitamin_c_mg": 53.2, "vitamin_b6_mg": 0.06,
            "calcium_mg": 40.0, "iron_mg": 0.1, "potassium_mg": 181.0,
            "magnesium_mg": 10.0, "sodium_mg": 0.0, "zinc_mg": 0.07
        }
    },
    {
        "name": "Sweet Lime (Mosambi)",
        "region": "India",
        "diet": "Veg",
        "meal_type": "Snack",
        "archetype": "fruit_whole",
        "serving_unit": "1 medium fruit",
        "serving_weight_g": 125,
        "calories_per_100g": 43,
        "protein_g": 0.8,
        "carbs_g": 10.5,
        "fats_g": 0.2,
        "fiber_g": 1.5,
        "healthy_score": 95.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 8.0, "vitamin_c_mg": 50.0, "vitamin_b6_mg": 0.05,
            "calcium_mg": 38.0, "iron_mg": 0.2, "potassium_mg": 160.0,
            "magnesium_mg": 9.0, "sodium_mg": 1.0, "zinc_mg": 0.08
        }
    },

    # --- Papaya ---
    {
        "name": "Papaya",
        "region": "Tropical / India",
        "diet": "Veg",
        "meal_type": "Breakfast / Snack",
        "archetype": "fruit_slices",
        "serving_unit": "1 cup diced",
        "serving_weight_g": 145,
        "calories_per_100g": 43,
        "protein_g": 0.5,
        "carbs_g": 10.8,
        "fats_g": 0.3,
        "fiber_g": 1.7,
        "healthy_score": 95.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 47.0, "vitamin_c_mg": 60.9, "vitamin_b6_mg": 0.04,
            "calcium_mg": 20.0, "iron_mg": 0.25, "potassium_mg": 182.0,
            "magnesium_mg": 21.0, "sodium_mg": 8.0, "zinc_mg": 0.08
        }
    },
    {
        "name": "Papaya Slices",
        "region": "Tropical / India",
        "diet": "Veg",
        "meal_type": "Breakfast / Snack",
        "archetype": "fruit_slices",
        "serving_unit": "1 slice",
        "serving_weight_g": 85,
        "calories_per_100g": 43,
        "protein_g": 0.5,
        "carbs_g": 10.8,
        "fats_g": 0.3,
        "fiber_g": 1.7,
        "healthy_score": 95.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 47.0, "vitamin_c_mg": 60.9, "vitamin_b6_mg": 0.04,
            "calcium_mg": 20.0, "iron_mg": 0.25, "potassium_mg": 182.0,
            "magnesium_mg": 21.0, "sodium_mg": 8.0, "zinc_mg": 0.08
        }
    },

    # --- Pineapple ---
    {
        "name": "Pineapple",
        "region": "Tropical / Global",
        "diet": "Veg",
        "meal_type": "Snack",
        "archetype": "fruit_slices",
        "serving_unit": "1 cup chunks",
        "serving_weight_g": 165,
        "calories_per_100g": 50,
        "protein_g": 0.5,
        "carbs_g": 13.1,
        "fats_g": 0.1,
        "fiber_g": 1.4,
        "healthy_score": 94.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 3.0, "vitamin_c_mg": 47.8, "vitamin_b6_mg": 0.11,
            "calcium_mg": 13.0, "iron_mg": 0.29, "potassium_mg": 109.0,
            "magnesium_mg": 12.0, "sodium_mg": 1.0, "zinc_mg": 0.12
        }
    },
    {
        "name": "Pineapple Slices",
        "region": "Tropical / Global",
        "diet": "Veg",
        "meal_type": "Snack",
        "archetype": "fruit_slices",
        "serving_unit": "1 round slice",
        "serving_weight_g": 84,
        "calories_per_100g": 50,
        "protein_g": 0.5,
        "carbs_g": 13.1,
        "fats_g": 0.1,
        "fiber_g": 1.4,
        "healthy_score": 94.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 3.0, "vitamin_c_mg": 47.8, "vitamin_b6_mg": 0.11,
            "calcium_mg": 13.0, "iron_mg": 0.29, "potassium_mg": 109.0,
            "magnesium_mg": 12.0, "sodium_mg": 1.0, "zinc_mg": 0.12
        }
    },

    # --- Guava ---
    {
        "name": "Guava (Amrud)",
        "region": "India / Tropical",
        "diet": "Veg",
        "meal_type": "Snack",
        "archetype": "fruit_whole",
        "serving_unit": "1 medium guava",
        "serving_weight_g": 100,
        "calories_per_100g": 68,
        "protein_g": 2.6,
        "carbs_g": 14.3,
        "fats_g": 1.0,
        "fiber_g": 5.4,
        "healthy_score": 98.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 31.0, "vitamin_c_mg": 228.3, "vitamin_b6_mg": 0.11,
            "calcium_mg": 18.0, "iron_mg": 0.26, "potassium_mg": 417.0,
            "magnesium_mg": 22.0, "sodium_mg": 2.0, "zinc_mg": 0.23
        }
    },
    {
        "name": "Guava Slices",
        "region": "India",
        "diet": "Veg",
        "meal_type": "Snack",
        "archetype": "fruit_slices",
        "serving_unit": "6 slices",
        "serving_weight_g": 80,
        "calories_per_100g": 68,
        "protein_g": 2.6,
        "carbs_g": 14.3,
        "fats_g": 1.0,
        "fiber_g": 5.4,
        "healthy_score": 98.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 31.0, "vitamin_c_mg": 228.3, "vitamin_b6_mg": 0.11,
            "calcium_mg": 18.0, "iron_mg": 0.26, "potassium_mg": 417.0,
            "magnesium_mg": 22.0, "sodium_mg": 2.0, "zinc_mg": 0.23
        }
    },

    # --- Pomegranate ---
    {
        "name": "Pomegranate (Anar Arils)",
        "region": "India / Middle East",
        "diet": "Veg",
        "meal_type": "Snack",
        "archetype": "fruit_berries",
        "serving_unit": "1/2 cup arils",
        "serving_weight_g": 87,
        "calories_per_100g": 83,
        "protein_g": 1.7,
        "carbs_g": 18.7,
        "fats_g": 1.2,
        "fiber_g": 4.0,
        "healthy_score": 97.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 0.0, "vitamin_c_mg": 10.2, "vitamin_b6_mg": 0.08,
            "calcium_mg": 10.0, "iron_mg": 0.3, "potassium_mg": 236.0,
            "magnesium_mg": 12.0, "sodium_mg": 3.0, "zinc_mg": 0.35
        }
    },
    {
        "name": "Whole Pomegranate",
        "region": "India / Global",
        "diet": "Veg",
        "meal_type": "Snack",
        "archetype": "fruit_whole",
        "serving_unit": "1 medium fruit",
        "serving_weight_g": 250,
        "calories_per_100g": 83,
        "protein_g": 1.7,
        "carbs_g": 18.7,
        "fats_g": 1.2,
        "fiber_g": 4.0,
        "healthy_score": 97.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 0.0, "vitamin_c_mg": 10.2, "vitamin_b6_mg": 0.08,
            "calcium_mg": 10.0, "iron_mg": 0.3, "potassium_mg": 236.0,
            "magnesium_mg": 12.0, "sodium_mg": 3.0, "zinc_mg": 0.35
        }
    },

    # --- Grapes & Berries ---
    {
        "name": "Grapes (Green / Black)",
        "region": "Global / Nashik",
        "diet": "Veg",
        "meal_type": "Snack",
        "archetype": "fruit_berries",
        "serving_unit": "1 cup (approx 20 grapes)",
        "serving_weight_g": 150,
        "calories_per_100g": 69,
        "protein_g": 0.7,
        "carbs_g": 18.1,
        "fats_g": 0.2,
        "fiber_g": 0.9,
        "healthy_score": 93.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 3.0, "vitamin_c_mg": 3.2, "vitamin_b6_mg": 0.09,
            "calcium_mg": 10.0, "iron_mg": 0.36, "potassium_mg": 191.0,
            "magnesium_mg": 7.0, "sodium_mg": 2.0, "zinc_mg": 0.07
        }
    },
    {
        "name": "Strawberries",
        "region": "Global / Mahabaleshwar",
        "diet": "Veg",
        "meal_type": "Snack",
        "archetype": "fruit_berries",
        "serving_unit": "1 cup whole berries",
        "serving_weight_g": 150,
        "calories_per_100g": 32,
        "protein_g": 0.7,
        "carbs_g": 7.7,
        "fats_g": 0.3,
        "fiber_g": 2.0,
        "healthy_score": 97.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 1.0, "vitamin_c_mg": 58.8, "vitamin_b6_mg": 0.05,
            "calcium_mg": 16.0, "iron_mg": 0.41, "potassium_mg": 153.0,
            "magnesium_mg": 13.0, "sodium_mg": 1.0, "zinc_mg": 0.14
        }
    },
    {
        "name": "Blueberries",
        "region": "Global",
        "diet": "Veg",
        "meal_type": "Snack",
        "archetype": "fruit_berries",
        "serving_unit": "1 cup berries",
        "serving_weight_g": 148,
        "calories_per_100g": 57,
        "protein_g": 0.7,
        "carbs_g": 14.5,
        "fats_g": 0.3,
        "fiber_g": 2.4,
        "healthy_score": 98.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 3.0, "vitamin_c_mg": 9.7, "vitamin_b6_mg": 0.05,
            "calcium_mg": 6.0, "iron_mg": 0.28, "potassium_mg": 77.0,
            "magnesium_mg": 6.0, "sodium_mg": 1.0, "zinc_mg": 0.16
        }
    },
    {
        "name": "Cherries",
        "region": "Global / Kashmir",
        "diet": "Veg",
        "meal_type": "Snack",
        "archetype": "fruit_berries",
        "serving_unit": "1 cup with pits",
        "serving_weight_g": 140,
        "calories_per_100g": 63,
        "protein_g": 1.1,
        "carbs_g": 16.0,
        "fats_g": 0.2,
        "fiber_g": 2.1,
        "healthy_score": 95.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 3.0, "vitamin_c_mg": 7.0, "vitamin_b6_mg": 0.05,
            "calcium_mg": 13.0, "iron_mg": 0.36, "potassium_mg": 222.0,
            "magnesium_mg": 11.0, "sodium_mg": 0.0, "zinc_mg": 0.07
        }
    },

    # --- Muskmelon / Cantaloupe ---
    {
        "name": "Muskmelon / Cantaloupe",
        "region": "India / Global",
        "diet": "Veg",
        "meal_type": "Snack",
        "archetype": "fruit_slices",
        "serving_unit": "1 cup diced",
        "serving_weight_g": 160,
        "calories_per_100g": 34,
        "protein_g": 0.8,
        "carbs_g": 8.2,
        "fats_g": 0.2,
        "fiber_g": 0.9,
        "healthy_score": 95.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 169.0, "vitamin_c_mg": 36.7, "vitamin_b6_mg": 0.07,
            "calcium_mg": 9.0, "iron_mg": 0.21, "potassium_mg": 267.0,
            "magnesium_mg": 12.0, "sodium_mg": 16.0, "zinc_mg": 0.18
        }
    },
    {
        "name": "Muskmelon Slices",
        "region": "India / Global",
        "diet": "Veg",
        "meal_type": "Snack",
        "archetype": "fruit_slices",
        "serving_unit": "1 wedge / slice",
        "serving_weight_g": 120,
        "calories_per_100g": 34,
        "protein_g": 0.8,
        "carbs_g": 8.2,
        "fats_g": 0.2,
        "fiber_g": 0.9,
        "healthy_score": 95.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 169.0, "vitamin_c_mg": 36.7, "vitamin_b6_mg": 0.07,
            "calcium_mg": 9.0, "iron_mg": 0.21, "potassium_mg": 267.0,
            "magnesium_mg": 12.0, "sodium_mg": 16.0, "zinc_mg": 0.18
        }
    },

    # --- Pear, Peach, Plum ---
    {
        "name": "Pear (Nashpati)",
        "region": "Global / India",
        "diet": "Veg",
        "meal_type": "Snack",
        "archetype": "fruit_whole",
        "serving_unit": "1 medium pear",
        "serving_weight_g": 178,
        "calories_per_100g": 57,
        "protein_g": 0.4,
        "carbs_g": 15.2,
        "fats_g": 0.1,
        "fiber_g": 3.1,
        "healthy_score": 95.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 1.0, "vitamin_c_mg": 4.3, "vitamin_b6_mg": 0.03,
            "calcium_mg": 9.0, "iron_mg": 0.18, "potassium_mg": 116.0,
            "magnesium_mg": 7.0, "sodium_mg": 1.0, "zinc_mg": 0.1
        }
    },
    {
        "name": "Pear Slices",
        "region": "Global / India",
        "diet": "Veg",
        "meal_type": "Snack",
        "archetype": "fruit_slices",
        "serving_unit": "8 slices",
        "serving_weight_g": 120,
        "calories_per_100g": 57,
        "protein_g": 0.4,
        "carbs_g": 15.2,
        "fats_g": 0.1,
        "fiber_g": 3.1,
        "healthy_score": 95.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 1.0, "vitamin_c_mg": 4.3, "vitamin_b6_mg": 0.03,
            "calcium_mg": 9.0, "iron_mg": 0.18, "potassium_mg": 116.0,
            "magnesium_mg": 7.0, "sodium_mg": 1.0, "zinc_mg": 0.1
        }
    },
    {
        "name": "Peach",
        "region": "Global / North India",
        "diet": "Veg",
        "meal_type": "Snack",
        "archetype": "fruit_whole",
        "serving_unit": "1 medium peach",
        "serving_weight_g": 150,
        "calories_per_100g": 39,
        "protein_g": 0.9,
        "carbs_g": 9.5,
        "fats_g": 0.3,
        "fiber_g": 1.5,
        "healthy_score": 94.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 16.0, "vitamin_c_mg": 6.6, "vitamin_b6_mg": 0.03,
            "calcium_mg": 6.0, "iron_mg": 0.25, "potassium_mg": 190.0,
            "magnesium_mg": 9.0, "sodium_mg": 0.0, "zinc_mg": 0.17
        }
    },
    {
        "name": "Plum (Aloo Bukhara)",
        "region": "Global / North India",
        "diet": "Veg",
        "meal_type": "Snack",
        "archetype": "fruit_whole",
        "serving_unit": "2 medium plums",
        "serving_weight_g": 130,
        "calories_per_100g": 46,
        "protein_g": 0.7,
        "carbs_g": 11.4,
        "fats_g": 0.3,
        "fiber_g": 1.4,
        "healthy_score": 94.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 17.0, "vitamin_c_mg": 9.5, "vitamin_b6_mg": 0.03,
            "calcium_mg": 6.0, "iron_mg": 0.17, "potassium_mg": 157.0,
            "magnesium_mg": 7.0, "sodium_mg": 0.0, "zinc_mg": 0.1
        }
    },

    # --- Exotic & Regional Fruits ---
    {
        "name": "Kiwi",
        "region": "Global / India",
        "diet": "Veg",
        "meal_type": "Snack",
        "archetype": "fruit_whole",
        "serving_unit": "1 medium kiwi",
        "serving_weight_g": 69,
        "calories_per_100g": 61,
        "protein_g": 1.1,
        "carbs_g": 14.7,
        "fats_g": 0.5,
        "fiber_g": 3.0,
        "healthy_score": 97.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 4.0, "vitamin_c_mg": 92.7, "vitamin_b6_mg": 0.06,
            "calcium_mg": 34.0, "iron_mg": 0.31, "potassium_mg": 312.0,
            "magnesium_mg": 17.0, "sodium_mg": 3.0, "zinc_mg": 0.14
        }
    },
    {
        "name": "Kiwi Slices",
        "region": "Global",
        "diet": "Veg",
        "meal_type": "Snack",
        "archetype": "fruit_slices",
        "serving_unit": "6 slices",
        "serving_weight_g": 75,
        "calories_per_100g": 61,
        "protein_g": 1.1,
        "carbs_g": 14.7,
        "fats_g": 0.5,
        "fiber_g": 3.0,
        "healthy_score": 97.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 4.0, "vitamin_c_mg": 92.7, "vitamin_b6_mg": 0.06,
            "calcium_mg": 34.0, "iron_mg": 0.31, "potassium_mg": 312.0,
            "magnesium_mg": 17.0, "sodium_mg": 3.0, "zinc_mg": 0.14
        }
    },
    {
        "name": "Dragon Fruit (Pitaya)",
        "region": "Tropical / India",
        "diet": "Veg",
        "meal_type": "Snack",
        "archetype": "fruit_whole",
        "serving_unit": "1 fruit",
        "serving_weight_g": 200,
        "calories_per_100g": 60,
        "protein_g": 1.2,
        "carbs_g": 13.0,
        "fats_g": 0.0,
        "fiber_g": 2.9,
        "healthy_score": 95.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 0.0, "vitamin_c_mg": 2.5, "vitamin_b6_mg": 0.04,
            "calcium_mg": 18.0, "iron_mg": 0.74, "potassium_mg": 350.0,
            "magnesium_mg": 40.0, "sodium_mg": 0.0, "zinc_mg": 0.1
        }
    },
    {
        "name": "Dragon Fruit Slices",
        "region": "Tropical / India",
        "diet": "Veg",
        "meal_type": "Snack",
        "archetype": "fruit_slices",
        "serving_unit": "6 slices",
        "serving_weight_g": 150,
        "calories_per_100g": 60,
        "protein_g": 1.2,
        "carbs_g": 13.0,
        "fats_g": 0.0,
        "fiber_g": 2.9,
        "healthy_score": 95.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 0.0, "vitamin_c_mg": 2.5, "vitamin_b6_mg": 0.04,
            "calcium_mg": 18.0, "iron_mg": 0.74, "potassium_mg": 350.0,
            "magnesium_mg": 40.0, "sodium_mg": 0.0, "zinc_mg": 0.1
        }
    },
    {
        "name": "Avocado",
        "region": "Global / Coorg",
        "diet": "Veg",
        "meal_type": "Breakfast / Snack",
        "archetype": "fruit_whole",
        "serving_unit": "1/2 avocado",
        "serving_weight_g": 100,
        "calories_per_100g": 160,
        "protein_g": 2.0,
        "carbs_g": 8.5,
        "fats_g": 14.7,
        "fiber_g": 6.7,
        "healthy_score": 96.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 7.0, "vitamin_c_mg": 10.0, "vitamin_b6_mg": 0.26,
            "calcium_mg": 12.0, "iron_mg": 0.55, "potassium_mg": 485.0,
            "magnesium_mg": 29.0, "sodium_mg": 7.0, "zinc_mg": 0.64
        }
    },
    {
        "name": "Avocado Slices",
        "region": "Global",
        "diet": "Veg",
        "meal_type": "Breakfast / Snack",
        "archetype": "fruit_slices",
        "serving_unit": "5 slices",
        "serving_weight_g": 80,
        "calories_per_100g": 160,
        "protein_g": 2.0,
        "carbs_g": 8.5,
        "fats_g": 14.7,
        "fiber_g": 6.7,
        "healthy_score": 96.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 7.0, "vitamin_c_mg": 10.0, "vitamin_b6_mg": 0.26,
            "calcium_mg": 12.0, "iron_mg": 0.55, "potassium_mg": 485.0,
            "magnesium_mg": 29.0, "sodium_mg": 7.0, "zinc_mg": 0.64
        }
    },
    {
        "name": "Chikoo / Sapodilla (Sapota)",
        "region": "India / Tropical",
        "diet": "Veg",
        "meal_type": "Snack",
        "archetype": "fruit_whole",
        "serving_unit": "1 medium fruit",
        "serving_weight_g": 85,
        "calories_per_100g": 83,
        "protein_g": 0.4,
        "carbs_g": 20.0,
        "fats_g": 1.1,
        "fiber_g": 5.3,
        "healthy_score": 94.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 3.0, "vitamin_c_mg": 14.7, "vitamin_b6_mg": 0.04,
            "calcium_mg": 21.0, "iron_mg": 0.8, "potassium_mg": 193.0,
            "magnesium_mg": 12.0, "sodium_mg": 12.0, "zinc_mg": 0.1
        }
    },
    {
        "name": "Custard Apple (Sitaphal)",
        "region": "India / Tropical",
        "diet": "Veg",
        "meal_type": "Snack",
        "archetype": "fruit_whole",
        "serving_unit": "1 medium fruit",
        "serving_weight_g": 150,
        "calories_per_100g": 94,
        "protein_g": 2.1,
        "carbs_g": 23.6,
        "fats_g": 0.3,
        "fiber_g": 4.4,
        "healthy_score": 93.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 0.0, "vitamin_c_mg": 36.3, "vitamin_b6_mg": 0.2,
            "calcium_mg": 24.0, "iron_mg": 0.6, "potassium_mg": 247.0,
            "magnesium_mg": 21.0, "sodium_mg": 9.0, "zinc_mg": 0.2
        }
    },
    {
        "name": "Fresh Figs (Anjeer)",
        "region": "India / Mediterranean",
        "diet": "Veg",
        "meal_type": "Snack",
        "archetype": "fruit_whole",
        "serving_unit": "2 fresh figs",
        "serving_weight_g": 100,
        "calories_per_100g": 74,
        "protein_g": 0.8,
        "carbs_g": 19.2,
        "fats_g": 0.3,
        "fiber_g": 2.9,
        "healthy_score": 95.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 7.0, "vitamin_c_mg": 2.0, "vitamin_b6_mg": 0.11,
            "calcium_mg": 35.0, "iron_mg": 0.37, "potassium_mg": 232.0,
            "magnesium_mg": 17.0, "sodium_mg": 1.0, "zinc_mg": 0.15
        }
    },
    {
        "name": "Dates (Khajoor)",
        "region": "Middle East / India",
        "diet": "Veg",
        "meal_type": "Snack",
        "archetype": "fruit_berries",
        "serving_unit": "3 dates",
        "serving_weight_g": 24,
        "calories_per_100g": 282,
        "protein_g": 2.5,
        "carbs_g": 75.0,
        "fats_g": 0.4,
        "fiber_g": 8.0,
        "healthy_score": 90.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 7.0, "vitamin_c_mg": 0.0, "vitamin_b6_mg": 0.25,
            "calcium_mg": 64.0, "iron_mg": 1.0, "potassium_mg": 656.0,
            "magnesium_mg": 54.0, "sodium_mg": 1.0, "zinc_mg": 0.44
        }
    },
    {
        "name": "Jamun (Black Plum)",
        "region": "India",
        "diet": "Veg",
        "meal_type": "Snack",
        "archetype": "fruit_berries",
        "serving_unit": "1 cup (approx 15 jamun)",
        "serving_weight_g": 135,
        "calories_per_100g": 60,
        "protein_g": 0.7,
        "carbs_g": 14.0,
        "fats_g": 0.2,
        "fiber_g": 0.9,
        "healthy_score": 96.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 3.0, "vitamin_c_mg": 18.0, "vitamin_b6_mg": 0.04,
            "calcium_mg": 19.0, "iron_mg": 0.8, "potassium_mg": 79.0,
            "magnesium_mg": 15.0, "sodium_mg": 26.0, "zinc_mg": 0.2
        }
    },
    {
        "name": "Amla (Indian Gooseberry)",
        "region": "India",
        "diet": "Veg",
        "meal_type": "Snack / Health",
        "archetype": "fruit_whole",
        "serving_unit": "1 whole amla",
        "serving_weight_g": 30,
        "calories_per_100g": 44,
        "protein_g": 0.9,
        "carbs_g": 10.2,
        "fats_g": 0.6,
        "fiber_g": 4.3,
        "healthy_score": 99.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 15.0, "vitamin_c_mg": 600.0, "vitamin_b6_mg": 0.05,
            "calcium_mg": 25.0, "iron_mg": 1.2, "potassium_mg": 225.0,
            "magnesium_mg": 16.0, "sodium_mg": 1.0, "zinc_mg": 0.15
        }
    },
    {
        "name": "Fresh Coconut Water",
        "region": "Tropical / India",
        "diet": "Veg",
        "meal_type": "Drink / Snack",
        "archetype": "fruit_drink",
        "serving_unit": "1 glass / tender coconut",
        "serving_weight_g": 240,
        "calories_per_100g": 19,
        "protein_g": 0.7,
        "carbs_g": 3.7,
        "fats_g": 0.2,
        "fiber_g": 1.1,
        "healthy_score": 98.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 0.0, "vitamin_c_mg": 2.4, "vitamin_b6_mg": 0.03,
            "calcium_mg": 24.0, "iron_mg": 0.29, "potassium_mg": 250.0,
            "magnesium_mg": 25.0, "sodium_mg": 105.0, "zinc_mg": 0.1
        }
    },
    {
        "name": "Fresh Coconut Kernel / Copra",
        "region": "South India / Coastal",
        "diet": "Veg",
        "meal_type": "Snack",
        "archetype": "fruit_pieces",
        "serving_unit": "2 pieces",
        "serving_weight_g": 45,
        "calories_per_100g": 354,
        "protein_g": 3.3,
        "carbs_g": 15.2,
        "fats_g": 33.5,
        "fiber_g": 9.0,
        "healthy_score": 88.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 0.0, "vitamin_c_mg": 3.3, "vitamin_b6_mg": 0.05,
            "calcium_mg": 14.0, "iron_mg": 2.4, "potassium_mg": 356.0,
            "magnesium_mg": 32.0, "sodium_mg": 20.0, "zinc_mg": 1.1
        }
    },

    # --- Fruit Salads ---
    {
        "name": "Mixed Fruit Salad",
        "region": "Global / India",
        "diet": "Veg",
        "meal_type": "Snack / Breakfast",
        "archetype": "fruit_salad",
        "serving_unit": "1 bowl",
        "serving_weight_g": 200,
        "calories_per_100g": 55,
        "protein_g": 0.8,
        "carbs_g": 13.5,
        "fats_g": 0.2,
        "fiber_g": 2.2,
        "healthy_score": 96.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 35.0, "vitamin_c_mg": 32.0, "vitamin_b6_mg": 0.1,
            "calcium_mg": 18.0, "iron_mg": 0.35, "potassium_mg": 210.0,
            "magnesium_mg": 14.0, "sodium_mg": 3.0, "zinc_mg": 0.12
        }
    },
    {
        "name": "Fruit Chaat",
        "region": "North India",
        "diet": "Veg",
        "meal_type": "Snack",
        "archetype": "fruit_salad",
        "serving_unit": "1 plate / bowl",
        "serving_weight_g": 200,
        "calories_per_100g": 58,
        "protein_g": 0.9,
        "carbs_g": 14.0,
        "fats_g": 0.3,
        "fiber_g": 2.2,
        "healthy_score": 95.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 35.0, "vitamin_c_mg": 30.0, "vitamin_b6_mg": 0.1,
            "calcium_mg": 20.0, "iron_mg": 0.4, "potassium_mg": 215.0,
            "magnesium_mg": 15.0, "sodium_mg": 180.0, "zinc_mg": 0.14
        }
    },

    # ==================== VEGETABLES ====================
    # --- Cucumber ---
    {
        "name": "Cucumber",
        "region": "Global / India (Kheera)",
        "diet": "Veg",
        "meal_type": "Lunch / Salad / Snack",
        "archetype": "vegetable_raw",
        "serving_unit": "1 whole cucumber",
        "serving_weight_g": 180,
        "calories_per_100g": 15,
        "protein_g": 0.7,
        "carbs_g": 3.6,
        "fats_g": 0.1,
        "fiber_g": 0.5,
        "healthy_score": 98.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 5.0, "vitamin_c_mg": 2.8, "vitamin_b6_mg": 0.04,
            "calcium_mg": 16.0, "iron_mg": 0.28, "potassium_mg": 147.0,
            "magnesium_mg": 13.0, "sodium_mg": 2.0, "zinc_mg": 0.2
        }
    },
    {
        "name": "Cucumber Slices",
        "region": "Global / India",
        "diet": "Veg",
        "meal_type": "Lunch / Salad",
        "archetype": "vegetable_slices",
        "serving_unit": "10 slices",
        "serving_weight_g": 60,
        "calories_per_100g": 15,
        "protein_g": 0.7,
        "carbs_g": 3.6,
        "fats_g": 0.1,
        "fiber_g": 0.5,
        "healthy_score": 98.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 5.0, "vitamin_c_mg": 2.8, "vitamin_b6_mg": 0.04,
            "calcium_mg": 16.0, "iron_mg": 0.28, "potassium_mg": 147.0,
            "magnesium_mg": 13.0, "sodium_mg": 2.0, "zinc_mg": 0.2
        }
    },
    {
        "name": "Cucumber Sticks",
        "region": "Global",
        "diet": "Veg",
        "meal_type": "Snack",
        "archetype": "vegetable_slices",
        "serving_unit": "6 sticks",
        "serving_weight_g": 60,
        "calories_per_100g": 15,
        "protein_g": 0.7,
        "carbs_g": 3.6,
        "fats_g": 0.1,
        "fiber_g": 0.5,
        "healthy_score": 98.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 5.0, "vitamin_c_mg": 2.8, "vitamin_b6_mg": 0.04,
            "calcium_mg": 16.0, "iron_mg": 0.28, "potassium_mg": 147.0,
            "magnesium_mg": 13.0, "sodium_mg": 2.0, "zinc_mg": 0.2
        }
    },

    # --- Carrot ---
    {
        "name": "Carrot",
        "region": "Global / India (Gajar)",
        "diet": "Veg",
        "meal_type": "Lunch / Salad / Snack",
        "archetype": "vegetable_raw",
        "serving_unit": "1 medium carrot",
        "serving_weight_g": 61,
        "calories_per_100g": 41,
        "protein_g": 0.9,
        "carbs_g": 9.6,
        "fats_g": 0.2,
        "fiber_g": 2.8,
        "healthy_score": 97.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 835.0, "vitamin_c_mg": 5.9, "vitamin_b6_mg": 0.14,
            "calcium_mg": 33.0, "iron_mg": 0.3, "potassium_mg": 320.0,
            "magnesium_mg": 12.0, "sodium_mg": 69.0, "zinc_mg": 0.24
        }
    },
    {
        "name": "Carrot Slices / Rounds",
        "region": "Global / India",
        "diet": "Veg",
        "meal_type": "Lunch / Salad",
        "archetype": "vegetable_slices",
        "serving_unit": "10 slices",
        "serving_weight_g": 60,
        "calories_per_100g": 41,
        "protein_g": 0.9,
        "carbs_g": 9.6,
        "fats_g": 0.2,
        "fiber_g": 2.8,
        "healthy_score": 97.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 835.0, "vitamin_c_mg": 5.9, "vitamin_b6_mg": 0.14,
            "calcium_mg": 33.0, "iron_mg": 0.3, "potassium_mg": 320.0,
            "magnesium_mg": 12.0, "sodium_mg": 69.0, "zinc_mg": 0.24
        }
    },
    {
        "name": "Carrot Sticks",
        "region": "Global",
        "diet": "Veg",
        "meal_type": "Snack",
        "archetype": "vegetable_slices",
        "serving_unit": "6 sticks",
        "serving_weight_g": 60,
        "calories_per_100g": 41,
        "protein_g": 0.9,
        "carbs_g": 9.6,
        "fats_g": 0.2,
        "fiber_g": 2.8,
        "healthy_score": 97.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 835.0, "vitamin_c_mg": 5.9, "vitamin_b6_mg": 0.14,
            "calcium_mg": 33.0, "iron_mg": 0.3, "potassium_mg": 320.0,
            "magnesium_mg": 12.0, "sodium_mg": 69.0, "zinc_mg": 0.24
        }
    },

    # --- Tomato ---
    {
        "name": "Tomato",
        "region": "Global / India (Tamatar)",
        "diet": "Veg",
        "meal_type": "Lunch / Salad / Dinner",
        "archetype": "vegetable_raw",
        "serving_unit": "1 medium tomato",
        "serving_weight_g": 123,
        "calories_per_100g": 18,
        "protein_g": 0.9,
        "carbs_g": 3.9,
        "fats_g": 0.2,
        "fiber_g": 1.2,
        "healthy_score": 96.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 42.0, "vitamin_c_mg": 13.7, "vitamin_b6_mg": 0.08,
            "calcium_mg": 10.0, "iron_mg": 0.27, "potassium_mg": 237.0,
            "magnesium_mg": 11.0, "sodium_mg": 5.0, "zinc_mg": 0.17
        }
    },
    {
        "name": "Tomato Slices",
        "region": "Global / India",
        "diet": "Veg",
        "meal_type": "Salad / Lunch",
        "archetype": "vegetable_slices",
        "serving_unit": "5 slices",
        "serving_weight_g": 65,
        "calories_per_100g": 18,
        "protein_g": 0.9,
        "carbs_g": 3.9,
        "fats_g": 0.2,
        "fiber_g": 1.2,
        "healthy_score": 96.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 42.0, "vitamin_c_mg": 13.7, "vitamin_b6_mg": 0.08,
            "calcium_mg": 10.0, "iron_mg": 0.27, "potassium_mg": 237.0,
            "magnesium_mg": 11.0, "sodium_mg": 5.0, "zinc_mg": 0.17
        }
    },

    # --- Onion ---
    {
        "name": "Onion",
        "region": "Global / India (Pyaz)",
        "diet": "Veg",
        "meal_type": "Lunch / Dinner",
        "archetype": "vegetable_raw",
        "serving_unit": "1 medium onion",
        "serving_weight_g": 110,
        "calories_per_100g": 40,
        "protein_g": 1.1,
        "carbs_g": 9.3,
        "fats_g": 0.1,
        "fiber_g": 1.7,
        "healthy_score": 92.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 0.0, "vitamin_c_mg": 7.4, "vitamin_b6_mg": 0.12,
            "calcium_mg": 23.0, "iron_mg": 0.21, "potassium_mg": 146.0,
            "magnesium_mg": 10.0, "sodium_mg": 4.0, "zinc_mg": 0.17
        }
    },
    {
        "name": "Onion Slices / Rings",
        "region": "India / Global",
        "diet": "Veg",
        "meal_type": "Salad / Accompaniment",
        "archetype": "vegetable_slices",
        "serving_unit": "1 small bowl (10-12 rings)",
        "serving_weight_g": 50,
        "calories_per_100g": 40,
        "protein_g": 1.1,
        "carbs_g": 9.3,
        "fats_g": 0.1,
        "fiber_g": 1.7,
        "healthy_score": 92.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 0.0, "vitamin_c_mg": 7.4, "vitamin_b6_mg": 0.12,
            "calcium_mg": 23.0, "iron_mg": 0.21, "potassium_mg": 146.0,
            "magnesium_mg": 10.0, "sodium_mg": 4.0, "zinc_mg": 0.17
        }
    },

    # --- Spinach & Leafy Greens ---
    {
        "name": "Spinach (Palak)",
        "region": "Global / India",
        "diet": "Veg",
        "meal_type": "Lunch / Dinner",
        "archetype": "vegetable_greens",
        "serving_unit": "1 cup raw leaves",
        "serving_weight_g": 30,
        "calories_per_100g": 23,
        "protein_g": 2.9,
        "carbs_g": 3.6,
        "fats_g": 0.4,
        "fiber_g": 2.2,
        "healthy_score": 99.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 469.0, "vitamin_c_mg": 28.1, "vitamin_b6_mg": 0.2,
            "calcium_mg": 99.0, "iron_mg": 2.7, "potassium_mg": 558.0,
            "magnesium_mg": 79.0, "sodium_mg": 79.0, "zinc_mg": 0.53
        }
    },
    {
        "name": "Steamed Spinach (Cooked Palak)",
        "region": "Global / India",
        "diet": "Veg",
        "meal_type": "Lunch / Dinner",
        "archetype": "vegetable_cooked",
        "serving_unit": "1 cup cooked",
        "serving_weight_g": 180,
        "calories_per_100g": 23,
        "protein_g": 3.0,
        "carbs_g": 3.8,
        "fats_g": 0.3,
        "fiber_g": 2.4,
        "healthy_score": 99.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 524.0, "vitamin_c_mg": 18.0, "vitamin_b6_mg": 0.24,
            "calcium_mg": 136.0, "iron_mg": 3.6, "potassium_mg": 466.0,
            "magnesium_mg": 87.0, "sodium_mg": 70.0, "zinc_mg": 0.76
        }
    },
    {
        "name": "Lettuce / Salad Greens",
        "region": "Global",
        "diet": "Veg",
        "meal_type": "Salad",
        "archetype": "vegetable_greens",
        "serving_unit": "1 cup shredded",
        "serving_weight_g": 50,
        "calories_per_100g": 15,
        "protein_g": 1.4,
        "carbs_g": 2.9,
        "fats_g": 0.2,
        "fiber_g": 1.3,
        "healthy_score": 97.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 370.0, "vitamin_c_mg": 9.2, "vitamin_b6_mg": 0.09,
            "calcium_mg": 36.0, "iron_mg": 0.86, "potassium_mg": 194.0,
            "magnesium_mg": 13.0, "sodium_mg": 28.0, "zinc_mg": 0.23
        }
    },

    # --- Cruciferous Vegetables ---
    {
        "name": "Broccoli",
        "region": "Global",
        "diet": "Veg",
        "meal_type": "Lunch / Dinner",
        "archetype": "vegetable_florets",
        "serving_unit": "1 cup chopped / florets",
        "serving_weight_g": 91,
        "calories_per_100g": 34,
        "protein_g": 2.8,
        "carbs_g": 6.6,
        "fats_g": 0.4,
        "fiber_g": 2.6,
        "healthy_score": 98.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 31.0, "vitamin_c_mg": 89.2, "vitamin_b6_mg": 0.18,
            "calcium_mg": 47.0, "iron_mg": 0.73, "potassium_mg": 316.0,
            "magnesium_mg": 21.0, "sodium_mg": 33.0, "zinc_mg": 0.41
        }
    },
    {
        "name": "Broccoli Florets",
        "region": "Global",
        "diet": "Veg",
        "meal_type": "Lunch / Dinner",
        "archetype": "vegetable_florets",
        "serving_unit": "1 cup florets",
        "serving_weight_g": 90,
        "calories_per_100g": 34,
        "protein_g": 2.8,
        "carbs_g": 6.6,
        "fats_g": 0.4,
        "fiber_g": 2.6,
        "healthy_score": 98.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 31.0, "vitamin_c_mg": 89.2, "vitamin_b6_mg": 0.18,
            "calcium_mg": 47.0, "iron_mg": 0.73, "potassium_mg": 316.0,
            "magnesium_mg": 21.0, "sodium_mg": 33.0, "zinc_mg": 0.41
        }
    },
    {
        "name": "Steamed Broccoli",
        "region": "Global",
        "diet": "Veg",
        "meal_type": "Lunch / Dinner",
        "archetype": "vegetable_cooked",
        "serving_unit": "1 cup steamed",
        "serving_weight_g": 150,
        "calories_per_100g": 35,
        "protein_g": 2.4,
        "carbs_g": 7.2,
        "fats_g": 0.4,
        "fiber_g": 3.3,
        "healthy_score": 98.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 77.0, "vitamin_c_mg": 64.9, "vitamin_b6_mg": 0.2,
            "calcium_mg": 40.0, "iron_mg": 0.67, "potassium_mg": 293.0,
            "magnesium_mg": 21.0, "sodium_mg": 41.0, "zinc_mg": 0.45
        }
    },
    {
        "name": "Cauliflower (Gobi)",
        "region": "Global / India",
        "diet": "Veg",
        "meal_type": "Lunch / Dinner",
        "archetype": "vegetable_florets",
        "serving_unit": "1 cup chopped / florets",
        "serving_weight_g": 107,
        "calories_per_100g": 25,
        "protein_g": 1.9,
        "carbs_g": 5.0,
        "fats_g": 0.3,
        "fiber_g": 2.0,
        "healthy_score": 96.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 0.0, "vitamin_c_mg": 48.2, "vitamin_b6_mg": 0.18,
            "calcium_mg": 22.0, "iron_mg": 0.42, "potassium_mg": 299.0,
            "magnesium_mg": 15.0, "sodium_mg": 30.0, "zinc_mg": 0.27
        }
    },
    {
        "name": "Cauliflower Florets",
        "region": "Global / India",
        "diet": "Veg",
        "meal_type": "Lunch / Dinner",
        "archetype": "vegetable_florets",
        "serving_unit": "1 cup florets",
        "serving_weight_g": 100,
        "calories_per_100g": 25,
        "protein_g": 1.9,
        "carbs_g": 5.0,
        "fats_g": 0.3,
        "fiber_g": 2.0,
        "healthy_score": 96.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 0.0, "vitamin_c_mg": 48.2, "vitamin_b6_mg": 0.18,
            "calcium_mg": 22.0, "iron_mg": 0.42, "potassium_mg": 299.0,
            "magnesium_mg": 15.0, "sodium_mg": 30.0, "zinc_mg": 0.27
        }
    },
    {
        "name": "Cabbage",
        "region": "Global / India (Patta Gobi)",
        "diet": "Veg",
        "meal_type": "Lunch / Dinner / Salad",
        "archetype": "vegetable_greens",
        "serving_unit": "1 cup shredded",
        "serving_weight_g": 89,
        "calories_per_100g": 25,
        "protein_g": 1.3,
        "carbs_g": 5.8,
        "fats_g": 0.1,
        "fiber_g": 2.5,
        "healthy_score": 96.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 5.0, "vitamin_c_mg": 36.6, "vitamin_b6_mg": 0.12,
            "calcium_mg": 40.0, "iron_mg": 0.47, "potassium_mg": 170.0,
            "magnesium_mg": 12.0, "sodium_mg": 18.0, "zinc_mg": 0.18
        }
    },

    # --- Capsicum & Bell Peppers ---
    {
        "name": "Capsicum / Bell Pepper (Green)",
        "region": "Global / India (Shimla Mirch)",
        "diet": "Veg",
        "meal_type": "Lunch / Dinner / Salad",
        "archetype": "vegetable_raw",
        "serving_unit": "1 medium pepper",
        "serving_weight_g": 119,
        "calories_per_100g": 20,
        "protein_g": 0.9,
        "carbs_g": 4.6,
        "fats_g": 0.2,
        "fiber_g": 1.7,
        "healthy_score": 97.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 18.0, "vitamin_c_mg": 80.4, "vitamin_b6_mg": 0.22,
            "calcium_mg": 10.0, "iron_mg": 0.34, "potassium_mg": 175.0,
            "magnesium_mg": 10.0, "sodium_mg": 3.0, "zinc_mg": 0.13
        }
    },
    {
        "name": "Red Bell Pepper",
        "region": "Global",
        "diet": "Veg",
        "meal_type": "Lunch / Dinner / Salad",
        "archetype": "vegetable_raw",
        "serving_unit": "1 medium pepper",
        "serving_weight_g": 119,
        "calories_per_100g": 31,
        "protein_g": 1.0,
        "carbs_g": 6.0,
        "fats_g": 0.3,
        "fiber_g": 2.1,
        "healthy_score": 98.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 157.0, "vitamin_c_mg": 127.7, "vitamin_b6_mg": 0.29,
            "calcium_mg": 7.0, "iron_mg": 0.43, "potassium_mg": 211.0,
            "magnesium_mg": 12.0, "sodium_mg": 4.0, "zinc_mg": 0.25
        }
    },
    {
        "name": "Capsicum Slices / Strips",
        "region": "Global / India",
        "diet": "Veg",
        "meal_type": "Salad / Stir fry",
        "archetype": "vegetable_slices",
        "serving_unit": "1 cup strips",
        "serving_weight_g": 92,
        "calories_per_100g": 20,
        "protein_g": 0.9,
        "carbs_g": 4.6,
        "fats_g": 0.2,
        "fiber_g": 1.7,
        "healthy_score": 97.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 18.0, "vitamin_c_mg": 80.4, "vitamin_b6_mg": 0.22,
            "calcium_mg": 10.0, "iron_mg": 0.34, "potassium_mg": 175.0,
            "magnesium_mg": 10.0, "sodium_mg": 3.0, "zinc_mg": 0.13
        }
    },

    # --- Root Vegetables ---
    {
        "name": "Beetroot",
        "region": "Global / India (Chukandar)",
        "diet": "Veg",
        "meal_type": "Lunch / Salad",
        "archetype": "vegetable_raw",
        "serving_unit": "1 medium beetroot",
        "serving_weight_g": 110,
        "calories_per_100g": 43,
        "protein_g": 1.6,
        "carbs_g": 9.6,
        "fats_g": 0.2,
        "fiber_g": 2.8,
        "healthy_score": 96.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 2.0, "vitamin_c_mg": 4.9, "vitamin_b6_mg": 0.07,
            "calcium_mg": 16.0, "iron_mg": 0.8, "potassium_mg": 325.0,
            "magnesium_mg": 23.0, "sodium_mg": 78.0, "zinc_mg": 0.35
        }
    },
    {
        "name": "Beetroot Slices",
        "region": "Global / India",
        "diet": "Veg",
        "meal_type": "Salad",
        "archetype": "vegetable_slices",
        "serving_unit": "6 slices",
        "serving_weight_g": 50,
        "calories_per_100g": 43,
        "protein_g": 1.6,
        "carbs_g": 9.6,
        "fats_g": 0.2,
        "fiber_g": 2.8,
        "healthy_score": 96.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 2.0, "vitamin_c_mg": 4.9, "vitamin_b6_mg": 0.07,
            "calcium_mg": 16.0, "iron_mg": 0.8, "potassium_mg": 325.0,
            "magnesium_mg": 23.0, "sodium_mg": 78.0, "zinc_mg": 0.35
        }
    },
    {
        "name": "Radish (Mooli)",
        "region": "India / Global",
        "diet": "Veg",
        "meal_type": "Salad / Lunch",
        "archetype": "vegetable_raw",
        "serving_unit": "1 medium radish",
        "serving_weight_g": 116,
        "calories_per_100g": 16,
        "protein_g": 0.7,
        "carbs_g": 3.4,
        "fats_g": 0.1,
        "fiber_g": 1.6,
        "healthy_score": 96.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 0.0, "vitamin_c_mg": 14.8, "vitamin_b6_mg": 0.07,
            "calcium_mg": 25.0, "iron_mg": 0.34, "potassium_mg": 233.0,
            "magnesium_mg": 10.0, "sodium_mg": 39.0, "zinc_mg": 0.28
        }
    },
    {
        "name": "Radish Slices",
        "region": "India / Global",
        "diet": "Veg",
        "meal_type": "Salad",
        "archetype": "vegetable_slices",
        "serving_unit": "10 slices",
        "serving_weight_g": 50,
        "calories_per_100g": 16,
        "protein_g": 0.7,
        "carbs_g": 3.4,
        "fats_g": 0.1,
        "fiber_g": 1.6,
        "healthy_score": 96.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 0.0, "vitamin_c_mg": 14.8, "vitamin_b6_mg": 0.07,
            "calcium_mg": 25.0, "iron_mg": 0.34, "potassium_mg": 233.0,
            "magnesium_mg": 10.0, "sodium_mg": 39.0, "zinc_mg": 0.28
        }
    },
    {
        "name": "Sweet Potato (Shakarkandi)",
        "region": "Global / India",
        "diet": "Veg",
        "meal_type": "Breakfast / Snack",
        "archetype": "vegetable_cooked",
        "serving_unit": "1 medium sweet potato",
        "serving_weight_g": 130,
        "calories_per_100g": 86,
        "protein_g": 1.6,
        "carbs_g": 20.1,
        "fats_g": 0.1,
        "fiber_g": 3.0,
        "healthy_score": 96.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 709.0, "vitamin_c_mg": 2.4, "vitamin_b6_mg": 0.21,
            "calcium_mg": 30.0, "iron_mg": 0.61, "potassium_mg": 337.0,
            "magnesium_mg": 25.0, "sodium_mg": 55.0, "zinc_mg": 0.3
        }
    },
    {
        "name": "Boiled Potato (Aloo)",
        "region": "Global / India",
        "diet": "Veg",
        "meal_type": "Lunch / Dinner",
        "archetype": "vegetable_cooked",
        "serving_unit": "1 medium potato",
        "serving_weight_g": 150,
        "calories_per_100g": 87,
        "protein_g": 1.9,
        "carbs_g": 20.1,
        "fats_g": 0.1,
        "fiber_g": 1.8,
        "healthy_score": 86.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 0.0, "vitamin_c_mg": 13.0, "vitamin_b6_mg": 0.3,
            "calcium_mg": 12.0, "iron_mg": 0.8, "potassium_mg": 379.0,
            "magnesium_mg": 23.0, "sodium_mg": 4.0, "zinc_mg": 0.35
        }
    },

    # --- Gourds, Okra & Regional Veggies ---
    {
        "name": "Ladies Finger / Okra (Bhindi)",
        "region": "India / Global",
        "diet": "Veg",
        "meal_type": "Lunch / Dinner",
        "archetype": "vegetable_cooked",
        "serving_unit": "1 cup sliced / cooked",
        "serving_weight_g": 120,
        "calories_per_100g": 33,
        "protein_g": 1.9,
        "carbs_g": 7.5,
        "fats_g": 0.2,
        "fiber_g": 3.2,
        "healthy_score": 96.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 36.0, "vitamin_c_mg": 23.0, "vitamin_b6_mg": 0.22,
            "calcium_mg": 82.0, "iron_mg": 0.62, "potassium_mg": 299.0,
            "magnesium_mg": 57.0, "sodium_mg": 7.0, "zinc_mg": 0.58
        }
    },
    {
        "name": "Bottle Gourd (Lauki / Doodhi)",
        "region": "India",
        "diet": "Veg",
        "meal_type": "Lunch / Dinner",
        "archetype": "vegetable_cooked",
        "serving_unit": "1 cup cooked",
        "serving_weight_g": 150,
        "calories_per_100g": 15,
        "protein_g": 0.6,
        "carbs_g": 3.4,
        "fats_g": 0.1,
        "fiber_g": 1.2,
        "healthy_score": 98.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 5.0, "vitamin_c_mg": 10.0, "vitamin_b6_mg": 0.04,
            "calcium_mg": 26.0, "iron_mg": 0.2, "potassium_mg": 150.0,
            "magnesium_mg": 11.0, "sodium_mg": 2.0, "zinc_mg": 0.7
        }
    },
    {
        "name": "Bitter Gourd (Karela)",
        "region": "India",
        "diet": "Veg",
        "meal_type": "Lunch / Dinner",
        "archetype": "vegetable_cooked",
        "serving_unit": "1 cup cooked",
        "serving_weight_g": 150,
        "calories_per_100g": 25,
        "protein_g": 1.0,
        "carbs_g": 5.0,
        "fats_g": 0.2,
        "fiber_g": 2.8,
        "healthy_score": 99.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 24.0, "vitamin_c_mg": 84.0, "vitamin_b6_mg": 0.04,
            "calcium_mg": 19.0, "iron_mg": 0.43, "potassium_mg": 296.0,
            "magnesium_mg": 17.0, "sodium_mg": 5.0, "zinc_mg": 0.8
        }
    },
    {
        "name": "Green Peas (Matar)",
        "region": "Global / India",
        "diet": "Veg",
        "meal_type": "Lunch / Dinner",
        "archetype": "vegetable_florets",
        "serving_unit": "1/2 cup steamed",
        "serving_weight_g": 80,
        "calories_per_100g": 81,
        "protein_g": 5.4,
        "carbs_g": 14.5,
        "fats_g": 0.4,
        "fiber_g": 5.7,
        "healthy_score": 96.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 38.0, "vitamin_c_mg": 40.0, "vitamin_b6_mg": 0.17,
            "calcium_mg": 25.0, "iron_mg": 1.47, "potassium_mg": 244.0,
            "magnesium_mg": 33.0, "sodium_mg": 5.0, "zinc_mg": 1.2
        }
    },
    {
        "name": "Sweet Corn (Boiled)",
        "region": "Global / India",
        "diet": "Veg",
        "meal_type": "Snack",
        "archetype": "vegetable_florets",
        "serving_unit": "1 cup boiled kernels",
        "serving_weight_g": 164,
        "calories_per_100g": 86,
        "protein_g": 3.2,
        "carbs_g": 19.0,
        "fats_g": 1.2,
        "fiber_g": 2.7,
        "healthy_score": 94.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 9.0, "vitamin_c_mg": 6.8, "vitamin_b6_mg": 0.09,
            "calcium_mg": 2.0, "iron_mg": 0.52, "potassium_mg": 270.0,
            "magnesium_mg": 37.0, "sodium_mg": 15.0, "zinc_mg": 0.46
        }
    },
    {
        "name": "Sweet Corn on the Cob",
        "region": "Global / India (Bhutta)",
        "diet": "Veg",
        "meal_type": "Snack",
        "archetype": "vegetable_raw",
        "serving_unit": "1 ear / cob",
        "serving_weight_g": 103,
        "calories_per_100g": 86,
        "protein_g": 3.2,
        "carbs_g": 19.0,
        "fats_g": 1.2,
        "fiber_g": 2.7,
        "healthy_score": 94.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 9.0, "vitamin_c_mg": 6.8, "vitamin_b6_mg": 0.09,
            "calcium_mg": 2.0, "iron_mg": 0.52, "potassium_mg": 270.0,
            "magnesium_mg": 37.0, "sodium_mg": 15.0, "zinc_mg": 0.46
        }
    },
    {
        "name": "French Beans (Green Beans)",
        "region": "Global / India",
        "diet": "Veg",
        "meal_type": "Lunch / Dinner",
        "archetype": "vegetable_cooked",
        "serving_unit": "1 cup steamed",
        "serving_weight_g": 100,
        "calories_per_100g": 31,
        "protein_g": 1.8,
        "carbs_g": 7.0,
        "fats_g": 0.2,
        "fiber_g": 2.7,
        "healthy_score": 97.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 35.0, "vitamin_c_mg": 12.2, "vitamin_b6_mg": 0.14,
            "calcium_mg": 37.0, "iron_mg": 1.03, "potassium_mg": 211.0,
            "magnesium_mg": 25.0, "sodium_mg": 6.0, "zinc_mg": 0.24
        }
    },
    {
        "name": "Brinjal / Eggplant / Baingan",
        "region": "India / Global",
        "diet": "Veg",
        "meal_type": "Lunch / Dinner",
        "archetype": "vegetable_cooked",
        "serving_unit": "1 cup cubed",
        "serving_weight_g": 100,
        "calories_per_100g": 25,
        "protein_g": 1.0,
        "carbs_g": 5.9,
        "fats_g": 0.2,
        "fiber_g": 3.0,
        "healthy_score": 95.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 1.0, "vitamin_c_mg": 2.2, "vitamin_b6_mg": 0.08,
            "calcium_mg": 9.0, "iron_mg": 0.23, "potassium_mg": 229.0,
            "magnesium_mg": 14.0, "sodium_mg": 2.0, "zinc_mg": 0.16
        }
    },
    {
        "name": "Zucchini",
        "region": "Global",
        "diet": "Veg",
        "meal_type": "Lunch / Dinner",
        "archetype": "vegetable_raw",
        "serving_unit": "1 medium zucchini",
        "serving_weight_g": 196,
        "calories_per_100g": 17,
        "protein_g": 1.2,
        "carbs_g": 3.1,
        "fats_g": 0.3,
        "fiber_g": 1.0,
        "healthy_score": 97.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 10.0, "vitamin_c_mg": 17.9, "vitamin_b6_mg": 0.16,
            "calcium_mg": 16.0, "iron_mg": 0.37, "potassium_mg": 261.0,
            "magnesium_mg": 18.0, "sodium_mg": 8.0, "zinc_mg": 0.32
        }
    },
    {
        "name": "Zucchini Slices",
        "region": "Global",
        "diet": "Veg",
        "meal_type": "Salad / Stir fry",
        "archetype": "vegetable_slices",
        "serving_unit": "10 slices",
        "serving_weight_g": 80,
        "calories_per_100g": 17,
        "protein_g": 1.2,
        "carbs_g": 3.1,
        "fats_g": 0.3,
        "fiber_g": 1.0,
        "healthy_score": 97.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 10.0, "vitamin_c_mg": 17.9, "vitamin_b6_mg": 0.16,
            "calcium_mg": 16.0, "iron_mg": 0.37, "potassium_mg": 261.0,
            "magnesium_mg": 18.0, "sodium_mg": 8.0, "zinc_mg": 0.32
        }
    },
    {
        "name": "Button Mushrooms (Fresh)",
        "region": "Global / India",
        "diet": "Veg",
        "meal_type": "Lunch / Dinner",
        "archetype": "vegetable_cooked",
        "serving_unit": "1 cup sliced",
        "serving_weight_g": 70,
        "calories_per_100g": 22,
        "protein_g": 3.1,
        "carbs_g": 3.3,
        "fats_g": 0.3,
        "fiber_g": 1.0,
        "healthy_score": 96.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 0.0, "vitamin_c_mg": 2.1, "vitamin_b6_mg": 0.1,
            "calcium_mg": 3.0, "iron_mg": 0.5, "potassium_mg": 318.0,
            "magnesium_mg": 9.0, "sodium_mg": 5.0, "zinc_mg": 0.52
        }
    },
    {
        "name": "Celery Sticks",
        "region": "Global",
        "diet": "Veg",
        "meal_type": "Snack / Salad",
        "archetype": "vegetable_slices",
        "serving_unit": "4 sticks",
        "serving_weight_g": 60,
        "calories_per_100g": 16,
        "protein_g": 0.7,
        "carbs_g": 3.0,
        "fats_g": 0.2,
        "fiber_g": 1.6,
        "healthy_score": 98.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 22.0, "vitamin_c_mg": 3.1, "vitamin_b6_mg": 0.07,
            "calcium_mg": 40.0, "iron_mg": 0.2, "potassium_mg": 260.0,
            "magnesium_mg": 11.0, "sodium_mg": 80.0, "zinc_mg": 0.13
        }
    },
    {
        "name": "Asparagus Spears",
        "region": "Global",
        "diet": "Veg",
        "meal_type": "Lunch / Dinner",
        "archetype": "vegetable_cooked",
        "serving_unit": "6 spears",
        "serving_weight_g": 90,
        "calories_per_100g": 20,
        "protein_g": 2.2,
        "carbs_g": 3.9,
        "fats_g": 0.1,
        "fiber_g": 2.1,
        "healthy_score": 98.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 38.0, "vitamin_c_mg": 5.6, "vitamin_b6_mg": 0.09,
            "calcium_mg": 24.0, "iron_mg": 2.14, "potassium_mg": 202.0,
            "magnesium_mg": 14.0, "sodium_mg": 2.0, "zinc_mg": 0.54
        }
    },
    {
        "name": "Green Salad Plate",
        "region": "India / Global",
        "diet": "Veg",
        "meal_type": "Lunch / Dinner / Salad",
        "archetype": "vegetable_salad",
        "serving_unit": "1 salad plate (cucumber, tomato, carrot, onion)",
        "serving_weight_g": 180,
        "calories_per_100g": 22,
        "protein_g": 0.9,
        "carbs_g": 4.5,
        "fats_g": 0.2,
        "fiber_g": 1.8,
        "healthy_score": 98.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 250.0, "vitamin_c_mg": 12.0, "vitamin_b6_mg": 0.1,
            "calcium_mg": 22.0, "iron_mg": 0.4, "potassium_mg": 210.0,
            "magnesium_mg": 14.0, "sodium_mg": 15.0, "zinc_mg": 0.2
        }
    },
    {
        "name": "Mixed Vegetable Stir Fry / Boiled Veggies",
        "region": "Global / India",
        "diet": "Veg",
        "meal_type": "Lunch / Dinner",
        "archetype": "vegetable_cooked",
        "serving_unit": "1 bowl",
        "serving_weight_g": 180,
        "calories_per_100g": 42,
        "protein_g": 1.8,
        "carbs_g": 7.5,
        "fats_g": 0.8,
        "fiber_g": 2.8,
        "healthy_score": 97.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 180.0, "vitamin_c_mg": 25.0, "vitamin_b6_mg": 0.15,
            "calcium_mg": 32.0, "iron_mg": 0.8, "potassium_mg": 240.0,
            "magnesium_mg": 20.0, "sodium_mg": 60.0, "zinc_mg": 0.4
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
            # update with verified profile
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
    print("Adding comprehensive fruits and vegetables to database...")
    update_db('assets/food_nutrition_db.json', FRUITS_AND_VEGGIES)
    update_db('assets/food_data/india.json', FRUITS_AND_VEGGIES)
    update_db('assets/food_data/usa.json', FRUITS_AND_VEGGIES)

    # Update categories_meta.json counts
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
