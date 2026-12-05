class AddonNutrition {
  final int calories;
  final double protein;
  final double carbs;
  final double fats;
  final double fiber;

  const AddonNutrition({
    this.calories = 0,
    this.protein = 0,
    this.carbs = 0,
    this.fats = 0,
    this.fiber = 0.0,
  });
}

const Map<String, AddonNutrition> addonNutritionRules = {
  // -------- CHUTNEYS (AUTHENTIC REGIONAL RECIPES) --------
  'coconut_chutney': AddonNutrition(calories: 45, protein: 0.8, carbs: 2.2, fats: 4.0, fiber: 1.0),
  'peanut_chutney': AddonNutrition(calories: 65, protein: 2.8, carbs: 3.0, fats: 5.2, fiber: 1.2),
  'tomato_chutney': AddonNutrition(calories: 35, protein: 0.7, carbs: 4.8, fats: 1.5, fiber: 0.8),
  'allam_chutney': AddonNutrition(calories: 38, protein: 0.5, carbs: 7.5, fats: 0.8, fiber: 0.6),
  'pudina_chutney': AddonNutrition(calories: 22, protein: 0.8, carbs: 2.5, fats: 0.9, fiber: 1.1),
  'mint_chutney': AddonNutrition(calories: 20, protein: 0.6, carbs: 2.5, fats: 0.8, fiber: 0.9),
  'sweet_imli_chutney': AddonNutrition(calories: 45, protein: 0.4, carbs: 10.5, fats: 0.1, fiber: 0.6),
  'sweet_tamarind': AddonNutrition(calories: 40, protein: 0.3, carbs: 9.5, fats: 0.1, fiber: 0.5),
  'garlic_chutney': AddonNutrition(calories: 35, protein: 0.8, carbs: 4.0, fats: 1.8, fiber: 0.5),
  'chutney': AddonNutrition(calories: 40, protein: 1.0, carbs: 3.5, fats: 2.5, fiber: 0.8),

  // -------- PICKLES (ACHAR / PACHADI) --------
  'mango_pickle': AddonNutrition(calories: 22, protein: 0.3, carbs: 1.5, fats: 1.8, fiber: 0.4),
  'avakaya_pickle': AddonNutrition(calories: 25, protein: 0.4, carbs: 1.4, fats: 2.1, fiber: 0.5),
  'lemon_pickle': AddonNutrition(calories: 15, protein: 0.2, carbs: 1.8, fats: 0.8, fiber: 0.5),
  'gongura_pickle': AddonNutrition(calories: 28, protein: 0.6, carbs: 1.8, fats: 2.2, fiber: 0.8),
  'mixed_pickle': AddonNutrition(calories: 20, protein: 0.3, carbs: 1.6, fats: 1.5, fiber: 0.4),
  'garlic_pickle': AddonNutrition(calories: 25, protein: 0.5, carbs: 2.0, fats: 1.8, fiber: 0.3),
  'chilli_pickle': AddonNutrition(calories: 18, protein: 0.4, carbs: 1.2, fats: 1.4, fiber: 0.5),
  'pickle': AddonNutrition(calories: 20, protein: 0.3, carbs: 1.5, fats: 1.6, fiber: 0.4),

  // -------- GHEE, BUTTER & OILS --------
  'desi_ghee': AddonNutrition(calories: 45, protein: 0.0, carbs: 0.0, fats: 5.0, fiber: 0.0),
  'ghee': AddonNutrition(calories: 45, protein: 0.0, carbs: 0.0, fats: 5.0, fiber: 0.0),
  'extra_ghee_2tsp': AddonNutrition(calories: 90, protein: 0.0, carbs: 0.0, fats: 10.0, fiber: 0.0),
  'extra_oil': AddonNutrition(calories: 40, protein: 0.0, carbs: 0.0, fats: 4.5, fiber: 0.0),
  'oil': AddonNutrition(calories: 40, protein: 0.0, carbs: 0.0, fats: 4.5, fiber: 0.0),
  'extra_oil_2tsp': AddonNutrition(calories: 80, protein: 0.0, carbs: 0.0, fats: 9.0, fiber: 0.0),
  'white_butter': AddonNutrition(calories: 55, protein: 0.2, carbs: 0.1, fats: 6.0, fiber: 0.0),
  'butter': AddonNutrition(calories: 45, protein: 0.2, carbs: 0.0, fats: 5.0, fiber: 0.0),
  'olive_oil': AddonNutrition(calories: 40, protein: 0.0, carbs: 0.0, fats: 4.5, fiber: 0.0),
  'fresh_cream': AddonNutrition(calories: 50, protein: 0.5, carbs: 0.8, fats: 5.2, fiber: 0.0),
  'podi': AddonNutrition(calories: 50, protein: 1.5, carbs: 3.0, fats: 3.5, fiber: 1.2),
  'ghee_karam_podi': AddonNutrition(calories: 52, protein: 1.5, carbs: 2.8, fats: 3.8, fiber: 1.2),

  // -------- STEWS, CURRIES & SIDES --------
  'sambar': AddonNutrition(calories: 65, protein: 3.2, carbs: 9.5, fats: 1.8, fiber: 2.2),
  'potato_curry': AddonNutrition(calories: 110, protein: 3.0, carbs: 15.0, fats: 4.0, fiber: 2.0),
  'potato_masala': AddonNutrition(calories: 90, protein: 2.0, carbs: 14.5, fats: 3.0, fiber: 1.8),
  'raita': AddonNutrition(calories: 38, protein: 2.0, carbs: 4.2, fats: 1.6, fiber: 0.6),
  'boondi_raita': AddonNutrition(calories: 65, protein: 2.5, carbs: 7.0, fats: 3.2, fiber: 0.5),
  'salan': AddonNutrition(calories: 65, protein: 2.0, carbs: 4.0, fats: 5.0, fiber: 1.5),
  'curd': AddonNutrition(calories: 60, protein: 3.5, carbs: 4.5, fats: 3.2, fiber: 0.0),
  'dahi': AddonNutrition(calories: 60, protein: 3.5, carbs: 4.5, fats: 3.2, fiber: 0.0),
  'dal_tadka_side': AddonNutrition(calories: 75, protein: 4.0, carbs: 9.5, fats: 2.5, fiber: 2.2),
  'papad': AddonNutrition(calories: 35, protein: 2.5, carbs: 5.5, fats: 0.3, fiber: 1.0),
  'boiled_egg': AddonNutrition(calories: 78, protein: 6.3, carbs: 0.6, fats: 5.3, fiber: 0.0),
  'egg': AddonNutrition(calories: 70, protein: 6.0, carbs: 0.5, fats: 5.0, fiber: 0.0),
  'fried_chillies': AddonNutrition(calories: 12, protein: 0.2, carbs: 0.8, fats: 0.9, fiber: 0.3),
  'onion_salad': AddonNutrition(calories: 15, protein: 0.4, carbs: 3.2, fats: 0.1, fiber: 0.7),
  'birista': AddonNutrition(calories: 45, protein: 0.5, carbs: 4.0, fats: 3.2, fiber: 0.8),
  'crispy_sev': AddonNutrition(calories: 55, protein: 1.2, carbs: 4.5, fats: 3.8, fiber: 0.5),
  'sev': AddonNutrition(calories: 55, protein: 1.2, carbs: 4.5, fats: 3.8, fiber: 0.5),

  // -------- WESTERN, DIPS & FAST FOOD --------
  'extra_cheese': AddonNutrition(calories: 85, protein: 5.8, carbs: 0.8, fats: 7.0, fiber: 0.0),
  'mayo_dip': AddonNutrition(calories: 65, protein: 0.4, carbs: 1.5, fats: 6.8, fiber: 0.0),
  'ketchup': AddonNutrition(calories: 20, protein: 0.2, carbs: 5.0, fats: 0.0, fiber: 0.1),
  'jalapenos': AddonNutrition(calories: 15, protein: 0.3, carbs: 2.0, fats: 0.8, fiber: 0.7),
  'chicken': AddonNutrition(calories: 150, protein: 18.0, carbs: 0.0, fats: 6.0, fiber: 0.0),
  'extra_chicken': AddonNutrition(calories: 150, protein: 18.0, carbs: 0.0, fats: 8.0, fiber: 0.0),
  'extra_rice': AddonNutrition(calories: 130, protein: 2.5, carbs: 28.0, fats: 0.3, fiber: 0.5),
  'soft_drinks': AddonNutrition(calories: 140, protein: 0.0, carbs: 35.0, fats: 0.0, fiber: 0.0),
  'extra_sugar': AddonNutrition(calories: 25, protein: 0.0, carbs: 6.0, fats: 0.0, fiber: 0.0),
  'extra_milk': AddonNutrition(calories: 35, protein: 1.6, carbs: 2.4, fats: 2.1, fiber: 0.0),
  'rabdi': AddonNutrition(calories: 85, protein: 2.8, carbs: 9.0, fats: 4.5, fiber: 0.0),
  'nuts': AddonNutrition(calories: 50, protein: 1.8, carbs: 1.8, fats: 4.2, fiber: 0.9),
  'vanilla_scoop': AddonNutrition(calories: 110, protein: 2.2, carbs: 14.0, fats: 5.5, fiber: 0.2),
  'mixed_salad': AddonNutrition(calories: 25, protein: 1.1, carbs: 4.5, fats: 0.3, fiber: 1.8),
  'paneer_cubes': AddonNutrition(calories: 95, protein: 7.2, carbs: 1.5, fats: 7.0, fiber: 0.0),

  // -------- FRUITS & VEGGIES SEASONINGS, TOPPINGS & DIPS --------
  'chaat_masala': AddonNutrition(calories: 5, protein: 0.1, carbs: 1.0, fats: 0.0, fiber: 0.2),
  'black_salt_lemon': AddonNutrition(calories: 4, protein: 0.1, carbs: 1.0, fats: 0.0, fiber: 0.1),
  'black_pepper_salt': AddonNutrition(calories: 4, protein: 0.1, carbs: 0.8, fats: 0.0, fiber: 0.2),
  'chilli_salt': AddonNutrition(calories: 4, protein: 0.1, carbs: 0.8, fats: 0.0, fiber: 0.2),
  'honey_drizzle': AddonNutrition(calories: 32, protein: 0.0, carbs: 8.5, fats: 0.0, fiber: 0.0),
  'peanut_butter_dip': AddonNutrition(calories: 95, protein: 4.0, carbs: 3.5, fats: 8.0, fiber: 1.0),
  'yogurt_honey_dip': AddonNutrition(calories: 50, protein: 2.5, carbs: 6.0, fats: 1.5, fiber: 0.0),
  'chia_pumpkin_seeds': AddonNutrition(calories: 45, protein: 1.8, carbs: 1.5, fats: 3.8, fiber: 1.4),
  'mint_leaves': AddonNutrition(calories: 2, protein: 0.1, carbs: 0.4, fats: 0.0, fiber: 0.2),
  'hummus_dip': AddonNutrition(calories: 50, protein: 1.8, carbs: 4.2, fats: 3.0, fiber: 1.5),
  'tzatziki_dip': AddonNutrition(calories: 35, protein: 1.8, carbs: 2.0, fats: 2.0, fiber: 0.2),
  'ranch_dip': AddonNutrition(calories: 70, protein: 0.5, carbs: 1.8, fats: 7.0, fiber: 0.0),
  'feta_cheese_crumbles': AddonNutrition(calories: 55, protein: 3.0, carbs: 0.8, fats: 4.5, fiber: 0.0),
  'lemon_pepper': AddonNutrition(calories: 5, protein: 0.1, carbs: 1.0, fats: 0.0, fiber: 0.2),

  // -------- DRY FRUITS & NUTS PREPARATIONS & BOOSTERS --------
  'soaked_overnight': AddonNutrition(calories: 0, protein: 0.0, carbs: 0.0, fats: 0.0, fiber: 0.0),
  'ghee_roast': AddonNutrition(calories: 45, protein: 0.0, carbs: 0.0, fats: 5.0, fiber: 0.0),
  'warm_turmeric_milk': AddonNutrition(calories: 80, protein: 4.0, carbs: 6.5, fats: 4.2, fiber: 0.2),
  'superfood_seeds': AddonNutrition(calories: 45, protein: 1.8, carbs: 1.5, fats: 3.8, fiber: 1.4),
};
