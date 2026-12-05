class BaseNutrition {
  final int calories;
  final double protein;
  final double carbs;
  final double fats;
  final double fiber;
  final bool isHealthy;

  // Micronutrients
  final double vitaminA;   // µg
  final double vitaminC;   // mg
  final double vitaminB6;  // mg
  final double calcium;    // mg
  final double iron;       // mg
  final double potassium;  // mg
  final double magnesium;  // mg
  final double sodium;     // mg
  final double zinc;       // mg

  const BaseNutrition({
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fats,
    this.fiber = 0.0,
    required this.isHealthy,
    this.vitaminA = 0.0,
    this.vitaminC = 0.0,
    this.vitaminB6 = 0.0,
    this.calcium = 0.0,
    this.iron = 0.0,
    this.potassium = 0.0,
    this.magnesium = 0.0,
    this.sodium = 0.0,
    this.zinc = 0.0,
  });
}

const Map<String, BaseNutrition> baseNutritionMap = {

  // ──────────── HEALTHY ────────────

  'boiled_egg': BaseNutrition(
    calories: 78, protein: 6, carbs: 1, fats: 5, fiber: 0.0,
    isHealthy: true,
    vitaminA: 84.0, vitaminC: 0.0, vitaminB6: 0.1,
    calcium: 28.0, iron: 0.9, potassium: 63.0,
    magnesium: 5.0, sodium: 62.0, zinc: 0.5,
  ),

  'omelette': BaseNutrition(
    calories: 120, protein: 8, carbs: 2, fats: 9, fiber: 0.0,
    isHealthy: true,
    vitaminA: 140.0, vitaminC: 0.0, vitaminB6: 0.1,
    calcium: 50.0, iron: 1.2, potassium: 112.0,
    magnesium: 10.0, sodium: 180.0, zinc: 0.9,
  ),

  'idli': BaseNutrition(
    calories: 70, protein: 2, carbs: 14, fats: 1, fiber: 0.5,
    isHealthy: true,
    vitaminA: 0.0, vitaminC: 0.0, vitaminB6: 0.0,
    calcium: 10.0, iron: 0.5, potassium: 60.0,
    magnesium: 10.0, sodium: 200.0, zinc: 0.3,
  ),

  'dosa': BaseNutrition(
    calories: 160, protein: 4, carbs: 30, fats: 3, fiber: 1.0,
    isHealthy: true,
    vitaminA: 0.0, vitaminC: 0.0, vitaminB6: 0.1,
    calcium: 15.0, iron: 1.0, potassium: 80.0,
    magnesium: 18.0, sodium: 350.0, zinc: 0.5,
  ),

  'dal_curry': BaseNutrition(
    calories: 180, protein: 9, carbs: 20, fats: 5, fiber: 4.5,
    isHealthy: true,
    vitaminA: 15.0, vitaminC: 4.0, vitaminB6: 0.2,
    calcium: 35.0, iron: 3.0, potassium: 350.0,
    magnesium: 40.0, sodium: 280.0, zinc: 1.1,
  ),

  'roti': BaseNutrition(
    calories: 110, protein: 3, carbs: 20, fats: 2, fiber: 2.0,
    isHealthy: true,
    vitaminA: 0.0, vitaminC: 0.0, vitaminB6: 0.1,
    calcium: 18.0, iron: 1.5, potassium: 90.0,
    magnesium: 22.0, sodium: 90.0, zinc: 0.6,
  ),

  'rice': BaseNutrition(
    calories: 200, protein: 4, carbs: 45, fats: 1, fiber: 0.6,
    isHealthy: true,
    vitaminA: 0.0, vitaminC: 0.0, vitaminB6: 0.1,
    calcium: 15.0, iron: 1.8, potassium: 55.0,
    magnesium: 20.0, sodium: 5.0, zinc: 0.8,
  ),

  'sambar': BaseNutrition(
    calories: 90, protein: 4, carbs: 12, fats: 2, fiber: 3.0,
    isHealthy: true,
    vitaminA: 60.0, vitaminC: 8.0, vitaminB6: 0.1,
    calcium: 30.0, iron: 1.5, potassium: 220.0,
    magnesium: 25.0, sodium: 400.0, zinc: 0.5,
  ),

  // ──────────── JUNK / HEAVY ────────────

  'chicken_biryani': BaseNutrition(
    calories: 450, protein: 20, carbs: 55, fats: 18, fiber: 2.0,
    isHealthy: false,
    vitaminA: 30.0, vitaminC: 2.0, vitaminB6: 0.4,
    calcium: 45.0, iron: 2.5, potassium: 320.0,
    magnesium: 35.0, sodium: 800.0, zinc: 2.5,
  ),

  'burger': BaseNutrition(
    calories: 300, protein: 12, carbs: 30, fats: 15, fiber: 1.5,
    isHealthy: false,
    vitaminA: 20.0, vitaminC: 2.0, vitaminB6: 0.2,
    calcium: 80.0, iron: 2.0, potassium: 250.0,
    magnesium: 25.0, sodium: 560.0, zinc: 2.0,
  ),

  'pizza': BaseNutrition(
    calories: 350, protein: 14, carbs: 36, fats: 16, fiber: 2.0,
    isHealthy: false,
    vitaminA: 50.0, vitaminC: 3.0, vitaminB6: 0.2,
    calcium: 200.0, iron: 2.2, potassium: 230.0,
    magnesium: 22.0, sodium: 700.0, zinc: 1.8,
  ),

  'noodles': BaseNutrition(
    calories: 280, protein: 7, carbs: 40, fats: 10, fiber: 1.5,
    isHealthy: false,
    vitaminA: 5.0, vitaminC: 1.0, vitaminB6: 0.1,
    calcium: 20.0, iron: 1.5, potassium: 120.0,
    magnesium: 18.0, sodium: 900.0, zinc: 0.8,
  ),

  'puri': BaseNutrition(
    calories: 150, protein: 3, carbs: 20, fats: 7, fiber: 1.0,
    isHealthy: false,
    vitaminA: 0.0, vitaminC: 0.0, vitaminB6: 0.0,
    calcium: 12.0, iron: 1.2, potassium: 60.0,
    magnesium: 12.0, sodium: 150.0, zinc: 0.4,
  ),

  'vada': BaseNutrition(
    calories: 140, protein: 3, carbs: 18, fats: 6, fiber: 1.5,
    isHealthy: false,
    vitaminA: 0.0, vitaminC: 0.0, vitaminB6: 0.1,
    calcium: 14.0, iron: 1.0, potassium: 80.0,
    magnesium: 14.0, sodium: 200.0, zinc: 0.4,
  ),

  'samosa': BaseNutrition(
    calories: 180, protein: 4, carbs: 25, fats: 8, fiber: 2.0,
    isHealthy: false,
    vitaminA: 10.0, vitaminC: 5.0, vitaminB6: 0.1,
    calcium: 15.0, iron: 1.2, potassium: 150.0,
    magnesium: 16.0, sodium: 320.0, zinc: 0.5,
  ),

  'gulab_jamun': BaseNutrition(
    calories: 150, protein: 2, carbs: 30, fats: 5, fiber: 0.2,
    isHealthy: false,
    vitaminA: 15.0, vitaminC: 0.0, vitaminB6: 0.0,
    calcium: 55.0, iron: 0.4, potassium: 80.0,
    magnesium: 8.0, sodium: 90.0, zinc: 0.2,
  ),

  'jalebi': BaseNutrition(
    calories: 170, protein: 2, carbs: 35, fats: 6, fiber: 0.1,
    isHealthy: false,
    vitaminA: 0.0, vitaminC: 0.0, vitaminB6: 0.0,
    calcium: 12.0, iron: 0.5, potassium: 40.0,
    magnesium: 5.0, sodium: 40.0, zinc: 0.1,
  ),

  'soft_drinks': BaseNutrition(
    calories: 140, protein: 0, carbs: 35, fats: 0, fiber: 0.0,
    isHealthy: false,
    vitaminA: 0.0, vitaminC: 0.0, vitaminB6: 0.0,
    calcium: 5.0, iron: 0.1, potassium: 15.0,
    magnesium: 2.0, sodium: 40.0, zinc: 0.0,
  ),

  'mango_pickle': BaseNutrition(
    calories: 90, protein: 1, carbs: 10, fats: 6, fiber: 1.5,
    isHealthy: false,
    vitaminA: 20.0, vitaminC: 2.0, vitaminB6: 0.1,
    calcium: 10.0, iron: 0.8, potassium: 60.0,
    magnesium: 8.0, sodium: 1200.0, zinc: 0.2,
  ),

  'manchurian': BaseNutrition(
    calories: 220, protein: 6, carbs: 28, fats: 9, fiber: 2.0,
    isHealthy: false,
    vitaminA: 25.0, vitaminC: 8.0, vitaminB6: 0.2,
    calcium: 30.0, iron: 1.2, potassium: 180.0,
    magnesium: 20.0, sodium: 750.0, zinc: 0.6,
  ),

  // ──────────── FRUITS (RAW & SLICES) ────────────

  'apple': BaseNutrition(
    calories: 95, protein: 0.5, carbs: 25.0, fats: 0.3, fiber: 4.4,
    isHealthy: true,
    vitaminA: 5.0, vitaminC: 8.4, vitaminB6: 0.08,
    calcium: 11.0, iron: 0.2, potassium: 195.0,
    magnesium: 9.0, sodium: 2.0, zinc: 0.1,
  ),

  'apple_slices': BaseNutrition(
    calories: 52, protein: 0.3, carbs: 13.8, fats: 0.2, fiber: 2.4,
    isHealthy: true,
    vitaminA: 3.0, vitaminC: 4.6, vitaminB6: 0.04,
    calcium: 6.0, iron: 0.12, potassium: 107.0,
    magnesium: 5.0, sodium: 1.0, zinc: 0.04,
  ),

  'banana': BaseNutrition(
    calories: 105, protein: 1.3, carbs: 27.0, fats: 0.4, fiber: 3.1,
    isHealthy: true,
    vitaminA: 5.0, vitaminC: 10.3, vitaminB6: 0.43,
    calcium: 6.0, iron: 0.31, potassium: 422.0,
    magnesium: 32.0, sodium: 1.0, zinc: 0.18,
  ),

  'banana_slices': BaseNutrition(
    calories: 89, protein: 1.1, carbs: 22.8, fats: 0.3, fiber: 2.6,
    isHealthy: true,
    vitaminA: 4.0, vitaminC: 8.7, vitaminB6: 0.37,
    calcium: 5.0, iron: 0.26, potassium: 358.0,
    magnesium: 27.0, sodium: 1.0, zinc: 0.15,
  ),

  'watermelon': BaseNutrition(
    calories: 46, protein: 0.9, carbs: 11.5, fats: 0.2, fiber: 0.6,
    isHealthy: true,
    vitaminA: 43.0, vitaminC: 12.3, vitaminB6: 0.08,
    calcium: 11.0, iron: 0.36, potassium: 170.0,
    magnesium: 15.0, sodium: 2.0, zinc: 0.15,
  ),

  'watermelon_slices': BaseNutrition(
    calories: 86, protein: 1.7, carbs: 21.6, fats: 0.4, fiber: 1.1,
    isHealthy: true,
    vitaminA: 80.0, vitaminC: 23.0, vitaminB6: 0.14,
    calcium: 20.0, iron: 0.68, potassium: 318.0,
    magnesium: 28.0, sodium: 3.0, zinc: 0.28,
  ),

  'orange': BaseNutrition(
    calories: 62, protein: 1.2, carbs: 15.4, fats: 0.2, fiber: 3.1,
    isHealthy: true,
    vitaminA: 14.0, vitaminC: 69.7, vitaminB6: 0.08,
    calcium: 52.0, iron: 0.13, potassium: 237.0,
    magnesium: 13.0, sodium: 0.0, zinc: 0.09,
  ),

  'orange_slices': BaseNutrition(
    calories: 47, protein: 0.9, carbs: 11.8, fats: 0.1, fiber: 2.4,
    isHealthy: true,
    vitaminA: 11.0, vitaminC: 53.2, vitaminB6: 0.06,
    calcium: 40.0, iron: 0.1, potassium: 181.0,
    magnesium: 10.0, sodium: 0.0, zinc: 0.07,
  ),

  'mango': BaseNutrition(
    calories: 120, protein: 1.6, carbs: 30.0, fats: 0.8, fiber: 3.2,
    isHealthy: true,
    vitaminA: 108.0, vitaminC: 72.8, vitaminB6: 0.24,
    calcium: 22.0, iron: 0.32, potassium: 336.0,
    magnesium: 20.0, sodium: 2.0, zinc: 0.18,
  ),

  'mango_slices': BaseNutrition(
    calories: 60, protein: 0.8, carbs: 15.0, fats: 0.4, fiber: 1.6,
    isHealthy: true,
    vitaminA: 54.0, vitaminC: 36.4, vitaminB6: 0.12,
    calcium: 11.0, iron: 0.16, potassium: 168.0,
    magnesium: 10.0, sodium: 1.0, zinc: 0.09,
  ),

  'papaya': BaseNutrition(
    calories: 62, protein: 0.7, carbs: 15.7, fats: 0.4, fiber: 2.5,
    isHealthy: true,
    vitaminA: 68.0, vitaminC: 88.3, vitaminB6: 0.06,
    calcium: 29.0, iron: 0.36, potassium: 264.0,
    magnesium: 30.0, sodium: 11.0, zinc: 0.12,
  ),

  'papaya_slices': BaseNutrition(
    calories: 43, protein: 0.5, carbs: 10.8, fats: 0.3, fiber: 1.7,
    isHealthy: true,
    vitaminA: 47.0, vitaminC: 60.9, vitaminB6: 0.04,
    calcium: 20.0, iron: 0.25, potassium: 182.0,
    magnesium: 21.0, sodium: 8.0, zinc: 0.08,
  ),

  'pineapple': BaseNutrition(
    calories: 82, protein: 0.9, carbs: 21.6, fats: 0.2, fiber: 2.3,
    isHealthy: true,
    vitaminA: 5.0, vitaminC: 78.9, vitaminB6: 0.18,
    calcium: 21.0, iron: 0.48, potassium: 180.0,
    magnesium: 20.0, sodium: 2.0, zinc: 0.2,
  ),

  'guava': BaseNutrition(
    calories: 68, protein: 2.6, carbs: 14.3, fats: 1.0, fiber: 5.4,
    isHealthy: true,
    vitaminA: 31.0, vitaminC: 228.3, vitaminB6: 0.11,
    calcium: 18.0, iron: 0.26, potassium: 417.0,
    magnesium: 22.0, sodium: 2.0, zinc: 0.23,
  ),

  'pomegranate': BaseNutrition(
    calories: 72, protein: 1.5, carbs: 16.3, fats: 1.0, fiber: 3.5,
    isHealthy: true,
    vitaminA: 0.0, vitaminC: 8.9, vitaminB6: 0.07,
    calcium: 9.0, iron: 0.26, potassium: 205.0,
    magnesium: 10.0, sodium: 3.0, zinc: 0.3,
  ),

  'grapes': BaseNutrition(
    calories: 104, protein: 1.1, carbs: 27.2, fats: 0.3, fiber: 1.4,
    isHealthy: true,
    vitaminA: 5.0, vitaminC: 4.8, vitaminB6: 0.14,
    calcium: 15.0, iron: 0.54, potassium: 286.0,
    magnesium: 11.0, sodium: 3.0, zinc: 0.11,
  ),

  'strawberries': BaseNutrition(
    calories: 48, protein: 1.0, carbs: 11.6, fats: 0.4, fiber: 3.0,
    isHealthy: true,
    vitaminA: 2.0, vitaminC: 88.2, vitaminB6: 0.08,
    calcium: 24.0, iron: 0.62, potassium: 230.0,
    magnesium: 20.0, sodium: 1.0, zinc: 0.21,
  ),

  'blueberries': BaseNutrition(
    calories: 84, protein: 1.0, carbs: 21.5, fats: 0.5, fiber: 3.6,
    isHealthy: true,
    vitaminA: 4.0, vitaminC: 14.4, vitaminB6: 0.08,
    calcium: 9.0, iron: 0.41, potassium: 114.0,
    magnesium: 9.0, sodium: 1.0, zinc: 0.24,
  ),

  'kiwi': BaseNutrition(
    calories: 42, protein: 0.8, carbs: 10.1, fats: 0.4, fiber: 2.1,
    isHealthy: true,
    vitaminA: 3.0, vitaminC: 64.0, vitaminB6: 0.04,
    calcium: 23.0, iron: 0.21, potassium: 215.0,
    magnesium: 12.0, sodium: 2.0, zinc: 0.1,
  ),

  'dragon_fruit': BaseNutrition(
    calories: 120, protein: 2.4, carbs: 26.0, fats: 0.0, fiber: 5.8,
    isHealthy: true,
    vitaminA: 0.0, vitaminC: 5.0, vitaminB6: 0.08,
    calcium: 36.0, iron: 1.48, potassium: 700.0,
    magnesium: 80.0, sodium: 0.0, zinc: 0.2,
  ),

  'avocado': BaseNutrition(
    calories: 160, protein: 2.0, carbs: 8.5, fats: 14.7, fiber: 6.7,
    isHealthy: true,
    vitaminA: 7.0, vitaminC: 10.0, vitaminB6: 0.26,
    calcium: 12.0, iron: 0.55, potassium: 485.0,
    magnesium: 29.0, sodium: 7.0, zinc: 0.64,
  ),

  'muskmelon': BaseNutrition(
    calories: 54, protein: 1.3, carbs: 13.1, fats: 0.3, fiber: 1.4,
    isHealthy: true,
    vitaminA: 270.0, vitaminC: 58.7, vitaminB6: 0.11,
    calcium: 14.0, iron: 0.34, potassium: 427.0,
    magnesium: 19.0, sodium: 26.0, zinc: 0.29,
  ),

  'mixed_fruit_salad': BaseNutrition(
    calories: 110, protein: 1.6, carbs: 27.0, fats: 0.4, fiber: 4.4,
    isHealthy: true,
    vitaminA: 70.0, vitaminC: 64.0, vitaminB6: 0.2,
    calcium: 36.0, iron: 0.7, potassium: 420.0,
    magnesium: 28.0, sodium: 6.0, zinc: 0.24,
  ),

  // ──────────── VEGETABLES (RAW, SLICES & COOKED) ────────────

  'cucumber': BaseNutrition(
    calories: 27, protein: 1.3, carbs: 6.5, fats: 0.2, fiber: 0.9,
    isHealthy: true,
    vitaminA: 9.0, vitaminC: 5.0, vitaminB6: 0.07,
    calcium: 29.0, iron: 0.5, potassium: 265.0,
    magnesium: 23.0, sodium: 4.0, zinc: 0.36,
  ),

  'cucumber_slices': BaseNutrition(
    calories: 15, protein: 0.7, carbs: 3.6, fats: 0.1, fiber: 0.5,
    isHealthy: true,
    vitaminA: 5.0, vitaminC: 2.8, vitaminB6: 0.04,
    calcium: 16.0, iron: 0.28, potassium: 147.0,
    magnesium: 13.0, sodium: 2.0, zinc: 0.2,
  ),

  'carrot': BaseNutrition(
    calories: 25, protein: 0.6, carbs: 5.9, fats: 0.1, fiber: 1.7,
    isHealthy: true,
    vitaminA: 509.0, vitaminC: 3.6, vitaminB6: 0.09,
    calcium: 20.0, iron: 0.18, potassium: 195.0,
    magnesium: 7.0, sodium: 42.0, zinc: 0.15,
  ),

  'carrot_slices': BaseNutrition(
    calories: 41, protein: 0.9, carbs: 9.6, fats: 0.2, fiber: 2.8,
    isHealthy: true,
    vitaminA: 835.0, vitaminC: 5.9, vitaminB6: 0.14,
    calcium: 33.0, iron: 0.3, potassium: 320.0,
    magnesium: 12.0, sodium: 69.0, zinc: 0.24,
  ),

  'tomato': BaseNutrition(
    calories: 22, protein: 1.1, carbs: 4.8, fats: 0.2, fiber: 1.5,
    isHealthy: true,
    vitaminA: 52.0, vitaminC: 16.9, vitaminB6: 0.1,
    calcium: 12.0, iron: 0.33, potassium: 292.0,
    magnesium: 14.0, sodium: 6.0, zinc: 0.21,
  ),

  'tomato_slices': BaseNutrition(
    calories: 18, protein: 0.9, carbs: 3.9, fats: 0.2, fiber: 1.2,
    isHealthy: true,
    vitaminA: 42.0, vitaminC: 13.7, vitaminB6: 0.08,
    calcium: 10.0, iron: 0.27, potassium: 237.0,
    magnesium: 11.0, sodium: 5.0, zinc: 0.17,
  ),

  'onion': BaseNutrition(
    calories: 44, protein: 1.2, carbs: 10.2, fats: 0.1, fiber: 1.9,
    isHealthy: true,
    vitaminA: 0.0, vitaminC: 8.1, vitaminB6: 0.13,
    calcium: 25.0, iron: 0.23, potassium: 161.0,
    magnesium: 11.0, sodium: 4.0, zinc: 0.19,
  ),

  'onion_slices': BaseNutrition(
    calories: 20, protein: 0.6, carbs: 4.7, fats: 0.1, fiber: 0.9,
    isHealthy: true,
    vitaminA: 0.0, vitaminC: 3.7, vitaminB6: 0.06,
    calcium: 12.0, iron: 0.11, potassium: 73.0,
    magnesium: 5.0, sodium: 2.0, zinc: 0.09,
  ),

  'spinach': BaseNutrition(
    calories: 23, protein: 2.9, carbs: 3.6, fats: 0.4, fiber: 2.2,
    isHealthy: true,
    vitaminA: 469.0, vitaminC: 28.1, vitaminB6: 0.2,
    calcium: 99.0, iron: 2.7, potassium: 558.0,
    magnesium: 79.0, sodium: 79.0, zinc: 0.53,
  ),

  'broccoli': BaseNutrition(
    calories: 34, protein: 2.8, carbs: 6.6, fats: 0.4, fiber: 2.6,
    isHealthy: true,
    vitaminA: 31.0, vitaminC: 89.2, vitaminB6: 0.18,
    calcium: 47.0, iron: 0.73, potassium: 316.0,
    magnesium: 21.0, sodium: 33.0, zinc: 0.41,
  ),

  'broccoli_florets': BaseNutrition(
    calories: 34, protein: 2.8, carbs: 6.6, fats: 0.4, fiber: 2.6,
    isHealthy: true,
    vitaminA: 31.0, vitaminC: 89.2, vitaminB6: 0.18,
    calcium: 47.0, iron: 0.73, potassium: 316.0,
    magnesium: 21.0, sodium: 33.0, zinc: 0.41,
  ),

  'cauliflower': BaseNutrition(
    calories: 25, protein: 1.9, carbs: 5.0, fats: 0.3, fiber: 2.0,
    isHealthy: true,
    vitaminA: 0.0, vitaminC: 48.2, vitaminB6: 0.18,
    calcium: 22.0, iron: 0.42, potassium: 299.0,
    magnesium: 15.0, sodium: 30.0, zinc: 0.27,
  ),

  'cabbage': BaseNutrition(
    calories: 25, protein: 1.3, carbs: 5.8, fats: 0.1, fiber: 2.5,
    isHealthy: true,
    vitaminA: 5.0, vitaminC: 36.6, vitaminB6: 0.12,
    calcium: 40.0, iron: 0.47, potassium: 170.0,
    magnesium: 12.0, sodium: 18.0, zinc: 0.18,
  ),

  'capsicum': BaseNutrition(
    calories: 24, protein: 1.1, carbs: 5.5, fats: 0.2, fiber: 2.0,
    isHealthy: true,
    vitaminA: 21.0, vitaminC: 95.7, vitaminB6: 0.26,
    calcium: 12.0, iron: 0.4, potassium: 208.0,
    magnesium: 12.0, sodium: 4.0, zinc: 0.15,
  ),

  'beetroot': BaseNutrition(
    calories: 47, protein: 1.8, carbs: 10.6, fats: 0.2, fiber: 3.1,
    isHealthy: true,
    vitaminA: 2.0, vitaminC: 5.4, vitaminB6: 0.08,
    calcium: 18.0, iron: 0.88, potassium: 358.0,
    magnesium: 25.0, sodium: 86.0, zinc: 0.39,
  ),

  'beetroot_slices': BaseNutrition(
    calories: 22, protein: 0.8, carbs: 4.8, fats: 0.1, fiber: 1.4,
    isHealthy: true,
    vitaminA: 1.0, vitaminC: 2.5, vitaminB6: 0.04,
    calcium: 8.0, iron: 0.4, potassium: 163.0,
    magnesium: 12.0, sodium: 39.0, zinc: 0.18,
  ),

  'radish': BaseNutrition(
    calories: 19, protein: 0.8, carbs: 3.9, fats: 0.1, fiber: 1.9,
    isHealthy: true,
    vitaminA: 0.0, vitaminC: 17.2, vitaminB6: 0.08,
    calcium: 29.0, iron: 0.39, potassium: 270.0,
    magnesium: 12.0, sodium: 45.0, zinc: 0.32,
  ),

  'sweet_potato': BaseNutrition(
    calories: 112, protein: 2.1, carbs: 26.1, fats: 0.1, fiber: 3.9,
    isHealthy: true,
    vitaminA: 922.0, vitaminC: 3.1, vitaminB6: 0.27,
    calcium: 39.0, iron: 0.79, potassium: 438.0,
    magnesium: 33.0, sodium: 72.0, zinc: 0.39,
  ),

  'boiled_potato': BaseNutrition(
    calories: 131, protein: 2.9, carbs: 30.2, fats: 0.2, fiber: 2.7,
    isHealthy: true,
    vitaminA: 0.0, vitaminC: 19.5, vitaminB6: 0.45,
    calcium: 18.0, iron: 1.2, potassium: 569.0,
    magnesium: 35.0, sodium: 6.0, zinc: 0.53,
  ),

  'green_peas': BaseNutrition(
    calories: 65, protein: 4.3, carbs: 11.6, fats: 0.3, fiber: 4.6,
    isHealthy: true,
    vitaminA: 30.0, vitaminC: 32.0, vitaminB6: 0.14,
    calcium: 20.0, iron: 1.18, potassium: 195.0,
    magnesium: 26.0, sodium: 4.0, zinc: 0.96,
  ),

  'sweet_corn': BaseNutrition(
    calories: 141, protein: 5.2, carbs: 31.2, fats: 2.0, fiber: 4.4,
    isHealthy: true,
    vitaminA: 15.0, vitaminC: 11.2, vitaminB6: 0.15,
    calcium: 3.0, iron: 0.85, potassium: 443.0,
    magnesium: 61.0, sodium: 25.0, zinc: 0.75,
  ),

  'bhindi': BaseNutrition(
    calories: 33, protein: 1.9, carbs: 7.5, fats: 0.2, fiber: 3.2,
    isHealthy: true,
    vitaminA: 36.0, vitaminC: 23.0, vitaminB6: 0.22,
    calcium: 82.0, iron: 0.62, potassium: 299.0,
    magnesium: 57.0, sodium: 7.0, zinc: 0.58,
  ),

  'green_salad': BaseNutrition(
    calories: 36, protein: 1.6, carbs: 8.1, fats: 0.4, fiber: 3.2,
    isHealthy: true,
    vitaminA: 450.0, vitaminC: 21.6, vitaminB6: 0.18,
    calcium: 40.0, iron: 0.72, potassium: 378.0,
    magnesium: 25.0, sodium: 27.0, zinc: 0.36,
  ),

  // ──────────── STAPLE CURRIES & DALS ────────────

  'dal_fry': BaseNutrition(
    calories: 120, protein: 5.5, carbs: 16.0, fats: 4.0, fiber: 3.0,
    isHealthy: true,
    vitaminA: 30.0, vitaminC: 4.0, vitaminB6: 0.18,
    calcium: 40.0, iron: 2.2, potassium: 260.0,
    magnesium: 35.0, sodium: 320.0, zinc: 1.1,
  ),

  'dal_tadka': BaseNutrition(
    calories: 110, protein: 5.2, carbs: 15.0, fats: 3.5, fiber: 3.2,
    isHealthy: true,
    vitaminA: 35.0, vitaminC: 5.0, vitaminB6: 0.17,
    calcium: 42.0, iron: 2.1, potassium: 270.0,
    magnesium: 36.0, sodium: 300.0, zinc: 1.1,
  ),

  'dal_makhani': BaseNutrition(
    calories: 165, protein: 5.8, carbs: 16.5, fats: 8.5, fiber: 4.2,
    isHealthy: false,
    vitaminA: 45.0, vitaminC: 2.0, vitaminB6: 0.15,
    calcium: 75.0, iron: 2.4, potassium: 310.0,
    magnesium: 40.0, sodium: 380.0, zinc: 1.4,
  ),

  'andhra_pappu': BaseNutrition(
    calories: 105, protein: 5.2, carbs: 15.0, fats: 2.8, fiber: 3.2,
    isHealthy: true,
    vitaminA: 45.0, vitaminC: 8.0, vitaminB6: 0.16,
    calcium: 42.0, iron: 2.0, potassium: 280.0,
    magnesium: 32.0, sodium: 280.0, zinc: 1.0,
  ),

  'tomato_dal': BaseNutrition(
    calories: 95, protein: 4.8, carbs: 14.5, fats: 2.2, fiber: 2.8,
    isHealthy: true,
    vitaminA: 50.0, vitaminC: 9.0, vitaminB6: 0.16,
    calcium: 35.0, iron: 1.9, potassium: 290.0,
    magnesium: 30.0, sodium: 270.0, zinc: 0.95,
  ),

  'gongura_pappu': BaseNutrition(
    calories: 115, protein: 6.5, carbs: 15.5, fats: 3.2, fiber: 3.8,
    isHealthy: true,
    vitaminA: 110.0, vitaminC: 18.0, vitaminB6: 0.18,
    calcium: 75.0, iron: 2.6, potassium: 340.0,
    magnesium: 42.0, sodium: 280.0, zinc: 1.1,
  ),

  'thotakura_pappu': BaseNutrition(
    calories: 110, protein: 6.2, carbs: 15.0, fats: 2.5, fiber: 3.5,
    isHealthy: true,
    vitaminA: 95.0, vitaminC: 14.0, vitaminB6: 0.15,
    calcium: 85.0, iron: 2.2, potassium: 320.0,
    magnesium: 40.0, sodium: 260.0, zinc: 1.1,
  ),

  'paneer_butter_masala': BaseNutrition(
    calories: 180, protein: 8.0, carbs: 9.5, fats: 12.5, fiber: 1.8,
    isHealthy: false,
    vitaminA: 75.0, vitaminC: 10.0, vitaminB6: 0.18,
    calcium: 185.0, iron: 1.2, potassium: 230.0,
    magnesium: 25.0, sodium: 430.0, zinc: 1.4,
  ),

  'palak_paneer': BaseNutrition(
    calories: 145, protein: 8.2, carbs: 6.5, fats: 9.8, fiber: 2.8,
    isHealthy: true,
    vitaminA: 280.0, vitaminC: 18.0, vitaminB6: 0.22,
    calcium: 210.0, iron: 2.5, potassium: 360.0,
    magnesium: 48.0, sodium: 360.0, zinc: 1.5,
  ),

  'chole_masala': BaseNutrition(
    calories: 140, protein: 6.5, carbs: 19.5, fats: 4.5, fiber: 4.8,
    isHealthy: true,
    vitaminA: 35.0, vitaminC: 8.0, vitaminB6: 0.2,
    calcium: 55.0, iron: 2.6, potassium: 310.0,
    magnesium: 45.0, sodium: 340.0, zinc: 1.3,
  ),

  'rajma_masala': BaseNutrition(
    calories: 135, protein: 7.0, carbs: 19.0, fats: 3.5, fiber: 5.2,
    isHealthy: true,
    vitaminA: 30.0, vitaminC: 6.0, vitaminB6: 0.22,
    calcium: 50.0, iron: 2.8, potassium: 360.0,
    magnesium: 48.0, sodium: 320.0, zinc: 1.4,
  ),

  'egg_curry': BaseNutrition(
    calories: 140, protein: 8.5, carbs: 5.5, fats: 9.5, fiber: 1.2,
    isHealthy: true,
    vitaminA: 95.0, vitaminC: 5.0, vitaminB6: 0.18,
    calcium: 45.0, iron: 1.8, potassium: 210.0,
    magnesium: 20.0, sodium: 350.0, zinc: 1.2,
  ),

  'chicken_curry': BaseNutrition(
    calories: 165, protein: 16.0, carbs: 4.5, fats: 9.2, fiber: 1.0,
    isHealthy: true,
    vitaminA: 35.0, vitaminC: 5.0, vitaminB6: 0.35,
    calcium: 30.0, iron: 1.6, potassium: 290.0,
    magnesium: 28.0, sodium: 380.0, zinc: 1.8,
  ),

  'mutton_curry': BaseNutrition(
    calories: 195, protein: 15.5, carbs: 4.0, fats: 13.0, fiber: 0.8,
    isHealthy: false,
    vitaminA: 25.0, vitaminC: 3.0, vitaminB6: 0.28,
    calcium: 28.0, iron: 2.2, potassium: 270.0,
    magnesium: 25.0, sodium: 410.0, zinc: 3.2,
  ),

  'fish_curry': BaseNutrition(
    calories: 135, protein: 14.0, carbs: 3.8, fats: 7.0, fiber: 0.8,
    isHealthy: true,
    vitaminA: 40.0, vitaminC: 7.0, vitaminB6: 0.3,
    calcium: 38.0, iron: 1.4, potassium: 350.0,
    magnesium: 34.0, sodium: 360.0, zinc: 1.3,
  ),

  'tomato_rasam': BaseNutrition(
    calories: 35, protein: 1.2, carbs: 5.5, fats: 1.0, fiber: 1.0,
    isHealthy: true,
    vitaminA: 40.0, vitaminC: 12.0, vitaminB6: 0.1,
    calcium: 25.0, iron: 1.2, potassium: 180.0,
    magnesium: 18.0, sodium: 320.0, zinc: 0.5,
  ),

  // ──────────── STAPLE LEAFY GREENS ────────────

  'amaranth_leaves': BaseNutrition(
    calories: 23, protein: 2.5, carbs: 4.0, fats: 0.3, fiber: 2.2,
    isHealthy: true,
    vitaminA: 146.0, vitaminC: 43.3, vitaminB6: 0.19,
    calcium: 215.0, iron: 2.32, potassium: 611.0,
    magnesium: 55.0, sodium: 20.0, zinc: 0.9,
  ),

  'thotakura': BaseNutrition(
    calories: 23, protein: 2.5, carbs: 4.0, fats: 0.3, fiber: 2.2,
    isHealthy: true,
    vitaminA: 146.0, vitaminC: 43.3, vitaminB6: 0.19,
    calcium: 215.0, iron: 2.32, potassium: 611.0,
    magnesium: 55.0, sodium: 20.0, zinc: 0.9,
  ),

  'moringa_leaves': BaseNutrition(
    calories: 64, protein: 9.4, carbs: 8.3, fats: 1.4, fiber: 2.0,
    isHealthy: true,
    vitaminA: 378.0, vitaminC: 51.7, vitaminB6: 1.2,
    calcium: 185.0, iron: 4.0, potassium: 337.0,
    magnesium: 42.0, sodium: 9.0, zinc: 0.6,
  ),

  'gongura_leaves': BaseNutrition(
    calories: 22, protein: 2.0, carbs: 3.2, fats: 0.5, fiber: 2.1,
    isHealthy: true,
    vitaminA: 125.0, vitaminC: 48.0, vitaminB6: 0.15,
    calcium: 70.0, iron: 2.8, potassium: 390.0,
    magnesium: 35.0, sodium: 15.0, zinc: 0.5,
  ),

  'methi': BaseNutrition(
    calories: 49, protein: 4.4, carbs: 6.0, fats: 0.9, fiber: 3.9,
    isHealthy: true,
    vitaminA: 150.0, vitaminC: 52.0, vitaminB6: 0.2,
    calcium: 395.0, iron: 1.9, potassium: 450.0,
    magnesium: 55.0, sodium: 20.0, zinc: 0.8,
  ),

  'sarson_saag': BaseNutrition(
    calories: 85, protein: 3.5, carbs: 8.0, fats: 4.5, fiber: 3.5,
    isHealthy: true,
    vitaminA: 480.0, vitaminC: 45.0, vitaminB6: 0.2,
    calcium: 140.0, iron: 2.2, potassium: 360.0,
    magnesium: 38.0, sodium: 280.0, zinc: 0.8,
  ),

  'curry_leaves': BaseNutrition(
    calories: 108, protein: 6.1, carbs: 18.7, fats: 1.0, fiber: 6.4,
    isHealthy: true,
    vitaminA: 420.0, vitaminC: 4.0, vitaminB6: 0.2,
    calcium: 830.0, iron: 0.93, potassium: 450.0,
    magnesium: 60.0, sodium: 10.0, zinc: 0.8,
  ),

  'coriander_leaves': BaseNutrition(
    calories: 23, protein: 2.1, carbs: 3.7, fats: 0.5, fiber: 2.8,
    isHealthy: true,
    vitaminA: 337.0, vitaminC: 27.0, vitaminB6: 0.15,
    calcium: 67.0, iron: 1.77, potassium: 521.0,
    magnesium: 26.0, sodium: 46.0, zinc: 0.5,
  ),

  'mint_leaves': BaseNutrition(
    calories: 44, protein: 3.3, carbs: 8.4, fats: 0.7, fiber: 6.8,
    isHealthy: true,
    vitaminA: 212.0, vitaminC: 31.8, vitaminB6: 0.16,
    calcium: 243.0, iron: 5.08, potassium: 569.0,
    magnesium: 80.0, sodium: 31.0, zinc: 1.11,
  ),

  'kale': BaseNutrition(
    calories: 49, protein: 4.3, carbs: 8.8, fats: 0.9, fiber: 3.6,
    isHealthy: true,
    vitaminA: 500.0, vitaminC: 120.0, vitaminB6: 0.27,
    calcium: 150.0, iron: 1.47, potassium: 491.0,
    magnesium: 47.0, sodium: 38.0, zinc: 0.56,
  ),

  'bathua': BaseNutrition(
    calories: 43, protein: 4.2, carbs: 7.3, fats: 0.8, fiber: 4.0,
    isHealthy: true,
    vitaminA: 580.0, vitaminC: 35.0, vitaminB6: 0.22,
    calcium: 280.0, iron: 4.2, potassium: 420.0,
    magnesium: 45.0, sodium: 30.0, zinc: 0.7,
  ),

  'malabar_spinach': BaseNutrition(
    calories: 19, protein: 1.8, carbs: 3.4, fats: 0.3, fiber: 2.1,
    isHealthy: true,
    vitaminA: 400.0, vitaminC: 102.0, vitaminB6: 0.24,
    calcium: 109.0, iron: 1.2, potassium: 510.0,
    magnesium: 65.0, sodium: 24.0, zinc: 0.43,
  ),

  // ──────────── FRUIT SALADS & CUSTARDS ────────────

  'fruit_custard': BaseNutrition(
    calories: 115, protein: 2.8, carbs: 21.0, fats: 2.2, fiber: 1.4,
    isHealthy: true,
    vitaminA: 45.0, vitaminC: 18.0, vitaminB6: 0.08,
    calcium: 95.0, iron: 0.4, potassium: 240.0,
    magnesium: 18.0, sodium: 55.0, zinc: 0.35,
  ),

  'fruit_cream': BaseNutrition(
    calories: 165, protein: 2.2, carbs: 22.0, fats: 8.0, fiber: 1.5,
    isHealthy: false,
    vitaminA: 65.0, vitaminC: 20.0, vitaminB6: 0.09,
    calcium: 75.0, iron: 0.45, potassium: 220.0,
    magnesium: 16.0, sodium: 40.0, zinc: 0.3,
  ),

  'sprouts_fruit_salad': BaseNutrition(
    calories: 72, protein: 4.5, carbs: 13.5, fats: 0.6, fiber: 3.8,
    isHealthy: true,
    vitaminA: 40.0, vitaminC: 35.0, vitaminB6: 0.18,
    calcium: 45.0, iron: 1.8, potassium: 310.0,
    magnesium: 38.0, sodium: 15.0, zinc: 0.9,
  ),

  'fruit_chaat': BaseNutrition(
    calories: 75, protein: 1.2, carbs: 18.0, fats: 0.4, fiber: 2.5,
    isHealthy: true,
    vitaminA: 55.0, vitaminC: 28.0, vitaminB6: 0.12,
    calcium: 25.0, iron: 0.6, potassium: 260.0,
    magnesium: 20.0, sodium: 85.0, zinc: 0.3,
  ),

  // ──────────── SWEETS & MITHAI ────────────

  'rasmalai': BaseNutrition(
    calories: 180, protein: 6.0, carbs: 22.0, fats: 7.8, fiber: 0.2,
    isHealthy: false,
    vitaminA: 45.0, vitaminC: 1.2, vitaminB6: 0.06,
    calcium: 160.0, iron: 0.4, potassium: 180.0,
    magnesium: 18.0, sodium: 65.0, zinc: 0.7,
  ),

  'gajar_ka_halwa': BaseNutrition(
    calories: 240, protein: 4.5, carbs: 32.0, fats: 11.0, fiber: 2.2,
    isHealthy: false,
    vitaminA: 420.0, vitaminC: 4.0, vitaminB6: 0.1,
    calcium: 95.0, iron: 0.8, potassium: 260.0,
    magnesium: 22.0, sodium: 70.0, zinc: 0.6,
  ),

  'motichoor_ladoo': BaseNutrition(
    calories: 410, protein: 5.0, carbs: 62.0, fats: 16.5, fiber: 1.8,
    isHealthy: false,
    vitaminA: 25.0, vitaminC: 0.0, vitaminB6: 0.08,
    calcium: 35.0, iron: 1.2, potassium: 110.0,
    magnesium: 28.0, sodium: 30.0, zinc: 0.7,
  ),

  'soan_papdi': BaseNutrition(
    calories: 490, protein: 6.5, carbs: 66.0, fats: 22.5, fiber: 2.0,
    isHealthy: false,
    vitaminA: 20.0, vitaminC: 0.0, vitaminB6: 0.06,
    calcium: 40.0, iron: 1.4, potassium: 130.0,
    magnesium: 30.0, sodium: 25.0, zinc: 0.8,
  ),

  'rice_kheer': BaseNutrition(
    calories: 145, protein: 3.8, carbs: 24.0, fats: 4.2, fiber: 0.4,
    isHealthy: true,
    vitaminA: 35.0, vitaminC: 0.8, vitaminB6: 0.06,
    calcium: 110.0, iron: 0.4, potassium: 170.0,
    magnesium: 18.0, sodium: 50.0, zinc: 0.5,
  ),

  'semiya_payasam': BaseNutrition(
    calories: 155, protein: 3.6, carbs: 26.0, fats: 4.5, fiber: 0.6,
    isHealthy: true,
    vitaminA: 30.0, vitaminC: 0.5, vitaminB6: 0.05,
    calcium: 105.0, iron: 0.5, potassium: 160.0,
    magnesium: 16.0, sodium: 45.0, zinc: 0.5,
  ),

  'malai_kulfi': BaseNutrition(
    calories: 215, protein: 5.2, carbs: 25.0, fats: 10.8, fiber: 0.2,
    isHealthy: false,
    vitaminA: 55.0, vitaminC: 1.0, vitaminB6: 0.08,
    calcium: 180.0, iron: 0.5, potassium: 210.0,
    magnesium: 22.0, sodium: 70.0, zinc: 0.8,
  ),

  'rabdi': BaseNutrition(
    calories: 280, protein: 7.5, carbs: 30.0, fats: 14.5, fiber: 0.0,
    isHealthy: false,
    vitaminA: 75.0, vitaminC: 1.5, vitaminB6: 0.1,
    calcium: 240.0, iron: 0.5, potassium: 280.0,
    magnesium: 28.0, sodium: 95.0, zinc: 1.1,
  ),

  'modak': BaseNutrition(
    calories: 220, protein: 3.2, carbs: 38.0, fats: 6.5, fiber: 2.4,
    isHealthy: true,
    vitaminA: 10.0, vitaminC: 1.2, vitaminB6: 0.08,
    calcium: 35.0, iron: 1.6, potassium: 170.0,
    magnesium: 25.0, sodium: 40.0, zinc: 0.7,
  ),

  'kaju_katli': BaseNutrition(
    calories: 420, protein: 9.0, carbs: 55.0, fats: 18.0, fiber: 2.0,
    isHealthy: false,
    vitaminA: 5.0, vitaminC: 0.2, vitaminB6: 0.1,
    calcium: 45.0, iron: 2.2, potassium: 240.0,
    magnesium: 80.0, sodium: 20.0, zinc: 1.8,
  ),

  'mysore_pak': BaseNutrition(
    calories: 520, protein: 5.0, carbs: 52.0, fats: 32.0, fiber: 1.5,
    isHealthy: false,
    vitaminA: 35.0, vitaminC: 0.0, vitaminB6: 0.05,
    calcium: 30.0, iron: 1.1, potassium: 120.0,
    magnesium: 25.0, sodium: 25.0, zinc: 0.6,
  ),

  'vanilla_ice_cream': BaseNutrition(
    calories: 207, protein: 3.5, carbs: 24.0, fats: 11.0, fiber: 0.7,
    isHealthy: false,
    vitaminA: 80.0, vitaminC: 0.6, vitaminB6: 0.05,
    calcium: 128.0, iron: 0.2, potassium: 199.0,
    magnesium: 14.0, sodium: 80.0, zinc: 0.5,
  ),

  'chocolate_brownie': BaseNutrition(
    calories: 405, protein: 5.0, carbs: 52.0, fats: 20.0, fiber: 2.8,
    isHealthy: false,
    vitaminA: 30.0, vitaminC: 0.0, vitaminB6: 0.06,
    calcium: 45.0, iron: 2.2, potassium: 190.0,
    magnesium: 45.0, sodium: 180.0, zinc: 1.0,
  ),

  // ──────────── HOTS / NAMKEEN ────────────

  'madras_mixture': BaseNutrition(
    calories: 535, protein: 12.0, carbs: 48.0, fats: 33.0, fiber: 5.2,
    isHealthy: false,
    vitaminA: 20.0, vitaminC: 1.5, vitaminB6: 0.15,
    calcium: 65.0, iron: 3.2, potassium: 310.0,
    magnesium: 52.0, sodium: 620.0, zinc: 1.6,
  ),

  'ribbon_pakoda': BaseNutrition(
    calories: 515, protein: 8.5, carbs: 54.0, fats: 29.5, fiber: 3.8,
    isHealthy: false,
    vitaminA: 15.0, vitaminC: 0.8, vitaminB6: 0.1,
    calcium: 48.0, iron: 2.5, potassium: 220.0,
    magnesium: 38.0, sodium: 540.0, zinc: 1.2,
  ),

  'chekkalu': BaseNutrition(
    calories: 495, protein: 7.5, carbs: 58.0, fats: 26.0, fiber: 3.2,
    isHealthy: false,
    vitaminA: 10.0, vitaminC: 1.0, vitaminB6: 0.1,
    calcium: 42.0, iron: 2.0, potassium: 190.0,
    magnesium: 32.0, sodium: 490.0, zinc: 1.1,
  ),

  'kara_boondi': BaseNutrition(
    calories: 540, protein: 11.5, carbs: 46.0, fats: 35.0, fiber: 4.5,
    isHealthy: false,
    vitaminA: 25.0, vitaminC: 1.2, vitaminB6: 0.14,
    calcium: 55.0, iron: 2.8, potassium: 280.0,
    magnesium: 45.0, sodium: 680.0, zinc: 1.4,
  ),

  'potato_chips': BaseNutrition(
    calories: 536, protein: 7.0, carbs: 53.0, fats: 34.0, fiber: 4.4,
    isHealthy: false,
    vitaminA: 0.0, vitaminC: 15.0, vitaminB6: 0.45,
    calcium: 24.0, iron: 1.63, potassium: 1275.0,
    magnesium: 65.0, sodium: 525.0, zinc: 1.1,
  ),

  'masala_peanuts': BaseNutrition(
    calories: 585, protein: 22.0, carbs: 22.0, fats: 45.0, fiber: 7.5,
    isHealthy: true,
    vitaminA: 15.0, vitaminC: 2.0, vitaminB6: 0.28,
    calcium: 85.0, iron: 3.8, potassium: 620.0,
    magnesium: 140.0, sodium: 580.0, zinc: 3.0,
  ),

  'poha_chivda': BaseNutrition(
    calories: 440, protein: 8.0, carbs: 68.0, fats: 16.0, fiber: 4.2,
    isHealthy: true,
    vitaminA: 10.0, vitaminC: 1.0, vitaminB6: 0.15,
    calcium: 45.0, iron: 4.5, potassium: 210.0,
    magnesium: 42.0, sodium: 420.0, zinc: 1.2,
  ),

  'bhakarwadi': BaseNutrition(
    calories: 490, protein: 9.5, carbs: 52.0, fats: 28.0, fiber: 4.8,
    isHealthy: false,
    vitaminA: 15.0, vitaminC: 1.2, vitaminB6: 0.12,
    calcium: 75.0, iron: 2.8, potassium: 240.0,
    magnesium: 48.0, sodium: 560.0, zinc: 1.3,
  ),

  'namak_para': BaseNutrition(
    calories: 510, protein: 8.0, carbs: 56.0, fats: 29.0, fiber: 2.2,
    isHealthy: false,
    vitaminA: 0.0, vitaminC: 0.0, vitaminB6: 0.06,
    calcium: 25.0, iron: 1.8, potassium: 110.0,
    magnesium: 22.0, sodium: 520.0, zinc: 0.8,
  ),

  'murukku': BaseNutrition(
    calories: 510, protein: 8.0, carbs: 56.0, fats: 28.0, fiber: 3.5,
    isHealthy: false,
    vitaminA: 10.0, vitaminC: 0.8, vitaminB6: 0.1,
    calcium: 45.0, iron: 2.2, potassium: 210.0,
    magnesium: 35.0, sodium: 510.0, zinc: 1.1,
  ),

  'banana_chips': BaseNutrition(
    calories: 519, protein: 2.3, carbs: 58.0, fats: 33.0, fiber: 7.7,
    isHealthy: false,
    vitaminA: 8.0, vitaminC: 6.0, vitaminB6: 0.26,
    calcium: 18.0, iron: 1.25, potassium: 536.0,
    magnesium: 76.0, sodium: 290.0, zinc: 0.75,
  ),

  // ──────────── STREET SNACKS & CHAAT ────────────

  'sev_puri': BaseNutrition(
    calories: 195, protein: 4.5, carbs: 26.0, fats: 8.5, fiber: 2.5,
    isHealthy: true,
    vitaminA: 35.0, vitaminC: 12.0, vitaminB6: 0.14,
    calcium: 45.0, iron: 1.6, potassium: 210.0,
    magnesium: 25.0, sodium: 480.0, zinc: 0.8,
  ),

  'aloo_tikki_chaat': BaseNutrition(
    calories: 165, protein: 4.8, carbs: 24.0, fats: 6.0, fiber: 2.8,
    isHealthy: true,
    vitaminA: 40.0, vitaminC: 15.0, vitaminB6: 0.2,
    calcium: 70.0, iron: 1.8, potassium: 280.0,
    magnesium: 32.0, sodium: 520.0, zinc: 0.9,
  ),

  'dahi_vada': BaseNutrition(
    calories: 140, protein: 5.5, carbs: 16.5, fats: 6.2, fiber: 1.8,
    isHealthy: true,
    vitaminA: 45.0, vitaminC: 4.0, vitaminB6: 0.12,
    calcium: 120.0, iron: 1.4, potassium: 230.0,
    magnesium: 30.0, sodium: 390.0, zinc: 0.95,
  ),

  'mysore_bonda': BaseNutrition(
    calories: 275, protein: 6.0, carbs: 34.0, fats: 13.0, fiber: 1.8,
    isHealthy: false,
    vitaminA: 15.0, vitaminC: 2.5, vitaminB6: 0.1,
    calcium: 55.0, iron: 1.6, potassium: 180.0,
    magnesium: 24.0, sodium: 380.0, zinc: 0.8,
  ),

  'punugulu': BaseNutrition(
    calories: 260, protein: 5.2, carbs: 35.0, fats: 11.5, fiber: 1.5,
    isHealthy: false,
    vitaminA: 10.0, vitaminC: 3.0, vitaminB6: 0.08,
    calcium: 40.0, iron: 1.4, potassium: 160.0,
    magnesium: 20.0, sodium: 360.0, zinc: 0.75,
  ),

  'veg_puff': BaseNutrition(
    calories: 295, protein: 5.5, carbs: 32.0, fats: 16.5, fiber: 2.5,
    isHealthy: false,
    vitaminA: 35.0, vitaminC: 6.0, vitaminB6: 0.15,
    calcium: 35.0, iron: 1.8, potassium: 190.0,
    magnesium: 22.0, sodium: 420.0, zinc: 0.9,
  ),

  'egg_puff': BaseNutrition(
    calories: 310, protein: 8.5, carbs: 28.0, fats: 18.5, fiber: 1.5,
    isHealthy: false,
    vitaminA: 75.0, vitaminC: 2.5, vitaminB6: 0.14,
    calcium: 45.0, iron: 1.9, potassium: 170.0,
    magnesium: 20.0, sodium: 440.0, zinc: 1.1,
  ),

  'veg_momos': BaseNutrition(
    calories: 145, protein: 4.8, carbs: 26.0, fats: 2.5, fiber: 2.0,
    isHealthy: true,
    vitaminA: 30.0, vitaminC: 12.0, vitaminB6: 0.12,
    calcium: 35.0, iron: 1.3, potassium: 180.0,
    magnesium: 20.0, sodium: 380.0, zinc: 0.7,
  ),

  'french_fries': BaseNutrition(
    calories: 312, protein: 3.4, carbs: 41.0, fats: 15.0, fiber: 3.8,
    isHealthy: false,
    vitaminA: 0.0, vitaminC: 4.7, vitaminB6: 0.37,
    calcium: 18.0, iron: 0.81, potassium: 579.0,
    magnesium: 35.0, sodium: 210.0, zinc: 0.5,
  ),

  // ──────────── DRY FRUITS & NUTS ────────────

  'almonds': BaseNutrition(
    calories: 579, protein: 21.2, carbs: 21.6, fats: 49.9, fiber: 12.5,
    isHealthy: true,
    vitaminA: 1.0, vitaminC: 0.0, vitaminB6: 0.14,
    calcium: 269.0, iron: 3.71, potassium: 733.0,
    magnesium: 270.0, sodium: 1.0, zinc: 3.12,
  ),

  'walnuts': BaseNutrition(
    calories: 654, protein: 15.2, carbs: 13.7, fats: 65.2, fiber: 6.7,
    isHealthy: true,
    vitaminA: 2.0, vitaminC: 1.3, vitaminB6: 0.54,
    calcium: 98.0, iron: 2.91, potassium: 441.0,
    magnesium: 158.0, sodium: 2.0, zinc: 3.09,
  ),

  'cashews': BaseNutrition(
    calories: 553, protein: 18.2, carbs: 30.2, fats: 43.8, fiber: 3.3,
    isHealthy: true,
    vitaminA: 0.0, vitaminC: 0.5, vitaminB6: 0.42,
    calcium: 37.0, iron: 6.68, potassium: 660.0,
    magnesium: 292.0, sodium: 12.0, zinc: 5.78,
  ),

  'pistachios': BaseNutrition(
    calories: 562, protein: 20.2, carbs: 27.2, fats: 45.3, fiber: 10.6,
    isHealthy: true,
    vitaminA: 21.0, vitaminC: 5.6, vitaminB6: 1.7,
    calcium: 105.0, iron: 3.92, potassium: 1025.0,
    magnesium: 121.0, sodium: 1.0, zinc: 2.2,
  ),

  'raisins': BaseNutrition(
    calories: 299, protein: 3.1, carbs: 79.2, fats: 0.5, fiber: 3.7,
    isHealthy: true,
    vitaminA: 0.0, vitaminC: 2.3, vitaminB6: 0.17,
    calcium: 50.0, iron: 1.88, potassium: 749.0,
    magnesium: 32.0, sodium: 11.0, zinc: 0.22,
  ),

  'black_raisins': BaseNutrition(
    calories: 285, protein: 2.8, carbs: 74.0, fats: 0.4, fiber: 4.2,
    isHealthy: true,
    vitaminA: 0.0, vitaminC: 3.0, vitaminB6: 0.19,
    calcium: 62.0, iron: 3.2, potassium: 780.0,
    magnesium: 35.0, sodium: 14.0, zinc: 0.35,
  ),

  'dried_figs': BaseNutrition(
    calories: 249, protein: 3.3, carbs: 63.9, fats: 0.9, fiber: 9.8,
    isHealthy: true,
    vitaminA: 0.0, vitaminC: 1.2, vitaminB6: 0.11,
    calcium: 162.0, iron: 2.03, potassium: 680.0,
    magnesium: 68.0, sodium: 10.0, zinc: 0.55,
  ),

  'dates': BaseNutrition(
    calories: 277, protein: 1.8, carbs: 75.0, fats: 0.2, fiber: 6.7,
    isHealthy: true,
    vitaminA: 7.0, vitaminC: 0.0, vitaminB6: 0.25,
    calcium: 64.0, iron: 1.02, potassium: 696.0,
    magnesium: 54.0, sodium: 1.0, zinc: 0.44,
  ),

  'dry_dates': BaseNutrition(
    calories: 315, protein: 2.5, carbs: 80.0, fats: 0.4, fiber: 8.0,
    isHealthy: true,
    vitaminA: 5.0, vitaminC: 0.0, vitaminB6: 0.22,
    calcium: 80.0, iron: 2.2, potassium: 750.0,
    magnesium: 58.0, sodium: 2.0, zinc: 0.5,
  ),

  'dried_apricots': BaseNutrition(
    calories: 241, protein: 3.4, carbs: 62.6, fats: 0.5, fiber: 7.3,
    isHealthy: true,
    vitaminA: 180.0, vitaminC: 1.0, vitaminB6: 0.14,
    calcium: 55.0, iron: 2.66, potassium: 1162.0,
    magnesium: 32.0, sodium: 10.0, zinc: 0.39,
  ),

  'prunes': BaseNutrition(
    calories: 240, protein: 2.2, carbs: 63.9, fats: 0.4, fiber: 7.1,
    isHealthy: true,
    vitaminA: 39.0, vitaminC: 0.6, vitaminB6: 0.21,
    calcium: 43.0, iron: 0.93, potassium: 732.0,
    magnesium: 41.0, sodium: 2.0, zinc: 0.44,
  ),

  'dried_cranberries': BaseNutrition(
    calories: 308, protein: 0.2, carbs: 82.4, fats: 1.4, fiber: 5.7,
    isHealthy: true,
    vitaminA: 2.0, vitaminC: 0.2, vitaminB6: 0.04,
    calcium: 10.0, iron: 0.53, potassium: 49.0,
    magnesium: 5.0, sodium: 3.0, zinc: 0.11,
  ),

  'pine_nuts': BaseNutrition(
    calories: 673, protein: 13.7, carbs: 13.1, fats: 68.4, fiber: 3.7,
    isHealthy: true,
    vitaminA: 1.0, vitaminC: 0.8, vitaminB6: 0.09,
    calcium: 16.0, iron: 5.53, potassium: 597.0,
    magnesium: 251.0, sodium: 2.0, zinc: 6.45,
  ),

  'hazelnuts': BaseNutrition(
    calories: 628, protein: 15.0, carbs: 16.7, fats: 60.8, fiber: 9.7,
    isHealthy: true,
    vitaminA: 1.0, vitaminC: 6.3, vitaminB6: 0.56,
    calcium: 114.0, iron: 4.7, potassium: 680.0,
    magnesium: 163.0, sodium: 0.0, zinc: 2.45,
  ),

  'brazil_nuts': BaseNutrition(
    calories: 659, protein: 14.3, carbs: 12.3, fats: 67.1, fiber: 7.5,
    isHealthy: true,
    vitaminA: 0.0, vitaminC: 0.7, vitaminB6: 0.1,
    calcium: 160.0, iron: 2.43, potassium: 659.0,
    magnesium: 376.0, sodium: 3.0, zinc: 4.06,
  ),

  'pecan_nuts': BaseNutrition(
    calories: 691, protein: 9.2, carbs: 13.9, fats: 72.0, fiber: 9.6,
    isHealthy: true,
    vitaminA: 3.0, vitaminC: 1.1, vitaminB6: 0.21,
    calcium: 70.0, iron: 2.53, potassium: 410.0,
    magnesium: 121.0, sodium: 0.0, zinc: 4.53,
  ),

  'roasted_makhana': BaseNutrition(
    calories: 347, protein: 9.7, carbs: 76.9, fats: 1.5, fiber: 7.6,
    isHealthy: true,
    vitaminA: 0.0, vitaminC: 0.0, vitaminB6: 0.18,
    calcium: 60.0, iron: 1.4, potassium: 500.0,
    magnesium: 65.0, sodium: 15.0, zinc: 1.1,
  ),

  'mixed_dry_fruits': BaseNutrition(
    calories: 540, protein: 16.5, carbs: 35.0, fats: 42.0, fiber: 8.5,
    isHealthy: true,
    vitaminA: 10.0, vitaminC: 2.0, vitaminB6: 0.35,
    calcium: 140.0, iron: 3.4, potassium: 720.0,
    magnesium: 210.0, sodium: 10.0, zinc: 3.0,
  ),
};
