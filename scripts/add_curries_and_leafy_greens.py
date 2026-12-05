#!/usr/bin/env python3
"""
Adds comprehensive suite of Curries, Dals, and Leafy Greens (Saag, Keerai, Pappu)
into assets/food_nutrition_db.json, assets/food_data/india.json, and assets/food_data/usa.json.
Standardized on ICMR-NIN & USDA nutritional references.
"""

import json
import os

CURRIES_AND_LEAFY = [
    # ==================== LEAFY GREENS (RAW, COOKED & SAAG) ====================
    # --- Amaranth Leaves / Thotakura / Chaulai ---
    {
        "name": "Amaranth Leaves (Thotakura / Chaulai)",
        "region": "India",
        "diet": "Veg",
        "meal_type": "Lunch / Dinner",
        "archetype": "vegetable_greens",
        "serving_unit": "1 cup raw leaves",
        "serving_weight_g": 30,
        "calories_per_100g": 23,
        "protein_g": 2.5,
        "carbs_g": 4.0,
        "fats_g": 0.3,
        "fiber_g": 2.2,
        "healthy_score": 99.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 146.0, "vitamin_c_mg": 43.3, "vitamin_b6_mg": 0.19,
            "calcium_mg": 215.0, "iron_mg": 2.32, "potassium_mg": 611.0,
            "magnesium_mg": 55.0, "sodium_mg": 20.0, "zinc_mg": 0.9
        }
    },
    {
        "name": "Thotakura Pappu (Amaranth Dal)",
        "region": "Andhra / South India",
        "diet": "Veg",
        "meal_type": "Lunch / Dinner",
        "archetype": "dal_curry",
        "serving_unit": "1 bowl",
        "serving_weight_g": 180,
        "calories_per_100g": 110,
        "protein_g": 6.2,
        "carbs_g": 15.0,
        "fats_g": 2.5,
        "fiber_g": 3.5,
        "healthy_score": 95.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 95.0, "vitamin_c_mg": 14.0, "vitamin_b6_mg": 0.15,
            "calcium_mg": 85.0, "iron_mg": 2.2, "potassium_mg": 320.0,
            "magnesium_mg": 40.0, "sodium_mg": 260.0, "zinc_mg": 1.1
        }
    },
    {
        "name": "Thotakura Vepudu (Amaranth Stir Fry)",
        "region": "Andhra / South India",
        "diet": "Veg",
        "meal_type": "Lunch / Dinner",
        "archetype": "vegetable_cooked",
        "serving_unit": "1 bowl",
        "serving_weight_g": 150,
        "calories_per_100g": 75,
        "protein_g": 3.0,
        "carbs_g": 6.5,
        "fats_g": 4.0,
        "fiber_g": 3.2,
        "healthy_score": 97.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 120.0, "vitamin_c_mg": 25.0, "vitamin_b6_mg": 0.16,
            "calcium_mg": 180.0, "iron_mg": 2.5, "potassium_mg": 450.0,
            "magnesium_mg": 48.0, "sodium_mg": 190.0, "zinc_mg": 0.8
        }
    },

    # --- Moringa / Drumstick Leaves (Munagaku / Murungai Keerai) ---
    {
        "name": "Moringa Leaves (Drumstick Leaves / Munagaku)",
        "region": "South India",
        "diet": "Veg",
        "meal_type": "Lunch / Dinner",
        "archetype": "vegetable_greens",
        "serving_unit": "1 cup raw leaves",
        "serving_weight_g": 35,
        "calories_per_100g": 64,
        "protein_g": 9.4,
        "carbs_g": 8.3,
        "fats_g": 1.4,
        "fiber_g": 2.0,
        "healthy_score": 99.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 378.0, "vitamin_c_mg": 51.7, "vitamin_b6_mg": 1.2,
            "calcium_mg": 185.0, "iron_mg": 4.0, "potassium_mg": 337.0,
            "magnesium_mg": 42.0, "sodium_mg": 9.0, "zinc_mg": 0.6
        }
    },
    {
        "name": "Munagaku Pappu (Moringa Leaves Dal)",
        "region": "Andhra / South India",
        "diet": "Veg",
        "meal_type": "Lunch / Dinner",
        "archetype": "dal_curry",
        "serving_unit": "1 bowl",
        "serving_weight_g": 180,
        "calories_per_100g": 120,
        "protein_g": 7.0,
        "carbs_g": 16.0,
        "fats_g": 3.0,
        "fiber_g": 3.5,
        "healthy_score": 97.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 150.0, "vitamin_c_mg": 20.0, "vitamin_b6_mg": 0.25,
            "calcium_mg": 110.0, "iron_mg": 2.8, "potassium_mg": 360.0,
            "magnesium_mg": 45.0, "sodium_mg": 240.0, "zinc_mg": 1.2
        }
    },

    # --- Gongura (Sorrel Leaves) ---
    {
        "name": "Fresh Gongura Leaves (Sorrel)",
        "region": "Andhra / South India",
        "diet": "Veg",
        "meal_type": "Lunch / Dinner",
        "archetype": "vegetable_greens",
        "serving_unit": "1 cup leaves",
        "serving_weight_g": 30,
        "calories_per_100g": 22,
        "protein_g": 2.0,
        "carbs_g": 3.2,
        "fats_g": 0.5,
        "fiber_g": 2.1,
        "healthy_score": 98.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 125.0, "vitamin_c_mg": 48.0, "vitamin_b6_mg": 0.15,
            "calcium_mg": 70.0, "iron_mg": 2.8, "potassium_mg": 390.0,
            "magnesium_mg": 35.0, "sodium_mg": 15.0, "zinc_mg": 0.5
        }
    },
    {
        "name": "Gongura Pappu (Gongura Dal)",
        "region": "Andhra / Telangana",
        "diet": "Veg",
        "meal_type": "Lunch / Dinner",
        "archetype": "dal_curry",
        "serving_unit": "1 bowl",
        "serving_weight_g": 180,
        "calories_per_100g": 115,
        "protein_g": 6.5,
        "carbs_g": 15.5,
        "fats_g": 3.2,
        "fiber_g": 3.8,
        "healthy_score": 96.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 110.0, "vitamin_c_mg": 18.0, "vitamin_b6_mg": 0.18,
            "calcium_mg": 75.0, "iron_mg": 2.6, "potassium_mg": 340.0,
            "magnesium_mg": 42.0, "sodium_mg": 280.0, "zinc_mg": 1.1
        }
    },

    # --- Fresh Methi (Fenugreek Leaves) & Sarson (Mustard Greens) ---
    {
        "name": "Fresh Methi Leaves (Fenugreek)",
        "region": "India",
        "diet": "Veg",
        "meal_type": "Lunch / Dinner",
        "archetype": "vegetable_greens",
        "serving_unit": "1 cup raw leaves",
        "serving_weight_g": 35,
        "calories_per_100g": 49,
        "protein_g": 4.4,
        "carbs_g": 6.0,
        "fats_g": 0.9,
        "fiber_g": 3.9,
        "healthy_score": 99.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 150.0, "vitamin_c_mg": 52.0, "vitamin_b6_mg": 0.2,
            "calcium_mg": 395.0, "iron_mg": 1.9, "potassium_mg": 450.0,
            "magnesium_mg": 55.0, "sodium_mg": 20.0, "zinc_mg": 0.8
        }
    },
    {
        "name": "Fresh Mustard Greens (Sarson Ke Patte)",
        "region": "North India / Punjab",
        "diet": "Veg",
        "meal_type": "Lunch / Dinner",
        "archetype": "vegetable_greens",
        "serving_unit": "1 cup leaves",
        "serving_weight_g": 40,
        "calories_per_100g": 27,
        "protein_g": 2.9,
        "carbs_g": 4.7,
        "fats_g": 0.4,
        "fiber_g": 3.2,
        "healthy_score": 98.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 525.0, "vitamin_c_mg": 70.0, "vitamin_b6_mg": 0.18,
            "calcium_mg": 115.0, "iron_mg": 1.64, "potassium_mg": 384.0,
            "magnesium_mg": 32.0, "sodium_mg": 25.0, "zinc_mg": 0.4
        }
    },

    # --- Bathua & Malabar Spinach (Bachali Kura) ---
    {
        "name": "Bathua Leaves (Bathua Saag)",
        "region": "North India",
        "diet": "Veg",
        "meal_type": "Lunch / Dinner",
        "archetype": "vegetable_greens",
        "serving_unit": "1 cup leaves",
        "serving_weight_g": 35,
        "calories_per_100g": 43,
        "protein_g": 4.2,
        "carbs_g": 7.3,
        "fats_g": 0.8,
        "fiber_g": 4.0,
        "healthy_score": 99.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 580.0, "vitamin_c_mg": 35.0, "vitamin_b6_mg": 0.22,
            "calcium_mg": 280.0, "iron_mg": 4.2, "potassium_mg": 420.0,
            "magnesium_mg": 45.0, "sodium_mg": 30.0, "zinc_mg": 0.7
        }
    },
    {
        "name": "Malabar Spinach (Bachali Kura / Pui Saag)",
        "region": "South India / Bengal",
        "diet": "Veg",
        "meal_type": "Lunch / Dinner",
        "archetype": "vegetable_greens",
        "serving_unit": "1 cup leaves",
        "serving_weight_g": 35,
        "calories_per_100g": 19,
        "protein_g": 1.8,
        "carbs_g": 3.4,
        "fats_g": 0.3,
        "fiber_g": 2.1,
        "healthy_score": 98.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 400.0, "vitamin_c_mg": 102.0, "vitamin_b6_mg": 0.24,
            "calcium_mg": 109.0, "iron_mg": 1.2, "potassium_mg": 510.0,
            "magnesium_mg": 65.0, "sodium_mg": 24.0, "zinc_mg": 0.43
        }
    },
    {
        "name": "Bachali Kura Pappu (Malabar Spinach Dal)",
        "region": "Andhra / South India",
        "diet": "Veg",
        "meal_type": "Lunch / Dinner",
        "archetype": "dal_curry",
        "serving_unit": "1 bowl",
        "serving_weight_g": 180,
        "calories_per_100g": 110,
        "protein_g": 6.0,
        "carbs_g": 15.0,
        "fats_g": 2.8,
        "fiber_g": 3.4,
        "healthy_score": 96.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 120.0, "vitamin_c_mg": 15.0, "vitamin_b6_mg": 0.16,
            "calcium_mg": 70.0, "iron_mg": 2.1, "potassium_mg": 330.0,
            "magnesium_mg": 38.0, "sodium_mg": 250.0, "zinc_mg": 1.0
        }
    },

    # --- Fresh Herbs & Specialty Greens ---
    {
        "name": "Curry Leaves (Karivepaku)",
        "region": "South India",
        "diet": "Veg",
        "meal_type": "Herbs / Seasoning",
        "archetype": "vegetable_greens",
        "serving_unit": "1 sprig (approx 15 leaves)",
        "serving_weight_g": 5,
        "calories_per_100g": 108,
        "protein_g": 6.1,
        "carbs_g": 18.7,
        "fats_g": 1.0,
        "fiber_g": 6.4,
        "healthy_score": 99.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 420.0, "vitamin_c_mg": 4.0, "vitamin_b6_mg": 0.2,
            "calcium_mg": 830.0, "iron_mg": 0.93, "potassium_mg": 450.0,
            "magnesium_mg": 60.0, "sodium_mg": 10.0, "zinc_mg": 0.8
        }
    },
    {
        "name": "Fresh Coriander Leaves (Cilantro)",
        "region": "India / Global",
        "diet": "Veg",
        "meal_type": "Herbs / Seasoning",
        "archetype": "vegetable_greens",
        "serving_unit": "1 bunch / cup chopped",
        "serving_weight_g": 30,
        "calories_per_100g": 23,
        "protein_g": 2.1,
        "carbs_g": 3.7,
        "fats_g": 0.5,
        "fiber_g": 2.8,
        "healthy_score": 99.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 337.0, "vitamin_c_mg": 27.0, "vitamin_b6_mg": 0.15,
            "calcium_mg": 67.0, "iron_mg": 1.77, "potassium_mg": 521.0,
            "magnesium_mg": 26.0, "sodium_mg": 46.0, "zinc_mg": 0.5
        }
    },
    {
        "name": "Fresh Mint Leaves (Pudina)",
        "region": "India / Global",
        "diet": "Veg",
        "meal_type": "Herbs / Seasoning",
        "archetype": "vegetable_greens",
        "serving_unit": "1 cup leaves",
        "serving_weight_g": 25,
        "calories_per_100g": 44,
        "protein_g": 3.3,
        "carbs_g": 8.4,
        "fats_g": 0.7,
        "fiber_g": 6.8,
        "healthy_score": 99.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 212.0, "vitamin_c_mg": 31.8, "vitamin_b6_mg": 0.16,
            "calcium_mg": 243.0, "iron_mg": 5.08, "potassium_mg": 569.0,
            "magnesium_mg": 80.0, "sodium_mg": 31.0, "zinc_mg": 1.11
        }
    },
    {
        "name": "Kale (Raw Leaves)",
        "region": "Global",
        "diet": "Veg",
        "meal_type": "Salad / Smoothie",
        "archetype": "vegetable_greens",
        "serving_unit": "1 cup chopped",
        "serving_weight_g": 67,
        "calories_per_100g": 49,
        "protein_g": 4.3,
        "carbs_g": 8.8,
        "fats_g": 0.9,
        "fiber_g": 3.6,
        "healthy_score": 99.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 500.0, "vitamin_c_mg": 120.0, "vitamin_b6_mg": 0.27,
            "calcium_mg": 150.0, "iron_mg": 1.47, "potassium_mg": 491.0,
            "magnesium_mg": 47.0, "sodium_mg": 38.0, "zinc_mg": 0.56
        }
    },
    {
        "name": "Arugula / Rocket Leaves",
        "region": "Global / Mediterranean",
        "diet": "Veg",
        "meal_type": "Salad",
        "archetype": "vegetable_greens",
        "serving_unit": "1 cup raw",
        "serving_weight_g": 20,
        "calories_per_100g": 25,
        "protein_g": 2.6,
        "carbs_g": 3.7,
        "fats_g": 0.7,
        "fiber_g": 1.6,
        "healthy_score": 98.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 119.0, "vitamin_c_mg": 15.0, "vitamin_b6_mg": 0.07,
            "calcium_mg": 160.0, "iron_mg": 1.46, "potassium_mg": 369.0,
            "magnesium_mg": 47.0, "sodium_mg": 27.0, "zinc_mg": 0.47
        }
    },
    {
        "name": "Water Spinach (Kalmi Saag)",
        "region": "India / Asian",
        "diet": "Veg",
        "meal_type": "Lunch / Dinner",
        "archetype": "vegetable_greens",
        "serving_unit": "1 cup",
        "serving_weight_g": 30,
        "calories_per_100g": 19,
        "protein_g": 2.6,
        "carbs_g": 3.1,
        "fats_g": 0.2,
        "fiber_g": 2.1,
        "healthy_score": 98.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 315.0, "vitamin_c_mg": 55.0, "vitamin_b6_mg": 0.1,
            "calcium_mg": 77.0, "iron_mg": 1.67, "potassium_mg": 312.0,
            "magnesium_mg": 71.0, "sodium_mg": 113.0, "zinc_mg": 0.3
        }
    },

    # ==================== CANONICAL CURRIES & DALS ====================
    # --- Lentil Dals & Stews ---
    {
        "name": "Dal Fry",
        "region": "North / Pan-India",
        "diet": "Veg",
        "meal_type": "Lunch / Dinner",
        "archetype": "dal_curry",
        "serving_unit": "1 bowl (katori)",
        "serving_weight_g": 180,
        "calories_per_100g": 120,
        "protein_g": 5.5,
        "carbs_g": 16.0,
        "fats_g": 4.0,
        "fiber_g": 3.0,
        "healthy_score": 88.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 30.0, "vitamin_c_mg": 4.0, "vitamin_b6_mg": 0.18,
            "calcium_mg": 40.0, "iron_mg": 2.2, "potassium_mg": 260.0,
            "magnesium_mg": 35.0, "sodium_mg": 320.0, "zinc_mg": 1.1
        }
    },
    {
        "name": "Andhra Pappu (Tomato Pappu)",
        "region": "Andhra / Telangana",
        "diet": "Veg",
        "meal_type": "Lunch / Dinner",
        "archetype": "dal_curry",
        "serving_unit": "1 bowl",
        "serving_weight_g": 180,
        "calories_per_100g": 105,
        "protein_g": 5.2,
        "carbs_g": 15.0,
        "fats_g": 2.8,
        "fiber_g": 3.2,
        "healthy_score": 92.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 45.0, "vitamin_c_mg": 8.0, "vitamin_b6_mg": 0.16,
            "calcium_mg": 42.0, "iron_mg": 2.0, "potassium_mg": 280.0,
            "magnesium_mg": 32.0, "sodium_mg": 280.0, "zinc_mg": 1.0
        }
    },
    {
        "name": "Moong Dal Tadka",
        "region": "Pan-India",
        "diet": "Veg",
        "meal_type": "Lunch / Dinner",
        "archetype": "dal_curry",
        "serving_unit": "1 bowl",
        "serving_weight_g": 180,
        "calories_per_100g": 98,
        "protein_g": 5.8,
        "carbs_g": 14.2,
        "fats_g": 2.2,
        "fiber_g": 3.0,
        "healthy_score": 94.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 25.0, "vitamin_c_mg": 3.5, "vitamin_b6_mg": 0.15,
            "calcium_mg": 38.0, "iron_mg": 2.1, "potassium_mg": 270.0,
            "magnesium_mg": 38.0, "sodium_mg": 240.0, "zinc_mg": 1.1
        }
    },
    {
        "name": "Tomato Dal",
        "region": "South India",
        "diet": "Veg",
        "meal_type": "Lunch / Dinner",
        "archetype": "dal_curry",
        "serving_unit": "1 bowl",
        "serving_weight_g": 180,
        "calories_per_100g": 95,
        "protein_g": 4.8,
        "carbs_g": 14.5,
        "fats_g": 2.2,
        "fiber_g": 2.8,
        "healthy_score": 92.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 50.0, "vitamin_c_mg": 9.0, "vitamin_b6_mg": 0.16,
            "calcium_mg": 35.0, "iron_mg": 1.9, "potassium_mg": 290.0,
            "magnesium_mg": 30.0, "sodium_mg": 270.0, "zinc_mg": 0.95
        }
    },

    # --- Rasam & Kadhi ---
    {
        "name": "Tomato Rasam",
        "region": "South India",
        "diet": "Veg",
        "meal_type": "Lunch / Dinner",
        "archetype": "dal_curry",
        "serving_unit": "1 bowl",
        "serving_weight_g": 150,
        "calories_per_100g": 35,
        "protein_g": 1.2,
        "carbs_g": 5.5,
        "fats_g": 1.0,
        "fiber_g": 1.0,
        "healthy_score": 96.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 40.0, "vitamin_c_mg": 12.0, "vitamin_b6_mg": 0.1,
            "calcium_mg": 25.0, "iron_mg": 1.2, "potassium_mg": 180.0,
            "magnesium_mg": 18.0, "sodium_mg": 320.0, "zinc_mg": 0.5
        }
    },
    {
        "name": "Pepper Rasam (Miriyala Charu)",
        "region": "South India",
        "diet": "Veg",
        "meal_type": "Lunch / Dinner",
        "archetype": "dal_curry",
        "serving_unit": "1 bowl",
        "serving_weight_g": 150,
        "calories_per_100g": 30,
        "protein_g": 1.0,
        "carbs_g": 4.5,
        "fats_g": 0.8,
        "fiber_g": 0.8,
        "healthy_score": 97.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 20.0, "vitamin_c_mg": 8.0, "vitamin_b6_mg": 0.12,
            "calcium_mg": 30.0, "iron_mg": 1.5, "potassium_mg": 190.0,
            "magnesium_mg": 22.0, "sodium_mg": 290.0, "zinc_mg": 0.6
        }
    },
    {
        "name": "Punjabi Kadhi Pakora",
        "region": "Punjab / North India",
        "diet": "Veg",
        "meal_type": "Lunch / Dinner",
        "archetype": "dal_curry",
        "serving_unit": "1 bowl",
        "serving_weight_g": 180,
        "calories_per_100g": 125,
        "protein_g": 4.5,
        "carbs_g": 12.0,
        "fats_g": 6.8,
        "fiber_g": 1.8,
        "healthy_score": 82.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 25.0, "vitamin_c_mg": 2.5, "vitamin_b6_mg": 0.1,
            "calcium_mg": 95.0, "iron_mg": 1.2, "potassium_mg": 190.0,
            "magnesium_mg": 25.0, "sodium_mg": 340.0, "zinc_mg": 0.9
        }
    },
    {
        "name": "Gujarati Kadhi",
        "region": "Gujarat",
        "diet": "Veg",
        "meal_type": "Lunch / Dinner",
        "archetype": "dal_curry",
        "serving_unit": "1 bowl",
        "serving_weight_g": 150,
        "calories_per_100g": 85,
        "protein_g": 3.2,
        "carbs_g": 9.5,
        "fats_g": 3.8,
        "fiber_g": 0.6,
        "healthy_score": 85.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 20.0, "vitamin_c_mg": 2.0, "vitamin_b6_mg": 0.08,
            "calcium_mg": 80.0, "iron_mg": 0.8, "potassium_mg": 160.0,
            "magnesium_mg": 20.0, "sodium_mg": 280.0, "zinc_mg": 0.7
        }
    },

    # --- Vegetable & Paneer Curries ---
    {
        "name": "Aloo Gobi Curry",
        "region": "North / Pan-India",
        "diet": "Veg",
        "meal_type": "Lunch / Dinner",
        "archetype": "vegetable_cooked",
        "serving_unit": "1 bowl",
        "serving_weight_g": 180,
        "calories_per_100g": 110,
        "protein_g": 2.8,
        "carbs_g": 15.0,
        "fats_g": 4.5,
        "fiber_g": 2.6,
        "healthy_score": 88.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 20.0, "vitamin_c_mg": 28.0, "vitamin_b6_mg": 0.22,
            "calcium_mg": 30.0, "iron_mg": 1.2, "potassium_mg": 310.0,
            "magnesium_mg": 24.0, "sodium_mg": 310.0, "zinc_mg": 0.6
        }
    },
    {
        "name": "Paneer Tikka Masala",
        "region": "North / Pan-India",
        "diet": "Veg",
        "meal_type": "Lunch / Dinner",
        "archetype": "dal_curry",
        "serving_unit": "1 bowl",
        "serving_weight_g": 180,
        "calories_per_100g": 165,
        "protein_g": 8.5,
        "carbs_g": 9.5,
        "fats_g": 10.5,
        "fiber_g": 1.8,
        "healthy_score": 80.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 65.0, "vitamin_c_mg": 12.0, "vitamin_b6_mg": 0.18,
            "calcium_mg": 190.0, "iron_mg": 1.4, "potassium_mg": 240.0,
            "magnesium_mg": 28.0, "sodium_mg": 420.0, "zinc_mg": 1.5
        }
    },
    {
        "name": "Paneer Bhurji",
        "region": "North / Pan-India",
        "diet": "Veg",
        "meal_type": "Breakfast / Lunch",
        "archetype": "vegetable_cooked",
        "serving_unit": "1 bowl",
        "serving_weight_g": 150,
        "calories_per_100g": 180,
        "protein_g": 11.0,
        "carbs_g": 6.5,
        "fats_g": 12.5,
        "fiber_g": 1.2,
        "healthy_score": 85.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 70.0, "vitamin_c_mg": 14.0, "vitamin_b6_mg": 0.15,
            "calcium_mg": 210.0, "iron_mg": 1.3, "potassium_mg": 210.0,
            "magnesium_mg": 25.0, "sodium_mg": 380.0, "zinc_mg": 1.6
        }
    },
    {
        "name": "South Indian Kootu (Vegetable Kootu)",
        "region": "South India",
        "diet": "Veg",
        "meal_type": "Lunch / Dinner",
        "archetype": "dal_curry",
        "serving_unit": "1 bowl",
        "serving_weight_g": 180,
        "calories_per_100g": 95,
        "protein_g": 4.5,
        "carbs_g": 12.5,
        "fats_g": 3.0,
        "fiber_g": 3.0,
        "healthy_score": 94.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 60.0, "vitamin_c_mg": 10.0, "vitamin_b6_mg": 0.14,
            "calcium_mg": 45.0, "iron_mg": 1.6, "potassium_mg": 260.0,
            "magnesium_mg": 30.0, "sodium_mg": 260.0, "zinc_mg": 0.8
        }
    },
    {
        "name": "Avial (Mixed Veg Coconut Curry)",
        "region": "Kerala / South India",
        "diet": "Veg",
        "meal_type": "Lunch / Dinner",
        "archetype": "vegetable_cooked",
        "serving_unit": "1 bowl",
        "serving_weight_g": 180,
        "calories_per_100g": 110,
        "protein_g": 2.5,
        "carbs_g": 11.0,
        "fats_g": 6.5,
        "fiber_g": 3.5,
        "healthy_score": 93.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 80.0, "vitamin_c_mg": 12.0, "vitamin_b6_mg": 0.15,
            "calcium_mg": 40.0, "iron_mg": 1.2, "potassium_mg": 280.0,
            "magnesium_mg": 32.0, "sodium_mg": 240.0, "zinc_mg": 0.7
        }
    },
    {
        "name": "Soya Chunks Curry",
        "region": "Pan-India",
        "diet": "Veg",
        "meal_type": "Lunch / Dinner",
        "archetype": "dal_curry",
        "serving_unit": "1 bowl",
        "serving_weight_g": 180,
        "calories_per_100g": 120,
        "protein_g": 12.5,
        "carbs_g": 10.0,
        "fats_g": 3.5,
        "fiber_g": 3.8,
        "healthy_score": 92.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 30.0, "vitamin_c_mg": 5.0, "vitamin_b6_mg": 0.2,
            "calcium_mg": 90.0, "iron_mg": 3.5, "potassium_mg": 380.0,
            "magnesium_mg": 55.0, "sodium_mg": 310.0, "zinc_mg": 1.8
        }
    },
    {
        "name": "Mushroom Matar Masala",
        "region": "North / Pan-India",
        "diet": "Veg",
        "meal_type": "Lunch / Dinner",
        "archetype": "dal_curry",
        "serving_unit": "1 bowl",
        "serving_weight_g": 180,
        "calories_per_100g": 95,
        "protein_g": 4.5,
        "carbs_g": 10.5,
        "fats_g": 4.0,
        "fiber_g": 2.8,
        "healthy_score": 92.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 25.0, "vitamin_c_mg": 16.0, "vitamin_b6_mg": 0.15,
            "calcium_mg": 30.0, "iron_mg": 1.4, "potassium_mg": 290.0,
            "magnesium_mg": 25.0, "sodium_mg": 300.0, "zinc_mg": 0.9
        }
    },
    {
        "name": "Methi Malai Matar",
        "region": "North India",
        "diet": "Veg",
        "meal_type": "Lunch / Dinner",
        "archetype": "dal_curry",
        "serving_unit": "1 bowl",
        "serving_weight_g": 180,
        "calories_per_100g": 160,
        "protein_g": 5.0,
        "carbs_g": 12.0,
        "fats_g": 10.5,
        "fiber_g": 3.0,
        "healthy_score": 82.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 70.0, "vitamin_c_mg": 18.0, "vitamin_b6_mg": 0.16,
            "calcium_mg": 85.0, "iron_mg": 1.5, "potassium_mg": 280.0,
            "magnesium_mg": 30.0, "sodium_mg": 320.0, "zinc_mg": 0.95
        }
    },

    # --- Non-Vegetarian Curries ---
    {
        "name": "Chettinad Chicken Curry",
        "region": "Tamil Nadu / South India",
        "diet": "Non-Veg",
        "meal_type": "Lunch / Dinner",
        "archetype": "curry_meat",
        "serving_unit": "1 bowl",
        "serving_weight_g": 200,
        "calories_per_100g": 175,
        "protein_g": 15.0,
        "carbs_g": 5.0,
        "fats_g": 10.5,
        "fiber_g": 1.2,
        "healthy_score": 85.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 35.0, "vitamin_c_mg": 6.0, "vitamin_b6_mg": 0.38,
            "calcium_mg": 35.0, "iron_mg": 1.8, "potassium_mg": 320.0,
            "magnesium_mg": 32.0, "sodium_mg": 410.0, "zinc_mg": 2.0
        }
    },
    {
        "name": "Goan Fish Curry",
        "region": "Goa / Coastal",
        "diet": "Non-Veg",
        "meal_type": "Lunch / Dinner",
        "archetype": "curry_fish",
        "serving_unit": "1 bowl",
        "serving_weight_g": 200,
        "calories_per_100g": 145,
        "protein_g": 13.5,
        "carbs_g": 4.5,
        "fats_g": 8.0,
        "fiber_g": 1.0,
        "healthy_score": 90.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 45.0, "vitamin_c_mg": 8.0, "vitamin_b6_mg": 0.32,
            "calcium_mg": 40.0, "iron_mg": 1.5, "potassium_mg": 340.0,
            "magnesium_mg": 35.0, "sodium_mg": 380.0, "zinc_mg": 1.4
        }
    },
    {
        "name": "Kerala Fish Curry (Meen Curry)",
        "region": "Kerala",
        "diet": "Non-Veg",
        "meal_type": "Lunch / Dinner",
        "archetype": "curry_fish",
        "serving_unit": "1 bowl",
        "serving_weight_g": 200,
        "calories_per_100g": 135,
        "protein_g": 14.0,
        "carbs_g": 3.8,
        "fats_g": 7.0,
        "fiber_g": 0.8,
        "healthy_score": 92.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 40.0, "vitamin_c_mg": 7.0, "vitamin_b6_mg": 0.3,
            "calcium_mg": 38.0, "iron_mg": 1.4, "potassium_mg": 350.0,
            "magnesium_mg": 34.0, "sodium_mg": 360.0, "zinc_mg": 1.3
        }
    },
    {
        "name": "Prawn Masala",
        "region": "Coastal / Pan-India",
        "diet": "Non-Veg",
        "meal_type": "Lunch / Dinner",
        "archetype": "curry_fish",
        "serving_unit": "1 bowl",
        "serving_weight_g": 180,
        "calories_per_100g": 150,
        "protein_g": 16.0,
        "carbs_g": 6.0,
        "fats_g": 7.0,
        "fiber_g": 1.2,
        "healthy_score": 88.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 40.0, "vitamin_c_mg": 8.0, "vitamin_b6_mg": 0.28,
            "calcium_mg": 70.0, "iron_mg": 2.2, "potassium_mg": 310.0,
            "magnesium_mg": 38.0, "sodium_mg": 420.0, "zinc_mg": 2.2
        }
    },
    {
        "name": "Chicken Korma",
        "region": "North India / Mughlai",
        "diet": "Non-Veg",
        "meal_type": "Lunch / Dinner",
        "archetype": "curry_meat",
        "serving_unit": "1 bowl",
        "serving_weight_g": 200,
        "calories_per_100g": 185,
        "protein_g": 14.0,
        "carbs_g": 6.5,
        "fats_g": 11.5,
        "fiber_g": 1.0,
        "healthy_score": 80.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 30.0, "vitamin_c_mg": 3.0, "vitamin_b6_mg": 0.35,
            "calcium_mg": 45.0, "iron_mg": 1.6, "potassium_mg": 280.0,
            "magnesium_mg": 28.0, "sodium_mg": 410.0, "zinc_mg": 1.8
        }
    },
    {
        "name": "Egg Bhurji (Scrambled Eggs Curry)",
        "region": "Pan-India",
        "diet": "Non-Veg",
        "meal_type": "Breakfast / Dinner",
        "archetype": "vegetable_cooked",
        "serving_unit": "1 bowl",
        "serving_weight_g": 120,
        "calories_per_100g": 155,
        "protein_g": 10.5,
        "carbs_g": 4.5,
        "fats_g": 10.5,
        "fiber_g": 0.8,
        "healthy_score": 86.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 130.0, "vitamin_c_mg": 8.0, "vitamin_b6_mg": 0.15,
            "calcium_mg": 55.0, "iron_mg": 1.6, "potassium_mg": 180.0,
            "magnesium_mg": 15.0, "sodium_mg": 360.0, "zinc_mg": 1.2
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
    print("Adding comprehensive curries, dals & leafy greens...")
    update_db('assets/food_nutrition_db.json', CURRIES_AND_LEAFY)
    update_db('assets/food_data/india.json', CURRIES_AND_LEAFY)
    update_db('assets/food_data/usa.json', CURRIES_AND_LEAFY)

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
