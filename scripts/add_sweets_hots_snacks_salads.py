#!/usr/bin/env python3
"""
Adds comprehensive suite of Sweets, Hots/Namkeen, Street Snacks/Chaats,
and Mixed Fruit Salads/Custards into assets/food_nutrition_db.json,
assets/food_data/india.json, and assets/food_data/usa.json.
Standardized on ICMR-NIN & USDA nutritional references.
"""

import json
import os

SWEETS_HOTS_SNACKS_SALADS = [
    # ==================== FRUIT SALADS & CUSTARDS ====================
    {
        "name": "Fruit Custard",
        "region": "Pan-India",
        "diet": "Veg",
        "meal_type": "Dessert / Snack",
        "archetype": "sweet",
        "serving_unit": "1 bowl",
        "serving_weight_g": 180,
        "calories_per_100g": 115,
        "protein_g": 2.8,
        "carbs_g": 21.0,
        "fats_g": 2.2,
        "fiber_g": 1.4,
        "healthy_score": 85.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 45.0, "vitamin_c_mg": 18.0, "vitamin_b6_mg": 0.08,
            "calcium_mg": 95.0, "iron_mg": 0.4, "potassium_mg": 240.0,
            "magnesium_mg": 18.0, "sodium_mg": 55.0, "zinc_mg": 0.35
        }
    },
    {
        "name": "Fruit Cream (Cream Fruit Salad)",
        "region": "North India",
        "diet": "Veg",
        "meal_type": "Dessert / Snack",
        "archetype": "sweet",
        "serving_unit": "1 bowl",
        "serving_weight_g": 180,
        "calories_per_100g": 165,
        "protein_g": 2.2,
        "carbs_g": 22.0,
        "fats_g": 8.0,
        "fiber_g": 1.5,
        "healthy_score": 78.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 65.0, "vitamin_c_mg": 20.0, "vitamin_b6_mg": 0.09,
            "calcium_mg": 75.0, "iron_mg": 0.45, "potassium_mg": 220.0,
            "magnesium_mg": 16.0, "sodium_mg": 40.0, "zinc_mg": 0.3
        }
    },
    {
        "name": "Sprouts Fruit Salad",
        "region": "Pan-India",
        "diet": "Veg",
        "meal_type": "Breakfast / Snack",
        "archetype": "salad",
        "serving_unit": "1 bowl",
        "serving_weight_g": 180,
        "calories_per_100g": 72,
        "protein_g": 4.5,
        "carbs_g": 13.5,
        "fats_g": 0.6,
        "fiber_g": 3.8,
        "healthy_score": 98.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 40.0, "vitamin_c_mg": 35.0, "vitamin_b6_mg": 0.18,
            "calcium_mg": 45.0, "iron_mg": 1.8, "potassium_mg": 310.0,
            "magnesium_mg": 38.0, "sodium_mg": 15.0, "zinc_mg": 0.9
        }
    },

    # ==================== SWEETS & MITHAI ====================
    {
        "name": "Rasmalai",
        "region": "Bengal / Pan-India",
        "diet": "Veg",
        "meal_type": "Dessert",
        "archetype": "sweet",
        "serving_unit": "2 pieces with rabdi milk",
        "serving_weight_g": 130,
        "calories_per_100g": 180,
        "protein_g": 6.0,
        "carbs_g": 22.0,
        "fats_g": 7.8,
        "fiber_g": 0.2,
        "healthy_score": 75.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 45.0, "vitamin_c_mg": 1.2, "vitamin_b6_mg": 0.06,
            "calcium_mg": 160.0, "iron_mg": 0.4, "potassium_mg": 180.0,
            "magnesium_mg": 18.0, "sodium_mg": 65.0, "zinc_mg": 0.7
        }
    },
    {
        "name": "Gajar Ka Halwa (Carrot Halwa)",
        "region": "North / Pan-India",
        "diet": "Veg",
        "meal_type": "Dessert",
        "archetype": "sweet",
        "serving_unit": "1 bowl",
        "serving_weight_g": 120,
        "calories_per_100g": 240,
        "protein_g": 4.5,
        "carbs_g": 32.0,
        "fats_g": 11.0,
        "fiber_g": 2.2,
        "healthy_score": 72.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 420.0, "vitamin_c_mg": 4.0, "vitamin_b6_mg": 0.1,
            "calcium_mg": 95.0, "iron_mg": 0.8, "potassium_mg": 260.0,
            "magnesium_mg": 22.0, "sodium_mg": 70.0, "zinc_mg": 0.6
        }
    },
    {
        "name": "Motichoor Ladoo",
        "region": "Pan-India",
        "diet": "Veg",
        "meal_type": "Dessert / Snack",
        "archetype": "sweet",
        "serving_unit": "1 piece",
        "serving_weight_g": 45,
        "calories_per_100g": 410,
        "protein_g": 5.0,
        "carbs_g": 62.0,
        "fats_g": 16.5,
        "fiber_g": 1.8,
        "healthy_score": 55.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 25.0, "vitamin_c_mg": 0.0, "vitamin_b6_mg": 0.08,
            "calcium_mg": 35.0, "iron_mg": 1.2, "potassium_mg": 110.0,
            "magnesium_mg": 28.0, "sodium_mg": 30.0, "zinc_mg": 0.7
        }
    },
    {
        "name": "Soan Papdi",
        "region": "North / Pan-India",
        "diet": "Veg",
        "meal_type": "Dessert / Snack",
        "archetype": "sweet",
        "serving_unit": "1 piece",
        "serving_weight_g": 35,
        "calories_per_100g": 490,
        "protein_g": 6.5,
        "carbs_g": 66.0,
        "fats_g": 22.5,
        "fiber_g": 2.0,
        "healthy_score": 50.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 20.0, "vitamin_c_mg": 0.0, "vitamin_b6_mg": 0.06,
            "calcium_mg": 40.0, "iron_mg": 1.4, "potassium_mg": 130.0,
            "magnesium_mg": 30.0, "sodium_mg": 25.0, "zinc_mg": 0.8
        }
    },
    {
        "name": "Rice Kheer (Chawal Ki Kheer)",
        "region": "Pan-India",
        "diet": "Veg",
        "meal_type": "Dessert",
        "archetype": "sweet",
        "serving_unit": "1 bowl",
        "serving_weight_g": 150,
        "calories_per_100g": 145,
        "protein_g": 3.8,
        "carbs_g": 24.0,
        "fats_g": 4.2,
        "fiber_g": 0.4,
        "healthy_score": 76.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 35.0, "vitamin_c_mg": 0.8, "vitamin_b6_mg": 0.06,
            "calcium_mg": 110.0, "iron_mg": 0.4, "potassium_mg": 170.0,
            "magnesium_mg": 18.0, "sodium_mg": 50.0, "zinc_mg": 0.5
        }
    },
    {
        "name": "Semiya Payasam (Vermicelli Kheer)",
        "region": "South India",
        "diet": "Veg",
        "meal_type": "Dessert",
        "archetype": "sweet",
        "serving_unit": "1 bowl",
        "serving_weight_g": 150,
        "calories_per_100g": 155,
        "protein_g": 3.6,
        "carbs_g": 26.0,
        "fats_g": 4.5,
        "fiber_g": 0.6,
        "healthy_score": 75.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 30.0, "vitamin_c_mg": 0.5, "vitamin_b6_mg": 0.05,
            "calcium_mg": 105.0, "iron_mg": 0.5, "potassium_mg": 160.0,
            "magnesium_mg": 16.0, "sodium_mg": 45.0, "zinc_mg": 0.5
        }
    },
    {
        "name": "Malai Kulfi",
        "region": "Pan-India",
        "diet": "Veg",
        "meal_type": "Dessert",
        "archetype": "sweet",
        "serving_unit": "1 stick / kulfi",
        "serving_weight_g": 80,
        "calories_per_100g": 215,
        "protein_g": 5.2,
        "carbs_g": 25.0,
        "fats_g": 10.8,
        "fiber_g": 0.2,
        "healthy_score": 68.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 55.0, "vitamin_c_mg": 1.0, "vitamin_b6_mg": 0.08,
            "calcium_mg": 180.0, "iron_mg": 0.5, "potassium_mg": 210.0,
            "magnesium_mg": 22.0, "sodium_mg": 70.0, "zinc_mg": 0.8
        }
    },
    {
        "name": "Rabdi (Rich Condensed Milk)",
        "region": "North India",
        "diet": "Veg",
        "meal_type": "Dessert",
        "archetype": "sweet",
        "serving_unit": "1 small bowl (2 tbsp)",
        "serving_weight_g": 60,
        "calories_per_100g": 280,
        "protein_g": 7.5,
        "carbs_g": 30.0,
        "fats_g": 14.5,
        "fiber_g": 0.0,
        "healthy_score": 65.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 75.0, "vitamin_c_mg": 1.5, "vitamin_b6_mg": 0.1,
            "calcium_mg": 240.0, "iron_mg": 0.5, "potassium_mg": 280.0,
            "magnesium_mg": 28.0, "sodium_mg": 95.0, "zinc_mg": 1.1
        }
    },
    {
        "name": "Modak (Ukadiche Modak)",
        "region": "Maharashtra",
        "diet": "Veg",
        "meal_type": "Dessert / Snack",
        "archetype": "sweet",
        "serving_unit": "2 pieces",
        "serving_weight_g": 80,
        "calories_per_100g": 220,
        "protein_g": 3.2,
        "carbs_g": 38.0,
        "fats_g": 6.5,
        "fiber_g": 2.4,
        "healthy_score": 78.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 10.0, "vitamin_c_mg": 1.2, "vitamin_b6_mg": 0.08,
            "calcium_mg": 35.0, "iron_mg": 1.6, "potassium_mg": 170.0,
            "magnesium_mg": 25.0, "sodium_mg": 40.0, "zinc_mg": 0.7
        }
    },
    {
        "name": "Vanilla Ice Cream Scoop",
        "region": "Global",
        "diet": "Veg",
        "meal_type": "Dessert",
        "archetype": "sweet",
        "serving_unit": "1 scoop",
        "serving_weight_g": 72,
        "calories_per_100g": 207,
        "protein_g": 3.5,
        "carbs_g": 24.0,
        "fats_g": 11.0,
        "fiber_g": 0.7,
        "healthy_score": 65.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 80.0, "vitamin_c_mg": 0.6, "vitamin_b6_mg": 0.05,
            "calcium_mg": 128.0, "iron_mg": 0.2, "potassium_mg": 199.0,
            "magnesium_mg": 14.0, "sodium_mg": 80.0, "zinc_mg": 0.5
        }
    },
    {
        "name": "Chocolate Brownie",
        "region": "Global",
        "diet": "Veg",
        "meal_type": "Dessert / Snack",
        "archetype": "sweet",
        "serving_unit": "1 piece",
        "serving_weight_g": 60,
        "calories_per_100g": 405,
        "protein_g": 5.0,
        "carbs_g": 52.0,
        "fats_g": 20.0,
        "fiber_g": 2.8,
        "healthy_score": 52.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 30.0, "vitamin_c_mg": 0.0, "vitamin_b6_mg": 0.06,
            "calcium_mg": 45.0, "iron_mg": 2.2, "potassium_mg": 190.0,
            "magnesium_mg": 45.0, "sodium_mg": 180.0, "zinc_mg": 1.0
        }
    },

    # ==================== HOTS / NAMKEEN (SAVORIES) ====================
    {
        "name": "Madras Mixture (Spicy Mixture)",
        "region": "South India",
        "diet": "Veg",
        "meal_type": "Snack",
        "archetype": "snack",
        "serving_unit": "1 bowl / handful",
        "serving_weight_g": 50,
        "calories_per_100g": 535,
        "protein_g": 12.0,
        "carbs_g": 48.0,
        "fats_g": 33.0,
        "fiber_g": 5.2,
        "healthy_score": 54.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 20.0, "vitamin_c_mg": 1.5, "vitamin_b6_mg": 0.15,
            "calcium_mg": 65.0, "iron_mg": 3.2, "potassium_mg": 310.0,
            "magnesium_mg": 52.0, "sodium_mg": 620.0, "zinc_mg": 1.6
        }
    },
    {
        "name": "Ribbon Pakoda (Ribbon Murukku)",
        "region": "South India",
        "diet": "Veg",
        "meal_type": "Snack",
        "archetype": "snack",
        "serving_unit": "1 bowl (approx 4-5 strips)",
        "serving_weight_g": 50,
        "calories_per_100g": 515,
        "protein_g": 8.5,
        "carbs_g": 54.0,
        "fats_g": 29.5,
        "fiber_g": 3.8,
        "healthy_score": 56.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 15.0, "vitamin_c_mg": 0.8, "vitamin_b6_mg": 0.1,
            "calcium_mg": 48.0, "iron_mg": 2.5, "potassium_mg": 220.0,
            "magnesium_mg": 38.0, "sodium_mg": 540.0, "zinc_mg": 1.2
        }
    },
    {
        "name": "Chekkalu (Thattai / Rice Crackers)",
        "region": "Andhra / Tamil Nadu",
        "diet": "Veg",
        "meal_type": "Snack",
        "archetype": "snack",
        "serving_unit": "3 pieces",
        "serving_weight_g": 45,
        "calories_per_100g": 495,
        "protein_g": 7.5,
        "carbs_g": 58.0,
        "fats_g": 26.0,
        "fiber_g": 3.2,
        "healthy_score": 58.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 10.0, "vitamin_c_mg": 1.0, "vitamin_b6_mg": 0.1,
            "calcium_mg": 42.0, "iron_mg": 2.0, "potassium_mg": 190.0,
            "magnesium_mg": 32.0, "sodium_mg": 490.0, "zinc_mg": 1.1
        }
    },
    {
        "name": "Kara Boondi (Spicy Boondi)",
        "region": "South / Pan-India",
        "diet": "Veg",
        "meal_type": "Snack",
        "archetype": "snack",
        "serving_unit": "1 bowl",
        "serving_weight_g": 50,
        "calories_per_100g": 540,
        "protein_g": 11.5,
        "carbs_g": 46.0,
        "fats_g": 35.0,
        "fiber_g": 4.5,
        "healthy_score": 53.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 25.0, "vitamin_c_mg": 1.2, "vitamin_b6_mg": 0.14,
            "calcium_mg": 55.0, "iron_mg": 2.8, "potassium_mg": 280.0,
            "magnesium_mg": 45.0, "sodium_mg": 680.0, "zinc_mg": 1.4
        }
    },
    {
        "name": "Potato Chips (Salted / Masala)",
        "region": "Global / India",
        "diet": "Veg",
        "meal_type": "Snack",
        "archetype": "snack",
        "serving_unit": "1 bag / bowl",
        "serving_weight_g": 50,
        "calories_per_100g": 536,
        "protein_g": 7.0,
        "carbs_g": 53.0,
        "fats_g": 34.0,
        "fiber_g": 4.4,
        "healthy_score": 52.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 0.0, "vitamin_c_mg": 15.0, "vitamin_b6_mg": 0.45,
            "calcium_mg": 24.0, "iron_mg": 1.63, "potassium_mg": 1275.0,
            "magnesium_mg": 65.0, "sodium_mg": 525.0, "zinc_mg": 1.1
        }
    },
    {
        "name": "Masala Peanuts (Spicy Fried Peanuts)",
        "region": "South / Pan-India",
        "diet": "Veg",
        "meal_type": "Snack",
        "archetype": "snack",
        "serving_unit": "1 small bowl (handful)",
        "serving_weight_g": 40,
        "calories_per_100g": 585,
        "protein_g": 22.0,
        "carbs_g": 22.0,
        "fats_g": 45.0,
        "fiber_g": 7.5,
        "healthy_score": 68.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 15.0, "vitamin_c_mg": 2.0, "vitamin_b6_mg": 0.28,
            "calcium_mg": 85.0, "iron_mg": 3.8, "potassium_mg": 620.0,
            "magnesium_mg": 140.0, "sodium_mg": 580.0, "zinc_mg": 3.0
        }
    },
    {
        "name": "Poha Chivda (Roasted Beaten Rice Mixture)",
        "region": "Maharashtra / Gujarat",
        "diet": "Veg",
        "meal_type": "Snack",
        "archetype": "snack",
        "serving_unit": "1 bowl",
        "serving_weight_g": 50,
        "calories_per_100g": 440,
        "protein_g": 8.0,
        "carbs_g": 68.0,
        "fats_g": 16.0,
        "fiber_g": 4.2,
        "healthy_score": 74.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 10.0, "vitamin_c_mg": 1.0, "vitamin_b6_mg": 0.15,
            "calcium_mg": 45.0, "iron_mg": 4.5, "potassium_mg": 210.0,
            "magnesium_mg": 42.0, "sodium_mg": 420.0, "zinc_mg": 1.2
        }
    },
    {
        "name": "Bhakarwadi",
        "region": "Maharashtra / Gujarat",
        "diet": "Veg",
        "meal_type": "Snack",
        "archetype": "snack",
        "serving_unit": "4 pieces",
        "serving_weight_g": 50,
        "calories_per_100g": 490,
        "protein_g": 9.5,
        "carbs_g": 52.0,
        "fats_g": 28.0,
        "fiber_g": 4.8,
        "healthy_score": 60.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 15.0, "vitamin_c_mg": 1.2, "vitamin_b6_mg": 0.12,
            "calcium_mg": 75.0, "iron_mg": 2.8, "potassium_mg": 240.0,
            "magnesium_mg": 48.0, "sodium_mg": 560.0, "zinc_mg": 1.3
        }
    },
    {
        "name": "Namak Para (Crispy Salted Diamonds)",
        "region": "North India",
        "diet": "Veg",
        "meal_type": "Snack",
        "archetype": "snack",
        "serving_unit": "1 bowl",
        "serving_weight_g": 50,
        "calories_per_100g": 510,
        "protein_g": 8.0,
        "carbs_g": 56.0,
        "fats_g": 29.0,
        "fiber_g": 2.2,
        "healthy_score": 55.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 0.0, "vitamin_c_mg": 0.0, "vitamin_b6_mg": 0.06,
            "calcium_mg": 25.0, "iron_mg": 1.8, "potassium_mg": 110.0,
            "magnesium_mg": 22.0, "sodium_mg": 520.0, "zinc_mg": 0.8
        }
    },

    # ==================== STREET SNACKS & CHAAT ====================
    {
        "name": "Sev Puri",
        "region": "Mumbai / Maharashtra",
        "diet": "Veg",
        "meal_type": "Snack",
        "archetype": "snack",
        "serving_unit": "1 plate (6 puris)",
        "serving_weight_g": 160,
        "calories_per_100g": 195,
        "protein_g": 4.5,
        "carbs_g": 26.0,
        "fats_g": 8.5,
        "fiber_g": 2.5,
        "healthy_score": 75.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 35.0, "vitamin_c_mg": 12.0, "vitamin_b6_mg": 0.14,
            "calcium_mg": 45.0, "iron_mg": 1.6, "potassium_mg": 210.0,
            "magnesium_mg": 25.0, "sodium_mg": 480.0, "zinc_mg": 0.8
        }
    },
    {
        "name": "Aloo Tikki Chaat",
        "region": "North / Pan-India",
        "diet": "Veg",
        "meal_type": "Snack",
        "archetype": "snack",
        "serving_unit": "1 plate (2 tikkis with curd & chole)",
        "serving_weight_g": 220,
        "calories_per_100g": 165,
        "protein_g": 4.8,
        "carbs_g": 24.0,
        "fats_g": 6.0,
        "fiber_g": 2.8,
        "healthy_score": 78.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 40.0, "vitamin_c_mg": 15.0, "vitamin_b6_mg": 0.2,
            "calcium_mg": 70.0, "iron_mg": 1.8, "potassium_mg": 280.0,
            "magnesium_mg": 32.0, "sodium_mg": 520.0, "zinc_mg": 0.9
        }
    },
    {
        "name": "Dahi Vada / Dahi Bhalla",
        "region": "Pan-India",
        "diet": "Veg",
        "meal_type": "Snack",
        "archetype": "snack",
        "serving_unit": "1 plate (2 vadas with curd)",
        "serving_weight_g": 180,
        "calories_per_100g": 140,
        "protein_g": 5.5,
        "carbs_g": 16.5,
        "fats_g": 6.2,
        "fiber_g": 1.8,
        "healthy_score": 82.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 45.0, "vitamin_c_mg": 4.0, "vitamin_b6_mg": 0.12,
            "calcium_mg": 120.0, "iron_mg": 1.4, "potassium_mg": 230.0,
            "magnesium_mg": 30.0, "sodium_mg": 390.0, "zinc_mg": 0.95
        }
    },
    {
        "name": "Mysore Bonda",
        "region": "South India",
        "diet": "Veg",
        "meal_type": "Breakfast / Snack",
        "archetype": "snack",
        "serving_unit": "3 bondas with chutney",
        "serving_weight_g": 120,
        "calories_per_100g": 275,
        "protein_g": 6.0,
        "carbs_g": 34.0,
        "fats_g": 13.0,
        "fiber_g": 1.8,
        "healthy_score": 68.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 15.0, "vitamin_c_mg": 2.5, "vitamin_b6_mg": 0.1,
            "calcium_mg": 55.0, "iron_mg": 1.6, "potassium_mg": 180.0,
            "magnesium_mg": 24.0, "sodium_mg": 380.0, "zinc_mg": 0.8
        }
    },
    {
        "name": "Punugulu (Crispy Andhra Street Snack)",
        "region": "Andhra / Telangana",
        "diet": "Veg",
        "meal_type": "Snack",
        "archetype": "snack",
        "serving_unit": "1 plate (8-10 pieces with allam chutney)",
        "serving_weight_g": 130,
        "calories_per_100g": 260,
        "protein_g": 5.2,
        "carbs_g": 35.0,
        "fats_g": 11.5,
        "fiber_g": 1.5,
        "healthy_score": 70.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 10.0, "vitamin_c_mg": 3.0, "vitamin_b6_mg": 0.08,
            "calcium_mg": 40.0, "iron_mg": 1.4, "potassium_mg": 160.0,
            "magnesium_mg": 20.0, "sodium_mg": 360.0, "zinc_mg": 0.75
        }
    },
    {
        "name": "Veg Puff (Curry Puff)",
        "region": "Pan-India / Bakery",
        "diet": "Veg",
        "meal_type": "Snack",
        "archetype": "snack",
        "serving_unit": "1 piece",
        "serving_weight_g": 110,
        "calories_per_100g": 295,
        "protein_g": 5.5,
        "carbs_g": 32.0,
        "fats_g": 16.5,
        "fiber_g": 2.5,
        "healthy_score": 62.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 35.0, "vitamin_c_mg": 6.0, "vitamin_b6_mg": 0.15,
            "calcium_mg": 35.0, "iron_mg": 1.8, "potassium_mg": 190.0,
            "magnesium_mg": 22.0, "sodium_mg": 420.0, "zinc_mg": 0.9
        }
    },
    {
        "name": "Egg Puff",
        "region": "South India / Bakery",
        "diet": "Non-Veg",
        "meal_type": "Snack",
        "archetype": "snack",
        "serving_unit": "1 piece",
        "serving_weight_g": 120,
        "calories_per_100g": 310,
        "protein_g": 8.5,
        "carbs_g": 28.0,
        "fats_g": 18.5,
        "fiber_g": 1.5,
        "healthy_score": 65.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 75.0, "vitamin_c_mg": 2.5, "vitamin_b6_mg": 0.14,
            "calcium_mg": 45.0, "iron_mg": 1.9, "potassium_mg": 170.0,
            "magnesium_mg": 20.0, "sodium_mg": 440.0, "zinc_mg": 1.1
        }
    },
    {
        "name": "Veg Momos (Steamed Dumplings)",
        "region": "North-East / Pan-India",
        "diet": "Veg",
        "meal_type": "Snack",
        "archetype": "snack",
        "serving_unit": "1 plate (6 pieces with spicy sauce)",
        "serving_weight_g": 150,
        "calories_per_100g": 145,
        "protein_g": 4.8,
        "carbs_g": 26.0,
        "fats_g": 2.5,
        "fiber_g": 2.0,
        "healthy_score": 86.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 30.0, "vitamin_c_mg": 12.0, "vitamin_b6_mg": 0.12,
            "calcium_mg": 35.0, "iron_mg": 1.3, "potassium_mg": 180.0,
            "magnesium_mg": 20.0, "sodium_mg": 380.0, "zinc_mg": 0.7
        }
    },
    {
        "name": "French Fries (Crispy Potato Fries)",
        "region": "Global",
        "diet": "Veg",
        "meal_type": "Snack",
        "archetype": "snack",
        "serving_unit": "1 medium pack / serving",
        "serving_weight_g": 117,
        "calories_per_100g": 312,
        "protein_g": 3.4,
        "carbs_g": 41.0,
        "fats_g": 15.0,
        "fiber_g": 3.8,
        "healthy_score": 52.0,
        "micronutrients_per_100g": {
            "vitamin_a_ug": 0.0, "vitamin_c_mg": 4.7, "vitamin_b6_mg": 0.37,
            "calcium_mg": 18.0, "iron_mg": 0.81, "potassium_mg": 579.0,
            "magnesium_mg": 35.0, "sodium_mg": 210.0, "zinc_mg": 0.5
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
    print("Adding sweets, hots/namkeen, street snacks & fruit salads...")
    update_db('assets/food_nutrition_db.json', SWEETS_HOTS_SNACKS_SALADS)
    update_db('assets/food_data/india.json', SWEETS_HOTS_SNACKS_SALADS)
    update_db('assets/food_data/usa.json', SWEETS_HOTS_SNACKS_SALADS)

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
