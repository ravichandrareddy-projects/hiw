// lib/core/serving_catalog.dart
// Comprehensive Serving Catalog & Smart Contextual Add-ons for all 336k+ Food Items.
// Authentically mapped to real-world eating habits (chutneys, regional pickles, extra ghee, extra oils, accompaniments).

import 'food_nutrition_database.dart';

class ServingSizeOption {
  final String label;
  final double multiplier;
  final int defaultWeightG;

  const ServingSizeOption({
    required this.label,
    required this.multiplier,
    required this.defaultWeightG,
  });
}

class CatalogAddonOption {
  final String id;
  final String label;
  final int calories;
  final double protein;
  final double carbs;
  final double fats;
  final double fiber;
  final String category;

  const CatalogAddonOption({
    required this.id,
    required this.label,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fats,
    required this.fiber,
    this.category = 'Sides & Extras',
  });
}

class FoodServingSpec {
  final String foodType;
  final String unitName;
  final String countLabel;
  final List<int> countOptions;
  final List<ServingSizeOption> sizeOptions;
  final List<CatalogAddonOption> contextualAddons;
  final int baseWeightG;

  const FoodServingSpec({
    required this.foodType,
    required this.unitName,
    required this.countLabel,
    required this.countOptions,
    required this.sizeOptions,
    required this.contextualAddons,
    required this.baseWeightG,
  });
}

class ServingCatalog {
  static FoodServingSpec getSpec(String foodName, {FoodNutritionRecord? record}) {
    final lower = foodName.toLowerCase();

    // 1. DOSA / UTTHAPPAM / PESARATTU
    if (lower.contains('dosa') || lower.contains('dosai') || lower.contains('pesarattu') || lower.contains('utthappam') || lower.contains('uttapam') || lower.contains('adai')) {
      return const FoodServingSpec(
        foodType: 'dosa',
        unitName: 'dosa',
        countLabel: 'Number of Dosas',
        countOptions: [1, 2, 3, 4, 5, 6],
        baseWeightG: 120,
        sizeOptions: [
          ServingSizeOption(label: 'Small / Set Dosa (70g)', multiplier: 0.65, defaultWeightG: 70),
          ServingSizeOption(label: 'Medium Standard (120g)', multiplier: 1.0, defaultWeightG: 120),
          ServingSizeOption(label: 'Large / Paper Roast (180g)', multiplier: 1.5, defaultWeightG: 180),
        ],
        contextualAddons: [
          // Chutneys
          CatalogAddonOption(id: 'coconut_chutney', label: 'Fresh Coconut Chutney (2 tbsp)', calories: 45, protein: 0.8, carbs: 2.2, fats: 4.0, fiber: 1.0, category: 'Chutneys'),
          CatalogAddonOption(id: 'peanut_chutney', label: 'Roasted Peanut (Palli) Chutney', calories: 65, protein: 2.8, carbs: 3.0, fats: 5.2, fiber: 1.2, category: 'Chutneys'),
          CatalogAddonOption(id: 'tomato_chutney', label: 'Spicy Tomato Onion Chutney', calories: 35, protein: 0.7, carbs: 4.8, fats: 1.5, fiber: 0.8, category: 'Chutneys'),
          CatalogAddonOption(id: 'allam_chutney', label: 'Allam (Ginger) Chutney', calories: 38, protein: 0.5, carbs: 7.5, fats: 0.8, fiber: 0.6, category: 'Chutneys'),
          CatalogAddonOption(id: 'pudina_chutney', label: 'Pudina Mint Coriander Chutney', calories: 22, protein: 0.8, carbs: 2.5, fats: 0.9, fiber: 1.1, category: 'Chutneys'),

          // Ghee & Oils
          CatalogAddonOption(id: 'desi_ghee', label: 'Pure Desi Ghee (1 tsp)', calories: 45, protein: 0.0, carbs: 0.0, fats: 5.0, fiber: 0.0, category: 'Ghee & Oils'),
          CatalogAddonOption(id: 'extra_ghee_2tsp', label: 'Crispy Roast Ghee (2 tsp)', calories: 90, protein: 0.0, carbs: 0.0, fats: 10.0, fiber: 0.0, category: 'Ghee & Oils'),
          CatalogAddonOption(id: 'extra_oil', label: 'Extra Oil (1 tsp)', calories: 40, protein: 0.0, carbs: 0.0, fats: 4.5, fiber: 0.0, category: 'Ghee & Oils'),
          CatalogAddonOption(id: 'ghee_karam_podi', label: 'Ghee Karam Podi (Gunpowder)', calories: 52, protein: 1.5, carbs: 2.8, fats: 3.8, fiber: 1.2, category: 'Ghee & Oils'),
          CatalogAddonOption(id: 'white_butter', label: 'Fresh White Butter (Makhan)', calories: 55, protein: 0.2, carbs: 0.1, fats: 6.0, fiber: 0.0, category: 'Ghee & Oils'),

          // Pickles & Sides
          CatalogAddonOption(id: 'sambar', label: 'Authentic Piping Hot Sambar', calories: 65, protein: 3.2, carbs: 9.5, fats: 1.8, fiber: 2.2, category: 'Stews & Sides'),
          CatalogAddonOption(id: 'potato_masala', label: 'Aloo Potato Masala Stuffing', calories: 90, protein: 2.0, carbs: 14.5, fats: 3.0, fiber: 1.8, category: 'Stews & Sides'),
          CatalogAddonOption(id: 'mango_pickle', label: 'Avakaya Cut Mango Pickle', calories: 22, protein: 0.3, carbs: 1.5, fats: 1.8, fiber: 0.4, category: 'Pickles'),
          CatalogAddonOption(id: 'lemon_pickle', label: 'Tangy Lemon (Nimmakaya) Pickle', calories: 15, protein: 0.2, carbs: 1.8, fats: 0.8, fiber: 0.5, category: 'Pickles'),
          CatalogAddonOption(id: 'gongura_pickle', label: 'Andhra Gongura Pickle', calories: 28, protein: 0.6, carbs: 1.8, fats: 2.2, fiber: 0.8, category: 'Pickles'),
        ],
      );
    }

    // 2. IDLI / VADA / UPMA / PONGAL
    final isStreetVada = lower.contains('dahi vada') || lower.contains('vada pav') || lower.contains('batata vada') || lower.contains('mirchi vada') || lower.contains('dahi bhalla');
    final isTiffinVada = (lower.contains('vada') || lower.contains('vadai')) && !isStreetVada;
    if (lower.contains('idli') || lower.contains('idly') || isTiffinVada || lower.contains('upma') || lower.contains('pongal') || lower.contains('kichadi')) {
      final isVada = isTiffinVada;
      final isUpma = lower.contains('upma') || lower.contains('pongal');
      return FoodServingSpec(
        foodType: isVada ? 'vada' : (isUpma ? 'upma' : 'idli'),
        unitName: isUpma ? 'bowl' : (isVada ? 'vada' : 'idli'),
        countLabel: isUpma ? 'Number of Bowls' : (isVada ? 'Number of Vadas' : 'Number of Idlis'),
        countOptions: isUpma ? const [1, 2, 3, 4] : const [1, 2, 3, 4, 5, 6],
        baseWeightG: isVada ? 70 : (isUpma ? 180 : 60),
        sizeOptions: isUpma
            ? const [
                ServingSizeOption(label: 'Small Bowl (120g)', multiplier: 0.67, defaultWeightG: 120),
                ServingSizeOption(label: 'Standard Bowl (180g)', multiplier: 1.0, defaultWeightG: 180),
                ServingSizeOption(label: 'Generous Plate (260g)', multiplier: 1.45, defaultWeightG: 260),
              ]
            : [
                ServingSizeOption(label: isVada ? 'Small Medu Vada (50g)' : 'Mini Button Idlis (10 pcs)', multiplier: 0.7, defaultWeightG: 50),
                const ServingSizeOption(label: 'Standard Piece (60g)', multiplier: 1.0, defaultWeightG: 60),
                const ServingSizeOption(label: 'Large / Thatte Idli (120g)', multiplier: 2.0, defaultWeightG: 120),
              ],
        contextualAddons: const [
          // Chutneys
          CatalogAddonOption(id: 'coconut_chutney', label: 'Fresh Coconut Chutney', calories: 45, protein: 0.8, carbs: 2.2, fats: 4.0, fiber: 1.0, category: 'Chutneys'),
          CatalogAddonOption(id: 'peanut_chutney', label: 'Roasted Peanut Chutney', calories: 65, protein: 2.8, carbs: 3.0, fats: 5.2, fiber: 1.2, category: 'Chutneys'),
          CatalogAddonOption(id: 'tomato_chutney', label: 'Tangy Tomato Chutney', calories: 35, protein: 0.7, carbs: 4.8, fats: 1.5, fiber: 0.8, category: 'Chutneys'),
          CatalogAddonOption(id: 'allam_chutney', label: 'Allam Ginger Chutney', calories: 38, protein: 0.5, carbs: 7.5, fats: 0.8, fiber: 0.6, category: 'Chutneys'),

          // Ghee & Oils
          CatalogAddonOption(id: 'desi_ghee', label: 'Hot Desi Ghee Dollop (1 tsp)', calories: 45, protein: 0.0, carbs: 0.0, fats: 5.0, fiber: 0.0, category: 'Ghee & Oils'),
          CatalogAddonOption(id: 'extra_ghee_2tsp', label: 'Melted Ghee Bath (2 tsp)', calories: 90, protein: 0.0, carbs: 0.0, fats: 10.0, fiber: 0.0, category: 'Ghee & Oils'),
          CatalogAddonOption(id: 'ghee_karam_podi', label: 'Gunpowder Podi with Ghee', calories: 52, protein: 1.5, carbs: 2.8, fats: 3.8, fiber: 1.2, category: 'Ghee & Oils'),
          CatalogAddonOption(id: 'extra_oil', label: 'Extra Oil (1 tsp)', calories: 40, protein: 0.0, carbs: 0.0, fats: 4.5, fiber: 0.0, category: 'Ghee & Oils'),

          // Stews & Pickles
          CatalogAddonOption(id: 'sambar', label: 'Authentic Vegetable Sambar', calories: 65, protein: 3.2, carbs: 9.5, fats: 1.8, fiber: 2.2, category: 'Stews & Sides'),
          CatalogAddonOption(id: 'mango_pickle', label: 'Mango Achaar / Avakaya', calories: 22, protein: 0.3, carbs: 1.5, fats: 1.8, fiber: 0.4, category: 'Pickles'),
          CatalogAddonOption(id: 'lemon_pickle', label: 'Lemon Pickle', calories: 15, protein: 0.2, carbs: 1.8, fats: 0.8, fiber: 0.5, category: 'Pickles'),
          CatalogAddonOption(id: 'gongura_pickle', label: 'Gongura Pachadi', calories: 28, protein: 0.6, carbs: 1.8, fats: 2.2, fiber: 0.8, category: 'Pickles'),
        ],
      );
    }

    // 3. ROTI / CHAPATI / NAAN / PARATHA / PURI / BHATURE
    if (lower.contains('roti') || lower.contains('chapati') || lower.contains('naan') || lower.contains('paratha') || lower.contains('phulka') || lower.contains('kulcha') || lower.contains('bhature') || lower.contains('poori') || (lower.contains('puri') && !lower.contains('pani puri') && !lower.contains('sev puri') && !lower.contains('bhel') && !lower.contains('dahi puri') && !lower.contains('chaat'))) {
      final isPuri = lower.contains('bhature') || lower.contains('poori') || (lower.contains('puri') && !lower.contains('pani puri') && !lower.contains('sev puri') && !lower.contains('bhel') && !lower.contains('dahi puri') && !lower.contains('chaat'));
      return FoodServingSpec(
        foodType: 'bread',
        unitName: isPuri ? 'puri' : 'piece',
        countLabel: isPuri ? 'Number of Puris' : 'Number of Breads',
        countOptions: const [1, 2, 3, 4, 5, 6, 8],
        baseWeightG: isPuri ? 40 : 50,
        sizeOptions: const [
          ServingSizeOption(label: 'Small / Phulka (30g)', multiplier: 0.65, defaultWeightG: 30),
          ServingSizeOption(label: 'Medium Chapati (50g)', multiplier: 1.0, defaultWeightG: 50),
          ServingSizeOption(label: 'Large / Stuffed Paratha (100g)', multiplier: 2.0, defaultWeightG: 100),
        ],
        contextualAddons: const [
          // Ghee & Oils
          CatalogAddonOption(id: 'desi_ghee', label: 'Pure Desi Ghee Spread (1 tsp)', calories: 45, protein: 0.0, carbs: 0.0, fats: 5.0, fiber: 0.0, category: 'Ghee & Oils'),
          CatalogAddonOption(id: 'extra_ghee_2tsp', label: 'Generous Ghee Coat (2 tsp)', calories: 90, protein: 0.0, carbs: 0.0, fats: 10.0, fiber: 0.0, category: 'Ghee & Oils'),
          CatalogAddonOption(id: 'white_butter', label: 'Fresh White Butter (Makhan)', calories: 55, protein: 0.2, carbs: 0.1, fats: 6.0, fiber: 0.0, category: 'Ghee & Oils'),
          CatalogAddonOption(id: 'extra_oil', label: 'Extra Oil (1 tsp)', calories: 40, protein: 0.0, carbs: 0.0, fats: 4.5, fiber: 0.0, category: 'Ghee & Oils'),

          // Pickles (Diverse Selection)
          CatalogAddonOption(id: 'mango_pickle', label: 'Punjabi Mango Achaar', calories: 22, protein: 0.3, carbs: 1.5, fats: 1.8, fiber: 0.4, category: 'Pickles'),
          CatalogAddonOption(id: 'mixed_pickle', label: 'Mixed Vegetable Pickle', calories: 20, protein: 0.3, carbs: 1.6, fats: 1.5, fiber: 0.4, category: 'Pickles'),
          CatalogAddonOption(id: 'lemon_pickle', label: 'Spicy Lemon Pickle', calories: 15, protein: 0.2, carbs: 1.8, fats: 0.8, fiber: 0.5, category: 'Pickles'),
          CatalogAddonOption(id: 'garlic_pickle', label: 'Garlic (Lahsun) Pickle', calories: 25, protein: 0.5, carbs: 2.0, fats: 1.8, fiber: 0.3, category: 'Pickles'),
          CatalogAddonOption(id: 'chilli_pickle', label: 'Stuffed Green Chilli Pickle', calories: 18, protein: 0.4, carbs: 1.2, fats: 1.4, fiber: 0.5, category: 'Pickles'),

          // Sides & Dips
          CatalogAddonOption(id: 'curd', label: 'Fresh Dahi / Curd (1 bowl)', calories: 60, protein: 3.5, carbs: 4.5, fats: 3.2, fiber: 0.0, category: 'Stews & Sides'),
          CatalogAddonOption(id: 'boondi_raita', label: 'Crispy Boondi Raita', calories: 65, protein: 2.5, carbs: 7.0, fats: 3.2, fiber: 0.5, category: 'Stews & Sides'),
          CatalogAddonOption(id: 'dal_tadka_side', label: 'Yellow Dal Tadka Cup', calories: 75, protein: 4.0, carbs: 9.5, fats: 2.5, fiber: 2.2, category: 'Stews & Sides'),
          CatalogAddonOption(id: 'pudina_chutney', label: 'Green Mint Chutney', calories: 22, protein: 0.8, carbs: 2.5, fats: 0.9, fiber: 1.1, category: 'Chutneys'),
          CatalogAddonOption(id: 'onion_salad', label: 'Lachha Onion Salad with Lemon', calories: 15, protein: 0.4, carbs: 3.2, fats: 0.1, fiber: 0.7, category: 'Stews & Sides'),
        ],
      );
    }

    // 4. BIRYANI / PULAO / FRIED RICE / JEERA RICE
    if (lower.contains('biryani') || lower.contains('pulao') || lower.contains('pulav') || lower.contains('fried rice') || lower.contains('jeera rice') || lower.contains('ghee rice')) {
      return const FoodServingSpec(
        foodType: 'biryani',
        unitName: 'plate',
        countLabel: 'Serving Quantity / Plate',
        countOptions: [1, 2, 3, 4],
        baseWeightG: 350,
        sizeOptions: [
          ServingSizeOption(label: 'Half Plate (200g)', multiplier: 0.6, defaultWeightG: 200),
          ServingSizeOption(label: 'Standard Full Plate (350g)', multiplier: 1.0, defaultWeightG: 350),
          ServingSizeOption(label: 'Biryani Handi / Large (550g)', multiplier: 1.6, defaultWeightG: 550),
        ],
        contextualAddons: [
          // Raitas & Gravies
          CatalogAddonOption(id: 'raita', label: 'Cool Onion Cucumber Raita', calories: 38, protein: 2.0, carbs: 4.2, fats: 1.6, fiber: 0.6, category: 'Raitas & Gravies'),
          CatalogAddonOption(id: 'boondi_raita', label: 'Spiced Boondi Raita', calories: 65, protein: 2.5, carbs: 7.0, fats: 3.2, fiber: 0.5, category: 'Raitas & Gravies'),
          CatalogAddonOption(id: 'salan', label: 'Hyderabadi Mirchi Ka Salan', calories: 65, protein: 2.0, carbs: 4.0, fats: 5.0, fiber: 1.5, category: 'Raitas & Gravies'),

          // Ghee & Fats
          CatalogAddonOption(id: 'desi_ghee', label: 'Hot Desi Ghee Pour (1 tsp)', calories: 45, protein: 0.0, carbs: 0.0, fats: 5.0, fiber: 0.0, category: 'Ghee & Oils'),
          CatalogAddonOption(id: 'extra_ghee_2tsp', label: 'Rich Desi Ghee Pour (2 tsp)', calories: 90, protein: 0.0, carbs: 0.0, fats: 10.0, fiber: 0.0, category: 'Ghee & Oils'),
          CatalogAddonOption(id: 'extra_oil', label: 'Extra Oil (1 tsp)', calories: 40, protein: 0.0, carbs: 0.0, fats: 4.5, fiber: 0.0, category: 'Ghee & Oils'),

          // Extras & Pickles
          CatalogAddonOption(id: 'boiled_egg', label: 'Boiled Egg (1 whole)', calories: 78, protein: 6.3, carbs: 0.6, fats: 5.3, fiber: 0.0, category: 'Protein Extras'),
          CatalogAddonOption(id: 'birista', label: 'Crispy Fried Onions (Birista)', calories: 45, protein: 0.5, carbs: 4.0, fats: 3.2, fiber: 0.8, category: 'Sides & Extras'),
          CatalogAddonOption(id: 'papad', label: 'Roasted Urad Papad', calories: 35, protein: 2.5, carbs: 5.5, fats: 0.3, fiber: 1.0, category: 'Sides & Extras'),
          CatalogAddonOption(id: 'mango_pickle', label: 'Spicy Mango Achaar', calories: 22, protein: 0.3, carbs: 1.5, fats: 1.8, fiber: 0.4, category: 'Pickles'),
          CatalogAddonOption(id: 'lemon_pickle', label: 'Nimmakaya Lemon Pickle', calories: 15, protein: 0.2, carbs: 1.8, fats: 0.8, fiber: 0.5, category: 'Pickles'),
          CatalogAddonOption(id: 'onion_salad', label: 'Sliced Onion Rings & Lemon', calories: 15, protein: 0.4, carbs: 3.2, fats: 0.1, fiber: 0.7, category: 'Sides & Extras'),
        ],
      );
    }

    // 5. RICE (White Rice, Sambar Rice, Curd Rice, Dal Rice, Lemon Rice)
    if ((lower.contains('rice') || lower.contains('chawal') || lower.contains('bhat') || lower.contains('annam')) &&
        !lower.contains('chivda') && !lower.contains('cracker') && !lower.contains('mixture') && !lower.contains('kheer')) {
      return const FoodServingSpec(
        foodType: 'rice',
        unitName: 'plate',
        countLabel: 'Servings / Plates',
        countOptions: [1, 2, 3, 4],
        baseWeightG: 220,
        sizeOptions: [
          ServingSizeOption(label: 'Small Cup (140g)', multiplier: 0.65, defaultWeightG: 140),
          ServingSizeOption(label: 'Standard Plate (220g)', multiplier: 1.0, defaultWeightG: 220),
          ServingSizeOption(label: 'Large Plate (340g)', multiplier: 1.55, defaultWeightG: 340),
        ],
        contextualAddons: [
          // Ghee & Oils
          CatalogAddonOption(id: 'desi_ghee', label: 'Pure Cow Ghee Pour (1 tsp)', calories: 45, protein: 0.0, carbs: 0.0, fats: 5.0, fiber: 0.0, category: 'Ghee & Oils'),
          CatalogAddonOption(id: 'extra_ghee_2tsp', label: 'Double Desi Ghee (2 tsp)', calories: 90, protein: 0.0, carbs: 0.0, fats: 10.0, fiber: 0.0, category: 'Ghee & Oils'),
          CatalogAddonOption(id: 'extra_oil', label: 'Sesame / Gingelly Oil (1 tsp)', calories: 40, protein: 0.0, carbs: 0.0, fats: 4.5, fiber: 0.0, category: 'Ghee & Oils'),
          CatalogAddonOption(id: 'ghee_karam_podi', label: 'Kandi Podi / Gunpowder + Ghee', calories: 52, protein: 1.5, carbs: 2.8, fats: 3.8, fiber: 1.2, category: 'Ghee & Oils'),

          // Pickles (South & North Specialties)
          CatalogAddonOption(id: 'mango_pickle', label: 'Avakaya Cut Mango Pickle', calories: 22, protein: 0.3, carbs: 1.5, fats: 1.8, fiber: 0.4, category: 'Pickles'),
          CatalogAddonOption(id: 'gongura_pickle', label: 'Andhra Gongura Pachadi', calories: 28, protein: 0.6, carbs: 1.8, fats: 2.2, fiber: 0.8, category: 'Pickles'),
          CatalogAddonOption(id: 'lemon_pickle', label: 'Lemon (Nimmakaya) Pickle', calories: 15, protein: 0.2, carbs: 1.8, fats: 0.8, fiber: 0.5, category: 'Pickles'),
          CatalogAddonOption(id: 'garlic_pickle', label: 'Garlic Pickle (Vellulli)', calories: 25, protein: 0.5, carbs: 2.0, fats: 1.8, fiber: 0.3, category: 'Pickles'),

          // Accompaniments & Chutneys
          CatalogAddonOption(id: 'coconut_chutney', label: 'Fresh Coconut Chutney', calories: 45, protein: 0.8, carbs: 2.2, fats: 4.0, fiber: 1.0, category: 'Chutneys'),
          CatalogAddonOption(id: 'tomato_chutney', label: 'Tomato Thokku Chutney', calories: 35, protein: 0.7, carbs: 4.8, fats: 1.5, fiber: 0.8, category: 'Chutneys'),
          CatalogAddonOption(id: 'papad', label: 'Crisp Appalam / Roasted Papad', calories: 35, protein: 2.5, carbs: 5.5, fats: 0.3, fiber: 1.0, category: 'Sides & Extras'),
          CatalogAddonOption(id: 'curd', label: 'Thick Fresh Dahi / Curd', calories: 60, protein: 3.5, carbs: 4.5, fats: 3.2, fiber: 0.0, category: 'Sides & Extras'),
          CatalogAddonOption(id: 'sambar', label: 'Hot Vegetable Sambar', calories: 65, protein: 3.2, carbs: 9.5, fats: 1.8, fiber: 2.2, category: 'Sides & Extras'),
          CatalogAddonOption(id: 'fried_chillies', label: 'Fried Sun-Dried Curd Chilli', calories: 12, protein: 0.2, carbs: 0.8, fats: 0.9, fiber: 0.3, category: 'Sides & Extras'),
        ],
      );
    }

    // 6. HOTS & NAMKEEN (SAVORIES: Mixture, Murukku, Chekkalu, Thattai, Chakli, Bhujia, Chips, Chivda, Bhakarwadi, Namak Para, Boondi, Peanuts)
    final isNamkeen = lower.contains('mixture') || lower.contains('murukku') || lower.contains('chekkalu') ||
        lower.contains('thattai') || lower.contains('chakli') || lower.contains('bhujia') ||
        (lower.contains('chips') && !lower.contains('fish and chips')) || lower.contains('chivda') ||
        lower.contains('mathri') || lower.contains('bhakarwadi') || lower.contains('namak para') ||
        lower.contains('shakarpara') || lower.contains('gathiya') || lower.contains('fafda') ||
        lower.contains('boondi') || (lower.contains('peanuts') && !lower.contains('curry') && !lower.contains('soup')) ||
        lower.contains('namkeen') || lower.contains('ribbon pakoda');
    if (isNamkeen) {
      return const FoodServingSpec(
        foodType: 'hots_namkeen',
        unitName: 'bowl / handful',
        countLabel: 'Servings / Bowls',
        countOptions: [1, 2, 3, 4, 5],
        baseWeightG: 50,
        sizeOptions: [
          ServingSizeOption(label: 'Small Handful / Portion (25g)', multiplier: 0.5, defaultWeightG: 25),
          ServingSizeOption(label: 'Standard Bowl / Pack (50g)', multiplier: 1.0, defaultWeightG: 50),
          ServingSizeOption(label: 'Large Bowl (100g)', multiplier: 2.0, defaultWeightG: 100),
          ServingSizeOption(label: 'Family / Sharing Pack (150g)', multiplier: 3.0, defaultWeightG: 150),
        ],
        contextualAddons: [
          CatalogAddonOption(id: 'chaat_masala', label: 'Tangy Chaat Masala Sprinkle', calories: 5, protein: 0.1, carbs: 1.0, fats: 0.0, fiber: 0.2, category: 'Seasoning'),
          CatalogAddonOption(id: 'fried_chillies', label: 'Salted Fried Green Chillies (2 pcs)', calories: 12, protein: 0.2, carbs: 0.8, fats: 0.9, fiber: 0.3, category: 'Sides & Extras'),
          CatalogAddonOption(id: 'onion_salad', label: 'Finely Diced Onions & Lemon', calories: 15, protein: 0.4, carbs: 3.2, fats: 0.1, fiber: 0.7, category: 'Sides & Extras'),
          CatalogAddonOption(id: 'sweet_imli_chutney', label: 'Sweet Tamarind Dates Chutney', calories: 45, protein: 0.4, carbs: 10.5, fats: 0.1, fiber: 0.6, category: 'Chutneys'),
          CatalogAddonOption(id: 'pudina_chutney', label: 'Spicy Teekha Pudina Chutney', calories: 22, protein: 0.8, carbs: 2.5, fats: 0.9, fiber: 1.1, category: 'Chutneys'),
        ],
      );
    }

    // 7. CURRY / DAL / SABZI / PANEER / KORMA / GRAVY / PAPPU / RASAM / SAMBAR / KADHI / KOFTA / BHURJI
    if ((lower.contains('curry') && !lower.contains('puff') && !lower.contains('curry leaves')) || (lower.contains('dal') && !lower.contains('jardalu')) || lower.contains('pappu') ||
        lower.contains('rasam') || lower.contains('sambar') || lower.contains('kadhi') ||
        lower.contains('paneer') || lower.contains('korma') || lower.contains('masala') ||
        lower.contains('gravy') || lower.contains('sabzi') || lower.contains('saag') ||
        lower.contains('chole') || lower.contains('rajma') || lower.contains('kofta') ||
        lower.contains('vindaloo') || lower.contains('salan') || lower.contains('bhurji') ||
        lower.contains('makhani') || lower.contains('kootu') || lower.contains('avial') ||
        lower.contains('thoran') || lower.contains('sukka') || lower.contains('jhol') ||
        lower.contains('keema') || lower.contains('tadka') || lower.contains('rogan josh') ||
        lower.contains('butter chicken')) {
      return const FoodServingSpec(
        foodType: 'curry',
        unitName: 'katori (bowl)',
        countLabel: 'Bowls / Servings',
        countOptions: [1, 2, 3, 4],
        baseWeightG: 180,
        sizeOptions: [
          ServingSizeOption(label: 'Small Katori (100g)', multiplier: 0.6, defaultWeightG: 100),
          ServingSizeOption(label: 'Medium Bowl (180g)', multiplier: 1.0, defaultWeightG: 180),
          ServingSizeOption(label: 'Large Bowl (280g)', multiplier: 1.55, defaultWeightG: 280),
        ],
        contextualAddons: [
          // Ghee & Oils
          CatalogAddonOption(id: 'desi_ghee', label: 'Desi Ghee Tadka (1 tsp)', calories: 45, protein: 0.0, carbs: 0.0, fats: 5.0, fiber: 0.0, category: 'Ghee & Oils'),
          CatalogAddonOption(id: 'extra_ghee_2tsp', label: 'Double Ghee Tadka (2 tsp)', calories: 90, protein: 0.0, carbs: 0.0, fats: 10.0, fiber: 0.0, category: 'Ghee & Oils'),
          CatalogAddonOption(id: 'extra_oil', label: 'Extra Oil / Mustard Oil (1 tsp)', calories: 40, protein: 0.0, carbs: 0.0, fats: 4.5, fiber: 0.0, category: 'Ghee & Oils'),
          CatalogAddonOption(id: 'white_butter', label: 'Makhan / Butter Dollop', calories: 55, protein: 0.2, carbs: 0.1, fats: 6.0, fiber: 0.0, category: 'Ghee & Oils'),
          CatalogAddonOption(id: 'fresh_cream', label: 'Fresh Dairy Cream Swirl', calories: 50, protein: 0.5, carbs: 0.8, fats: 5.2, fiber: 0.0, category: 'Ghee & Oils'),

          // Pickles
          CatalogAddonOption(id: 'mango_pickle', label: 'Mango Achaar', calories: 22, protein: 0.3, carbs: 1.5, fats: 1.8, fiber: 0.4, category: 'Pickles'),
          CatalogAddonOption(id: 'lemon_pickle', label: 'Spicy Lemon Pickle', calories: 15, protein: 0.2, carbs: 1.8, fats: 0.8, fiber: 0.5, category: 'Pickles'),
          CatalogAddonOption(id: 'garlic_pickle', label: 'Garlic Pickle', calories: 25, protein: 0.5, carbs: 2.0, fats: 1.8, fiber: 0.3, category: 'Pickles'),

          // Sides & Accompaniments
          CatalogAddonOption(id: 'paneer_cubes', label: 'Extra Pan-Fried Paneer (40g)', calories: 95, protein: 7.2, carbs: 1.5, fats: 7.0, fiber: 0.0, category: 'Sides & Extras'),
          CatalogAddonOption(id: 'onion_salad', label: 'Lachha Onion with Lemon', calories: 15, protein: 0.4, carbs: 3.2, fats: 0.1, fiber: 0.7, category: 'Sides & Extras'),
          CatalogAddonOption(id: 'papad', label: 'Roasted Urad Papad', calories: 35, protein: 2.5, carbs: 5.5, fats: 0.3, fiber: 1.0, category: 'Sides & Extras'),
          CatalogAddonOption(id: 'curd', label: 'Fresh Curd / Dahi', calories: 60, protein: 3.5, carbs: 4.5, fats: 3.2, fiber: 0.0, category: 'Sides & Extras'),
          CatalogAddonOption(id: 'pudina_chutney', label: 'Mint Coriander Chutney', calories: 22, protein: 0.8, carbs: 2.5, fats: 0.9, fiber: 1.1, category: 'Chutneys'),
        ],
      );
    }

    // 8. STREET FOOD & CHAAT (Samosa, Kachori, Pani Puri, Pav Bhaji, Chaat, Sev Puri, Dahi Vada, Bonda, Punugulu, Puffs, Momos)
    if (lower.contains('samosa') || lower.contains('kachori') || lower.contains('pakora') ||
        lower.contains('pakoda') || lower.contains('tikki') || lower.contains('chaat') ||
        lower.contains('pani puri') || lower.contains('golgappa') || lower.contains('pav bhaji') ||
        lower.contains('bhel') || lower.contains('sev puri') || lower.contains('dahi puri') ||
        lower.contains('vada pav') || lower.contains('misal pav') || lower.contains('dahi vada') ||
        lower.contains('dahi bhalla') || lower.contains('mirchi bajji') || lower.contains('punugulu') ||
        lower.contains('bonda') || lower.contains('mysore bonda') || lower.contains('puff') ||
        lower.contains('cutlet') || lower.contains('kathi roll') || lower.contains('frankie') ||
        lower.contains('momos')) {
      final isPaniPuri = lower.contains('pani puri') || lower.contains('golgappa');
      final isPlate = lower.contains('pav bhaji') || lower.contains('bhel') || lower.contains('sev puri') ||
          lower.contains('dahi puri') || lower.contains('dahi vada') || lower.contains('dahi bhalla') ||
          lower.contains('chaat') || lower.contains('momos') || lower.contains('punugulu') || lower.contains('bonda');
      return FoodServingSpec(
        foodType: 'snack',
        unitName: isPaniPuri ? 'puris' : (isPlate ? 'plate' : 'piece'),
        countLabel: isPaniPuri ? 'Number of Puris' : (isPlate ? 'Number of Plates' : 'Number of Pieces'),
        countOptions: isPaniPuri ? const [6, 8, 10, 12, 15] : const [1, 2, 3, 4, 5, 6],
        baseWeightG: isPlate ? 180 : (isPaniPuri ? 150 : 80),
        sizeOptions: const [
          ServingSizeOption(label: 'Small Portion', multiplier: 0.7, defaultWeightG: 60),
          ServingSizeOption(label: 'Standard Serving', multiplier: 1.0, defaultWeightG: 100),
          ServingSizeOption(label: 'Large / Double Portion', multiplier: 1.6, defaultWeightG: 160),
        ],
        contextualAddons: const [
          // Chutneys
          CatalogAddonOption(id: 'pudina_chutney', label: 'Spicy Teekha Pudina Chutney', calories: 22, protein: 0.8, carbs: 2.5, fats: 0.9, fiber: 1.1, category: 'Chutneys'),
          CatalogAddonOption(id: 'sweet_imli_chutney', label: 'Sweet Tamarind Dates Chutney', calories: 45, protein: 0.4, carbs: 10.5, fats: 0.1, fiber: 0.6, category: 'Chutneys'),
          CatalogAddonOption(id: 'garlic_chutney', label: 'Zesty Red Garlic Chutney', calories: 35, protein: 0.8, carbs: 4.0, fats: 1.8, fiber: 0.5, category: 'Chutneys'),

          // Fats & Dairy
          CatalogAddonOption(id: 'curd', label: 'Thick Sweet Curd / Dahi Swirl', calories: 60, protein: 3.5, carbs: 4.5, fats: 3.2, fiber: 0.0, category: 'Sides & Extras'),
          CatalogAddonOption(id: 'white_butter', label: 'Extra Amul Butter Cube', calories: 55, protein: 0.2, carbs: 0.1, fats: 6.0, fiber: 0.0, category: 'Ghee & Oils'),
          CatalogAddonOption(id: 'desi_ghee', label: 'Desi Ghee Glaze (1 tsp)', calories: 45, protein: 0.0, carbs: 0.0, fats: 5.0, fiber: 0.0, category: 'Ghee & Oils'),
          CatalogAddonOption(id: 'extra_oil', label: 'Extra Oil (1 tsp)', calories: 40, protein: 0.0, carbs: 0.0, fats: 4.5, fiber: 0.0, category: 'Ghee & Oils'),

          // Extras & Crisps
          CatalogAddonOption(id: 'crispy_sev', label: 'Crunchy Nylon Sev (2 tbsp)', calories: 55, protein: 1.2, carbs: 4.5, fats: 3.8, fiber: 0.5, category: 'Sides & Extras'),
          CatalogAddonOption(id: 'fried_chillies', label: 'Salted Fried Green Chilli (2 pcs)', calories: 12, protein: 0.2, carbs: 0.8, fats: 0.9, fiber: 0.3, category: 'Sides & Extras'),
          CatalogAddonOption(id: 'onion_salad', label: 'Finely Diced Onions & Lemon', calories: 15, protein: 0.4, carbs: 3.2, fats: 0.1, fiber: 0.7, category: 'Sides & Extras'),
        ],
      );
    }

    // 8. FAST FOOD (Burger, Pizza, Sandwich, Fries, Pasta)
    if (lower.contains('burger') || lower.contains('pizza') || lower.contains('sandwich') || lower.contains('fries') || lower.contains('pasta') || lower.contains('wrap')) {
      final isPizza = lower.contains('pizza');
      return FoodServingSpec(
        foodType: isPizza ? 'pizza' : 'sandwich',
        unitName: isPizza ? 'slices' : 'item',
        countLabel: isPizza ? 'Number of Slices' : 'Count',
        countOptions: isPizza ? const [1, 2, 3, 4, 6, 8] : const [1, 2, 3],
        baseWeightG: isPizza ? 110 : 180,
        sizeOptions: isPizza
            ? const [
                ServingSizeOption(label: 'Regular Slice (100g)', multiplier: 1.0, defaultWeightG: 100),
                ServingSizeOption(label: 'Half Pizza (4 slices)', multiplier: 3.8, defaultWeightG: 400),
                ServingSizeOption(label: 'Full Pizza (8 slices)', multiplier: 7.5, defaultWeightG: 800),
              ]
            : const [
                ServingSizeOption(label: 'Single / Standard', multiplier: 1.0, defaultWeightG: 180),
                ServingSizeOption(label: 'Double / Large (280g)', multiplier: 1.55, defaultWeightG: 280),
              ],
        contextualAddons: const [
          CatalogAddonOption(id: 'extra_cheese', label: 'Extra Melted Cheese / Mozzarella', calories: 85, protein: 5.8, carbs: 0.8, fats: 7.0, fiber: 0.0, category: 'Cheeses & Dips'),
          CatalogAddonOption(id: 'mayo_dip', label: 'Garlic Mayo / Aioli Dip', calories: 65, protein: 0.4, carbs: 1.5, fats: 6.8, fiber: 0.0, category: 'Cheeses & Dips'),
          CatalogAddonOption(id: 'olive_oil', label: 'Extra Virgin Olive Oil Drizzle', calories: 40, protein: 0.0, carbs: 0.0, fats: 4.5, fiber: 0.0, category: 'Ghee & Oils'),
          CatalogAddonOption(id: 'extra_oil', label: 'Extra Oil (1 tsp)', calories: 40, protein: 0.0, carbs: 0.0, fats: 4.5, fiber: 0.0, category: 'Ghee & Oils'),
          CatalogAddonOption(id: 'jalapenos', label: 'Pickled Jalapenos & Olives', calories: 15, protein: 0.3, carbs: 2.0, fats: 0.8, fiber: 0.7, category: 'Sides & Extras'),
          CatalogAddonOption(id: 'ketchup', label: 'Tomato Ketchup Sachet', calories: 20, protein: 0.2, carbs: 5.0, fats: 0.0, fiber: 0.1, category: 'Sides & Extras'),
        ],
      );
    }

    // 10. FRUIT SALADS, CUSTARDS & CREAMS (Mixed Fruit Salad, Fruit Custard, Fruit Cream, Sprouts Fruit Salad, Fruit Chaat)
    final isFruitSalad = lower.contains('fruit salad') || lower.contains('fruit custard') ||
        lower.contains('fruit cream') || lower.contains('fruit chaat') || lower.contains('mixed fruit');
    if (isFruitSalad) {
      return const FoodServingSpec(
        foodType: 'fruit_salad',
        unitName: 'bowl',
        countLabel: 'Bowls / Servings',
        countOptions: [1, 2, 3, 4],
        baseWeightG: 180,
        sizeOptions: [
          ServingSizeOption(label: 'Small Cup / Katori (100g)', multiplier: 0.55, defaultWeightG: 100),
          ServingSizeOption(label: 'Standard Medium Bowl (180g)', multiplier: 1.0, defaultWeightG: 180),
          ServingSizeOption(label: 'Large Generous Bowl (260g)', multiplier: 1.45, defaultWeightG: 260),
        ],
        contextualAddons: [
          CatalogAddonOption(id: 'chaat_masala', label: 'Tangy Chaat Masala Sprinkle', calories: 5, protein: 0.1, carbs: 1.0, fats: 0.0, fiber: 0.2, category: 'Seasoning'),
          CatalogAddonOption(id: 'honey_drizzle', label: 'Pure Wild Honey Drizzle (1 tsp)', calories: 32, protein: 0.0, carbs: 8.5, fats: 0.0, fiber: 0.0, category: 'Toppings & Drizzles'),
          CatalogAddonOption(id: 'chia_pumpkin_seeds', label: 'Chia & Roasted Pumpkin Seeds', calories: 45, protein: 1.8, carbs: 1.5, fats: 3.8, fiber: 1.4, category: 'Superfood Seeds'),
          CatalogAddonOption(id: 'nuts', label: 'Roasted Pistachios & Almonds', calories: 50, protein: 1.8, carbs: 1.8, fats: 4.2, fiber: 0.9, category: 'Toppings & Drizzles'),
          CatalogAddonOption(id: 'black_salt_lemon', label: 'Kala Namak & Fresh Lemon', calories: 4, protein: 0.1, carbs: 1.0, fats: 0.0, fiber: 0.1, category: 'Seasoning'),
          CatalogAddonOption(id: 'yogurt_honey_dip', label: 'Greek Yogurt & Honey (2 tbsp)', calories: 50, protein: 2.5, carbs: 6.0, fats: 1.5, fiber: 0.0, category: 'Toppings & Drizzles'),
          CatalogAddonOption(id: 'vanilla_scoop', label: 'Vanilla Ice Cream Scoop', calories: 110, protein: 2.2, carbs: 14.0, fats: 5.5, fiber: 0.2, category: 'Toppings & Drizzles'),
        ],
      );
    }

    // 11. DESSERTS & SWEETS (Gulab Jamun, Ladoo, Halwa, Kheer, Payasam, Kulfi, Rabdi, Modak, Rasmalai, Soan Papdi, Brownie, Mysore Pak, etc.)
    if (lower.contains('gulab') || lower.contains('jamun') || lower.contains('ladoo') || lower.contains('laddu') ||
        lower.contains('barfi') || lower.contains('burfi') || lower.contains('halwa') || lower.contains('kheer') ||
        lower.contains('payasam') || lower.contains('ice cream') || lower.contains('rasgulla') ||
        lower.contains('rasmalai') || lower.contains('jalebi') || lower.contains('cake') || lower.contains('pastry') ||
        lower.contains('brownie') || lower.contains('kaju katli') || lower.contains('soan papdi') ||
        lower.contains('mysore pak') || lower.contains('kulfi') || lower.contains('rabdi') ||
        lower.contains('modak') || lower.contains('peda') || lower.contains('pedha') ||
        lower.contains('shrikhand') || lower.contains('sandesh') || lower.contains('cham cham') ||
        lower.contains('malpua') || lower.contains('ghevar') || lower.contains('chhena poda') ||
        lower.contains('kesari') || lower.contains('sheera') || lower.contains('puran poli') ||
        lower.contains('kalakand')) {
      return const FoodServingSpec(
        foodType: 'sweet',
        unitName: 'piece / bowl',
        countLabel: 'Pieces / Servings',
        countOptions: [1, 2, 3, 4, 5],
        baseWeightG: 60,
        sizeOptions: [
          ServingSizeOption(label: 'Small Piece / Portion (35g)', multiplier: 0.6, defaultWeightG: 35),
          ServingSizeOption(label: 'Standard Piece / Bowl (60g)', multiplier: 1.0, defaultWeightG: 60),
          ServingSizeOption(label: 'Double / Large (100g)', multiplier: 1.67, defaultWeightG: 100),
          ServingSizeOption(label: 'Family Bowl (180g)', multiplier: 3.0, defaultWeightG: 180),
        ],
        contextualAddons: [
          CatalogAddonOption(id: 'desi_ghee', label: 'Pure Desi Ghee Drizzle (1 tsp)', calories: 45, protein: 0.0, carbs: 0.0, fats: 5.0, fiber: 0.0, category: 'Ghee & Oils'),
          CatalogAddonOption(id: 'rabdi', label: 'Rich Malai Rabdi (2 tbsp)', calories: 85, protein: 2.8, carbs: 9.0, fats: 4.5, fiber: 0.0, category: 'Sides & Extras'),
          CatalogAddonOption(id: 'nuts', label: 'Roasted Pistachios & Almonds', calories: 50, protein: 1.8, carbs: 1.8, fats: 4.2, fiber: 0.9, category: 'Sides & Extras'),
          CatalogAddonOption(id: 'vanilla_scoop', label: 'Vanilla Ice Cream Scoop', calories: 110, protein: 2.2, carbs: 14.0, fats: 5.5, fiber: 0.2, category: 'Sides & Extras'),
          CatalogAddonOption(id: 'honey_drizzle', label: 'Pure Wild Honey Drizzle (1 tsp)', calories: 32, protein: 0.0, carbs: 8.5, fats: 0.0, fiber: 0.0, category: 'Sides & Extras'),
        ],
      );
    }

    // 12. DRY FRUITS & NUTS (Almonds, Walnuts, Cashews, Pistachios, Raisins, Munakka, Figs/Anjeer, Dates/Khajoor, Apricots, Prunes, Cranberries, Makhana, Pine Nuts, Hazelnuts, Brazil Nuts, Pecans, Trail Mix)
    final isAlmond = lower.contains('almond') || lower.contains('badam');
    final isWalnut = lower.contains('walnut') || lower.contains('akhrot');
    final isCashew = lower.contains('cashew') || lower.contains('kaju');
    final isPista = lower.contains('pistachio') || lower.contains('pista');
    final isDate = lower.contains('date') || lower.contains('khajoor') || lower.contains('chuhara');
    final isFig = lower.contains('anjeer') || lower.contains('dried fig') || lower.contains('dry fig');
    final isRaisin = lower.contains('raisin') || lower.contains('kishmish') || lower.contains('munakka') ||
        lower.contains('cranberr') || lower.contains('sultana');
    final isPrune = lower.contains('prune');
    final isApricot = lower.contains('apricot') || lower.contains('khubani') || lower.contains('jardalu');
    final isMakhana = (lower.contains('makhana') && !lower.contains('curry') && !lower.contains('kheer')) || lower.contains('foxnut');
    final isNutGeneral = lower.contains('chilgoza') || lower.contains('pine nut') || lower.contains('hazelnut') ||
        lower.contains('brazil nut') || lower.contains('pecan') || lower.contains('trail mix') ||
        lower.contains('dry fruit') || lower.contains('mixed nuts') || lower.contains('panch meva');

    final isDryFruit = isAlmond || isWalnut || isCashew || isPista || isDate || isFig ||
        isRaisin || isPrune || isApricot || isMakhana || isNutGeneral;

    if (isDryFruit) {
      if (isAlmond) {
        return const FoodServingSpec(
          foodType: 'dry_fruits',
          unitName: 'almond',
          countLabel: 'Number of Almonds (Pieces)',
          countOptions: [2, 4, 5, 6, 8, 10, 12, 15, 20, 25, 30],
          baseWeightG: 30,
          sizeOptions: [
            ServingSizeOption(label: 'Single Almond (~1.2g)', multiplier: 0.04, defaultWeightG: 1),
            ServingSizeOption(label: 'Morning Soaked Dose (5-6 pcs - 7g)', multiplier: 0.23, defaultWeightG: 7),
            ServingSizeOption(label: 'Power Snack (10 pcs - 12g)', multiplier: 0.4, defaultWeightG: 12),
            ServingSizeOption(label: 'Standard Handful / 25 pcs (30g)', multiplier: 1.0, defaultWeightG: 30),
            ServingSizeOption(label: 'Large Bowl (50g)', multiplier: 1.67, defaultWeightG: 50),
          ],
          contextualAddons: [
            CatalogAddonOption(id: 'soaked_overnight', label: 'Soaked Overnight & Peeled (Hydrated)', calories: 0, protein: 0.0, carbs: 0.0, fats: 0.0, fiber: 0.0, category: 'Preparation'),
            CatalogAddonOption(id: 'ghee_roast', label: 'Roasted in Pure Desi Ghee (1 tsp)', calories: 45, protein: 0.0, carbs: 0.0, fats: 5.0, fiber: 0.0, category: 'Preparation'),
            CatalogAddonOption(id: 'honey_drizzle', label: 'Pure Wild Honey Drizzle (1 tsp)', calories: 32, protein: 0.0, carbs: 8.5, fats: 0.0, fiber: 0.0, category: 'Toppings & Drizzles'),
            CatalogAddonOption(id: 'warm_turmeric_milk', label: 'Warm Turmeric Saffron Milk Cup', calories: 80, protein: 4.0, carbs: 6.5, fats: 4.2, fiber: 0.2, category: 'Accompaniments'),
            CatalogAddonOption(id: 'superfood_seeds', label: 'Chia, Flax & Pumpkin Seeds Booster', calories: 45, protein: 1.8, carbs: 1.5, fats: 3.8, fiber: 1.4, category: 'Superfood Seeds'),
          ],
        );
      }

      if (isWalnut) {
        return const FoodServingSpec(
          foodType: 'dry_fruits',
          unitName: 'walnut half',
          countLabel: 'Number of Walnut Halves',
          countOptions: [1, 2, 3, 4, 5, 6, 8, 10, 12],
          baseWeightG: 30,
          sizeOptions: [
            ServingSizeOption(label: 'Single Walnut Half (~3g)', multiplier: 0.1, defaultWeightG: 3),
            ServingSizeOption(label: 'Daily Brain Dose (2 halves - 6g)', multiplier: 0.2, defaultWeightG: 6),
            ServingSizeOption(label: 'Standard Portion (4 halves - 12g)', multiplier: 0.4, defaultWeightG: 12),
            ServingSizeOption(label: 'Generous Handful / 10 halves (30g)', multiplier: 1.0, defaultWeightG: 30),
            ServingSizeOption(label: 'Large Snack Bowl (50g)', multiplier: 1.67, defaultWeightG: 50),
          ],
          contextualAddons: [
            CatalogAddonOption(id: 'soaked_overnight', label: 'Soaked in Water Overnight (Enzyme Activated)', calories: 0, protein: 0.0, carbs: 0.0, fats: 0.0, fiber: 0.0, category: 'Preparation'),
            CatalogAddonOption(id: 'honey_drizzle', label: 'Pure Wild Honey Drizzle (1 tsp)', calories: 32, protein: 0.0, carbs: 8.5, fats: 0.0, fiber: 0.0, category: 'Toppings & Drizzles'),
            CatalogAddonOption(id: 'warm_turmeric_milk', label: 'Warm Turmeric Milk Cup', calories: 80, protein: 4.0, carbs: 6.5, fats: 4.2, fiber: 0.2, category: 'Accompaniments'),
            CatalogAddonOption(id: 'superfood_seeds', label: 'Chia, Flax & Pumpkin Seeds', calories: 45, protein: 1.8, carbs: 1.5, fats: 3.8, fiber: 1.4, category: 'Superfood Seeds'),
          ],
        );
      }

      if (isCashew) {
        return const FoodServingSpec(
          foodType: 'dry_fruits',
          unitName: 'cashew',
          countLabel: 'Number of Cashews',
          countOptions: [2, 5, 8, 10, 12, 15, 20, 25],
          baseWeightG: 30,
          sizeOptions: [
            ServingSizeOption(label: 'Few Cashews (5 pcs - 8g)', multiplier: 0.27, defaultWeightG: 8),
            ServingSizeOption(label: 'Snack Portion (10 pcs - 15g)', multiplier: 0.5, defaultWeightG: 15),
            ServingSizeOption(label: 'Standard Handful / 20 pcs (30g)', multiplier: 1.0, defaultWeightG: 30),
            ServingSizeOption(label: 'Large Bowl (50g)', multiplier: 1.67, defaultWeightG: 50),
          ],
          contextualAddons: [
            CatalogAddonOption(id: 'ghee_roast', label: 'Roasted in Pure Desi Ghee (1 tsp)', calories: 45, protein: 0.0, carbs: 0.0, fats: 5.0, fiber: 0.0, category: 'Preparation'),
            CatalogAddonOption(id: 'black_pepper_salt', label: 'Black Pepper & Rock Salt', calories: 4, protein: 0.1, carbs: 0.8, fats: 0.0, fiber: 0.2, category: 'Seasoning'),
            CatalogAddonOption(id: 'chaat_masala', label: 'Tangy Chaat Masala Sprinkle', calories: 5, protein: 0.1, carbs: 1.0, fats: 0.0, fiber: 0.2, category: 'Seasoning'),
          ],
        );
      }

      if (isPista) {
        return const FoodServingSpec(
          foodType: 'dry_fruits',
          unitName: 'pistachio',
          countLabel: 'Number of Pistachios',
          countOptions: [5, 10, 15, 20, 25, 30, 40, 50],
          baseWeightG: 30,
          sizeOptions: [
            ServingSizeOption(label: 'Small Handful / 15 pcs (10g kernels)', multiplier: 0.33, defaultWeightG: 10),
            ServingSizeOption(label: 'Standard Handful / 30 pcs (20g kernels)', multiplier: 0.67, defaultWeightG: 20),
            ServingSizeOption(label: 'Generous Bowl (30g kernels / 50g in-shell)', multiplier: 1.0, defaultWeightG: 30),
          ],
          contextualAddons: [
            CatalogAddonOption(id: 'chaat_masala', label: 'Tangy Chaat Masala Sprinkle', calories: 5, protein: 0.1, carbs: 1.0, fats: 0.0, fiber: 0.2, category: 'Seasoning'),
            CatalogAddonOption(id: 'honey_drizzle', label: 'Honey Drizzle (1 tsp)', calories: 32, protein: 0.0, carbs: 8.5, fats: 0.0, fiber: 0.0, category: 'Toppings & Drizzles'),
          ],
        );
      }

      if (isDate) {
        return const FoodServingSpec(
          foodType: 'dry_fruits',
          unitName: 'date',
          countLabel: 'Number of Dates Eaten',
          countOptions: [1, 2, 3, 4, 5, 6, 8],
          baseWeightG: 30,
          sizeOptions: [
            ServingSizeOption(label: '1 Single Date (15g)', multiplier: 0.5, defaultWeightG: 15),
            ServingSizeOption(label: '2 Standard Dates (30g)', multiplier: 1.0, defaultWeightG: 30),
            ServingSizeOption(label: '3 Large / Medjool Dates (50g)', multiplier: 1.67, defaultWeightG: 50),
            ServingSizeOption(label: '4-5 Dates (75g)', multiplier: 2.5, defaultWeightG: 75),
          ],
          contextualAddons: [
            CatalogAddonOption(id: 'warm_turmeric_milk', label: 'Warm Milk Cup', calories: 80, protein: 4.0, carbs: 6.5, fats: 4.2, fiber: 0.2, category: 'Accompaniments'),
            CatalogAddonOption(id: 'peanut_butter_dip', label: 'Peanut Butter Stuffed (1 tbsp)', calories: 95, protein: 4.0, carbs: 3.5, fats: 8.0, fiber: 1.0, category: 'Toppings'),
            CatalogAddonOption(id: 'nuts', label: 'Stuffed with Almonds & Walnuts', calories: 50, protein: 1.8, carbs: 1.8, fats: 4.2, fiber: 0.9, category: 'Toppings'),
          ],
        );
      }

      if (isFig) {
        return const FoodServingSpec(
          foodType: 'dry_fruits',
          unitName: 'fig / piece',
          countLabel: 'Number of Dried Figs (Pieces)',
          countOptions: [1, 2, 3, 4, 5, 6],
          baseWeightG: 25,
          sizeOptions: [
            ServingSizeOption(label: '1 Dried Fig (12g)', multiplier: 0.5, defaultWeightG: 12),
            ServingSizeOption(label: 'Daily Soaked Dose (2 figs - 25g)', multiplier: 1.0, defaultWeightG: 25),
            ServingSizeOption(label: '3 Large Figs (38g)', multiplier: 1.5, defaultWeightG: 38),
            ServingSizeOption(label: '4 Figs (50g)', multiplier: 2.0, defaultWeightG: 50),
          ],
          contextualAddons: [
            CatalogAddonOption(id: 'soaked_overnight', label: 'Soaked Overnight in Water', calories: 0, protein: 0.0, carbs: 0.0, fats: 0.0, fiber: 0.0, category: 'Preparation'),
            CatalogAddonOption(id: 'warm_turmeric_milk', label: 'Boiled in Warm Milk', calories: 80, protein: 4.0, carbs: 6.5, fats: 4.2, fiber: 0.2, category: 'Accompaniments'),
            CatalogAddonOption(id: 'honey_drizzle', label: 'Honey Drizzle (1 tsp)', calories: 32, protein: 0.0, carbs: 8.5, fats: 0.0, fiber: 0.0, category: 'Toppings & Drizzles'),
          ],
        );
      }

      if (isMakhana) {
        return const FoodServingSpec(
          foodType: 'dry_fruits',
          unitName: 'cup',
          countLabel: 'Cups of Makhana',
          countOptions: [1, 2, 3, 4, 5],
          baseWeightG: 25,
          sizeOptions: [
            ServingSizeOption(label: '1 Cup (15g)', multiplier: 0.6, defaultWeightG: 15),
            ServingSizeOption(label: 'Standard Bowl / 1.5 Cups (25g)', multiplier: 1.0, defaultWeightG: 25),
            ServingSizeOption(label: 'Large Snack Bowl / 2.5 Cups (40g)', multiplier: 1.6, defaultWeightG: 40),
            ServingSizeOption(label: 'Family Tub (60g)', multiplier: 2.4, defaultWeightG: 60),
          ],
          contextualAddons: [
            CatalogAddonOption(id: 'desi_ghee', label: 'Desi Ghee Roast Drizzle (1 tsp)', calories: 45, protein: 0.0, carbs: 0.0, fats: 5.0, fiber: 0.0, category: 'Preparation'),
            CatalogAddonOption(id: 'chaat_masala', label: 'Tangy Chaat Masala Sprinkle', calories: 5, protein: 0.1, carbs: 1.0, fats: 0.0, fiber: 0.2, category: 'Seasoning'),
            CatalogAddonOption(id: 'black_pepper_salt', label: 'Cracked Pepper & Rock Salt', calories: 4, protein: 0.1, carbs: 0.8, fats: 0.0, fiber: 0.2, category: 'Seasoning'),
          ],
        );
      }

      final unit = isPrune ? 'prune' : (isApricot ? 'apricot' : 'piece / tbsp');
      final isCountable = isPrune || isApricot;
      return FoodServingSpec(
        foodType: 'dry_fruits',
        unitName: unit,
        countLabel: isCountable ? 'Number of Pieces Eaten' : 'Pieces / Tablespoons',
        countOptions: isCountable ? const [1, 2, 3, 4, 5, 6, 8] : const [5, 10, 15, 20, 25, 30, 40, 50],
        baseWeightG: 30,
        sizeOptions: const [
          ServingSizeOption(label: 'Small Portion / 1 Tbsp (15g)', multiplier: 0.5, defaultWeightG: 15),
          ServingSizeOption(label: 'Standard Daily Handful (30g)', multiplier: 1.0, defaultWeightG: 30),
          ServingSizeOption(label: 'Generous Snack Bowl (50g)', multiplier: 1.67, defaultWeightG: 50),
          ServingSizeOption(label: 'Sharing Pack (80g)', multiplier: 2.67, defaultWeightG: 80),
        ],
        contextualAddons: const [
          CatalogAddonOption(id: 'soaked_overnight', label: 'Soaked Overnight in Water', calories: 0, protein: 0.0, carbs: 0.0, fats: 0.0, fiber: 0.0, category: 'Preparation'),
          CatalogAddonOption(id: 'ghee_roast', label: 'Roasted in Pure Desi Ghee (1 tsp)', calories: 45, protein: 0.0, carbs: 0.0, fats: 5.0, fiber: 0.0, category: 'Preparation'),
          CatalogAddonOption(id: 'honey_drizzle', label: 'Pure Wild Honey Drizzle (1 tsp)', calories: 32, protein: 0.0, carbs: 8.5, fats: 0.0, fiber: 0.0, category: 'Toppings & Drizzles'),
          CatalogAddonOption(id: 'warm_turmeric_milk', label: 'Warm Turmeric Milk Cup', calories: 80, protein: 4.0, carbs: 6.5, fats: 4.2, fiber: 0.2, category: 'Accompaniments'),
          CatalogAddonOption(id: 'superfood_seeds', label: 'Chia, Flax & Pumpkin Seeds Booster', calories: 45, protein: 1.8, carbs: 1.5, fats: 3.8, fiber: 1.4, category: 'Superfood Seeds'),
        ],
      );
    }

    // 13. FRUITS (SLICES, WHOLE, BERRIES & BOWLS)
    final isFruit = (lower.contains('apple') || lower.contains('banana') || lower.contains('watermelon') ||
        lower.contains('mango') || lower.contains('orange') || lower.contains('papaya') ||
        lower.contains('pineapple') || lower.contains('guava') || lower.contains('pomegranate') ||
        lower.contains('grape') || lower.contains('strawberr') || lower.contains('blueberr') ||
        lower.contains('blackberr') || lower.contains('raspberr') || lower.contains('cherri') ||
        lower.contains('cherry') || lower.contains('melon') || lower.contains('cantaloupe') ||
        lower.contains('kiwi') || lower.contains('dragon fruit') || lower.contains('avocado') ||
        lower.contains('pear') || lower.contains('peach') || lower.contains('plum') ||
        lower.contains('chikoo') || lower.contains('sapota') || lower.contains('sitaphal') ||
        lower.contains('custard apple') || lower.contains('fresh fig') || lower.contains('amla') ||
        lower.contains('jamun') || lower.contains('lychee') || lower.contains('mosambi') ||
        lower.contains('sweet lime') || lower.contains('fruit')) && !lower.contains('chips');

    // 9A. Fruit Slices & Cut Fruits (Watermelon, Apple slices, Mango slices, Papaya, Pineapple, Melon)
    if (isFruit && (lower.contains('slice') || lower.contains('cut') || lower.contains('wedge') ||
        lower.contains('segment') || lower.contains('ring') || lower.contains('chunk') ||
        lower.contains('watermelon') || lower.contains('muskmelon') || lower.contains('cantaloupe') ||
        lower.contains('papaya') || lower.contains('pineapple'))) {
      final isWatermelon = lower.contains('watermelon');
      return FoodServingSpec(
        foodType: 'fruit_slices',
        unitName: 'slice',
        countLabel: 'Number of Slices / Wedges',
        countOptions: const [1, 2, 3, 4, 5, 6, 8, 10, 12],
        baseWeightG: isWatermelon ? 120 : 50,
        sizeOptions: const [
          ServingSizeOption(label: 'Thin Slice (30g)', multiplier: 0.6, defaultWeightG: 30),
          ServingSizeOption(label: 'Standard Slice (50g)', multiplier: 1.0, defaultWeightG: 50),
          ServingSizeOption(label: 'Thick / Wedge Slice (100g)', multiplier: 2.0, defaultWeightG: 100),
          ServingSizeOption(label: 'Generous Watermelon Wedge (200g)', multiplier: 4.0, defaultWeightG: 200),
          ServingSizeOption(label: '1 Cup Diced Slices (150g)', multiplier: 3.0, defaultWeightG: 150),
          ServingSizeOption(label: 'Full Fruit Plate (250g)', multiplier: 5.0, defaultWeightG: 250),
        ],
        contextualAddons: const [
          CatalogAddonOption(id: 'chaat_masala', label: 'Chaat Masala Sprinkle (1/2 tsp)', calories: 5, protein: 0.1, carbs: 1.0, fats: 0.0, fiber: 0.2, category: 'Seasoning'),
          CatalogAddonOption(id: 'black_salt_lemon', label: 'Kala Namak & Fresh Lemon', calories: 4, protein: 0.1, carbs: 1.0, fats: 0.0, fiber: 0.1, category: 'Seasoning'),
          CatalogAddonOption(id: 'honey_drizzle', label: 'Pure Wild Honey Drizzle (1 tsp)', calories: 32, protein: 0.0, carbs: 8.5, fats: 0.0, fiber: 0.0, category: 'Toppings & Drizzles'),
          CatalogAddonOption(id: 'chilli_salt', label: 'Street-Style Chilli & Salt', calories: 4, protein: 0.1, carbs: 0.8, fats: 0.0, fiber: 0.2, category: 'Seasoning'),
          CatalogAddonOption(id: 'chia_pumpkin_seeds', label: 'Chia & Roasted Pumpkin Seeds', calories: 45, protein: 1.8, carbs: 1.5, fats: 3.8, fiber: 1.4, category: 'Superfood Seeds'),
          CatalogAddonOption(id: 'peanut_butter_dip', label: 'Creamy Peanut Butter Dip (1 tbsp)', calories: 95, protein: 4.0, carbs: 3.5, fats: 8.0, fiber: 1.0, category: 'Dips & Spreads'),
          CatalogAddonOption(id: 'yogurt_honey_dip', label: 'Greek Yogurt & Honey Dip (2 tbsp)', calories: 50, protein: 2.5, carbs: 6.0, fats: 1.5, fiber: 0.0, category: 'Dips & Spreads'),
          CatalogAddonOption(id: 'mint_leaves', label: 'Fresh Crushed Mint Leaves', calories: 2, protein: 0.1, carbs: 0.4, fats: 0.0, fiber: 0.2, category: 'Seasoning'),
        ],
      );
    }

    // 9B. Berries, Grapes & Small Fruits (Grapes, Strawberries, Blueberries, Cherries, Dates, Pomegranate)
    if (isFruit && (lower.contains('grape') || lower.contains('strawberr') || lower.contains('blueberr') ||
        lower.contains('blackberr') || lower.contains('raspberr') || lower.contains('cherri') ||
        lower.contains('cherry') || lower.contains('jamun') || lower.contains('dates') ||
        lower.contains('khajoor') || lower.contains('lychee') || lower.contains('pomegranate') ||
        lower.contains('anar'))) {
      final unit = lower.contains('grape') ? 'grape' : (lower.contains('date') ? 'date' : 'berry / piece');
      return FoodServingSpec(
        foodType: 'berries_grapes',
        unitName: unit,
        countLabel: 'Quantity Eaten',
        countOptions: const [1, 2, 3, 5, 8, 10, 15, 20, 25, 30],
        baseWeightG: 100,
        sizeOptions: const [
          ServingSizeOption(label: 'Single Piece / Berry (10g)', multiplier: 0.1, defaultWeightG: 10),
          ServingSizeOption(label: 'Small Handful / 10 pcs (50g)', multiplier: 0.5, defaultWeightG: 50),
          ServingSizeOption(label: '1 Cup / Generous Handful (120g)', multiplier: 1.2, defaultWeightG: 120),
          ServingSizeOption(label: 'Bowl of Berries / Grapes (200g)', multiplier: 2.0, defaultWeightG: 200),
        ],
        contextualAddons: const [
          CatalogAddonOption(id: 'honey_drizzle', label: 'Pure Wild Honey Drizzle (1 tsp)', calories: 32, protein: 0.0, carbs: 8.5, fats: 0.0, fiber: 0.0, category: 'Toppings & Drizzles'),
          CatalogAddonOption(id: 'yogurt_honey_dip', label: 'Greek Yogurt & Honey Dip (2 tbsp)', calories: 50, protein: 2.5, carbs: 6.0, fats: 1.5, fiber: 0.0, category: 'Dips & Spreads'),
          CatalogAddonOption(id: 'chia_pumpkin_seeds', label: 'Chia & Roasted Pumpkin Seeds', calories: 45, protein: 1.8, carbs: 1.5, fats: 3.8, fiber: 1.4, category: 'Superfood Seeds'),
          CatalogAddonOption(id: 'black_salt_lemon', label: 'Kala Namak & Fresh Lemon', calories: 4, protein: 0.1, carbs: 1.0, fats: 0.0, fiber: 0.1, category: 'Seasoning'),
          CatalogAddonOption(id: 'mint_leaves', label: 'Fresh Crushed Mint Leaves', calories: 2, protein: 0.1, carbs: 0.4, fats: 0.0, fiber: 0.2, category: 'Seasoning'),
        ],
      );
    }

    // 9C. Whole Fruits (Apple, Banana, Mango, Orange, Guava, Pear, Peach, Plum, Kiwi, Avocado, etc.)
    if (isFruit) {
      return const FoodServingSpec(
        foodType: 'whole_fruit',
        unitName: 'fruit',
        countLabel: 'Number of Fruits Eaten',
        countOptions: [1, 2, 3, 4, 5, 6],
        baseWeightG: 150,
        sizeOptions: [
          ServingSizeOption(label: 'Small Fruit / 1/2 Piece (75g)', multiplier: 0.5, defaultWeightG: 75),
          ServingSizeOption(label: 'Medium Standard Fruit (150g)', multiplier: 1.0, defaultWeightG: 150),
          ServingSizeOption(label: 'Large / Jumbo Fruit (220g)', multiplier: 1.47, defaultWeightG: 220),
          ServingSizeOption(label: 'Cut Slices (8-10 slices - 150g)', multiplier: 1.0, defaultWeightG: 150),
          ServingSizeOption(label: '1 Cup Chopped (160g)', multiplier: 1.07, defaultWeightG: 160),
        ],
        contextualAddons: [
          CatalogAddonOption(id: 'chaat_masala', label: 'Chaat Masala Sprinkle (1/2 tsp)', calories: 5, protein: 0.1, carbs: 1.0, fats: 0.0, fiber: 0.2, category: 'Seasoning'),
          CatalogAddonOption(id: 'black_salt_lemon', label: 'Kala Namak & Fresh Lemon', calories: 4, protein: 0.1, carbs: 1.0, fats: 0.0, fiber: 0.1, category: 'Seasoning'),
          CatalogAddonOption(id: 'honey_drizzle', label: 'Pure Wild Honey Drizzle (1 tsp)', calories: 32, protein: 0.0, carbs: 8.5, fats: 0.0, fiber: 0.0, category: 'Toppings & Drizzles'),
          CatalogAddonOption(id: 'chilli_salt', label: 'Street-Style Chilli & Salt', calories: 4, protein: 0.1, carbs: 0.8, fats: 0.0, fiber: 0.2, category: 'Seasoning'),
          CatalogAddonOption(id: 'chia_pumpkin_seeds', label: 'Chia & Roasted Pumpkin Seeds', calories: 45, protein: 1.8, carbs: 1.5, fats: 3.8, fiber: 1.4, category: 'Superfood Seeds'),
          CatalogAddonOption(id: 'peanut_butter_dip', label: 'Creamy Peanut Butter Dip (1 tbsp)', calories: 95, protein: 4.0, carbs: 3.5, fats: 8.0, fiber: 1.0, category: 'Dips & Spreads'),
          CatalogAddonOption(id: 'yogurt_honey_dip', label: 'Greek Yogurt & Honey Dip (2 tbsp)', calories: 50, protein: 2.5, carbs: 6.0, fats: 1.5, fiber: 0.0, category: 'Dips & Spreads'),
        ],
      );
    }

    // 10. VEGETABLES & LEAFY GREENS (SLICES, STICKS, FLORETS, GREENS & WHOLE)
    final isVeg = lower.contains('cucumber') || lower.contains('kheera') || lower.contains('carrot') ||
        lower.contains('gajar') || (lower.contains('tomato') && !lower.contains('curry') && !lower.contains('soup')) ||
        (lower.contains('onion') && !lower.contains('curry')) || lower.contains('spinach') ||
        lower.contains('palak') || lower.contains('thotakura') || lower.contains('amaranth') ||
        lower.contains('moringa') || lower.contains('munagaku') || lower.contains('drumstick leaves') ||
        lower.contains('gongura') || lower.contains('bathua') || lower.contains('methi') ||
        lower.contains('fenugreek') || lower.contains('curry leaves') || lower.contains('karivepaku') ||
        lower.contains('coriander') || lower.contains('cilantro') || lower.contains('mint') ||
        lower.contains('pudina') || lower.contains('bachali') || lower.contains('kalmi') ||
        lower.contains('water spinach') || lower.contains('kale') || lower.contains('lettuce') ||
        lower.contains('arugula') || lower.contains('keerai') || lower.contains('saag') ||
        lower.contains('sarson') || lower.contains('broccoli') || lower.contains('cauliflower') ||
        lower.contains('gobi') || lower.contains('cabbage') || lower.contains('capsicum') ||
        lower.contains('bell pepper') || lower.contains('beetroot') || lower.contains('chukandar') ||
        lower.contains('radish') || lower.contains('mooli') || lower.contains('sweet potato') ||
        lower.contains('shakarkandi') || (lower.contains('potato') && !lower.contains('chips')) ||
        lower.contains('aloo') || lower.contains('bhindi') || lower.contains('okra') ||
        lower.contains('ladies finger') || lower.contains('lauki') || lower.contains('bottle gourd') ||
        lower.contains('karela') || lower.contains('bitter gourd') || lower.contains('peas') ||
        lower.contains('matar') || lower.contains('sweet corn') || lower.contains('corn on the cob') ||
        lower.contains('beans') || lower.contains('mushroom') || lower.contains('zucchini') ||
        lower.contains('celery') || lower.contains('asparagus');

    // 10A. Veggie Slices & Sticks (Cucumber slices, Tomato slices, Onion rings, Carrot sticks/rounds, Beetroot)
    if (isVeg && (lower.contains('slice') || (lower.contains('stick') && !lower.contains('drumstick')) ||
        lower.contains('onion ring') || lower.contains(' rings') || lower.contains('rounds') || lower.contains('cucumber') ||
        lower.contains('kheera') || lower.contains('tomato') || lower.contains('onion') ||
        lower.contains('beetroot') || lower.contains('radish') || lower.contains('celery'))) {
      final unit = lower.contains('stick') ? 'stick' : (lower.contains('ring') ? 'ring' : 'slice');
      return FoodServingSpec(
        foodType: 'veggie_slices',
        unitName: unit,
        countLabel: 'Number of Slices / Sticks',
        countOptions: const [2, 4, 6, 8, 10, 12, 15, 20],
        baseWeightG: 60,
        sizeOptions: const [
          ServingSizeOption(label: 'Few Slices / 5 pcs (~30g)', multiplier: 0.5, defaultWeightG: 30),
          ServingSizeOption(label: 'Standard Portion / 10 pcs (~60g)', multiplier: 1.0, defaultWeightG: 60),
          ServingSizeOption(label: 'Full Plate Slices / 20 pcs (~120g)', multiplier: 2.0, defaultWeightG: 120),
          ServingSizeOption(label: '1 Whole Veggie (~180g)', multiplier: 3.0, defaultWeightG: 180),
        ],
        contextualAddons: const [
          CatalogAddonOption(id: 'black_salt_lemon', label: 'Fresh Lemon Drizzle & Black Salt', calories: 4, protein: 0.1, carbs: 1.0, fats: 0.0, fiber: 0.1, category: 'Seasoning'),
          CatalogAddonOption(id: 'chaat_masala', label: 'Tangy Chaat Masala Sprinkle', calories: 5, protein: 0.1, carbs: 1.0, fats: 0.0, fiber: 0.2, category: 'Seasoning'),
          CatalogAddonOption(id: 'black_pepper_salt', label: 'Cracked Black Pepper & Sea Salt', calories: 4, protein: 0.1, carbs: 0.8, fats: 0.0, fiber: 0.2, category: 'Seasoning'),
          CatalogAddonOption(id: 'olive_oil', label: 'Extra Virgin Olive Oil (1 tsp)', calories: 40, protein: 0.0, carbs: 0.0, fats: 4.5, fiber: 0.0, category: 'Dressings & Oils'),
          CatalogAddonOption(id: 'hummus_dip', label: 'Creamy Hummus Dip (2 tbsp)', calories: 50, protein: 1.8, carbs: 4.2, fats: 3.0, fiber: 1.5, category: 'Healthy Dips'),
          CatalogAddonOption(id: 'tzatziki_dip', label: 'Greek Tzatziki Cucumber Dip (2 tbsp)', calories: 35, protein: 1.8, carbs: 2.0, fats: 2.0, fiber: 0.2, category: 'Healthy Dips'),
          CatalogAddonOption(id: 'ranch_dip', label: 'Creamy Ranch Dip (1 tbsp)', calories: 70, protein: 0.5, carbs: 1.8, fats: 7.0, fiber: 0.0, category: 'Healthy Dips'),
          CatalogAddonOption(id: 'feta_cheese_crumbles', label: 'Crumbled Feta / Fresh Paneer (20g)', calories: 55, protein: 3.0, carbs: 0.8, fats: 4.5, fiber: 0.0, category: 'Toppings'),
        ],
      );
    }

    // 10B. Veggie Florets, Greens & Cooked/Steamed Vegetables (Broccoli, Cauliflower, Spinach, Okra, Corn)
    if (isVeg) {
      return const FoodServingSpec(
        foodType: 'vegetable',
        unitName: 'cup / serving',
        countLabel: 'Number of Cups / Servings',
        countOptions: [1, 2, 3, 4, 5],
        baseWeightG: 120,
        sizeOptions: [
          ServingSizeOption(label: '1/2 Cup / Side Serving (60g)', multiplier: 0.5, defaultWeightG: 60),
          ServingSizeOption(label: '1 Cup Florets / Cooked (120g)', multiplier: 1.0, defaultWeightG: 120),
          ServingSizeOption(label: 'Generous Meal Bowl (200g)', multiplier: 1.67, defaultWeightG: 200),
          ServingSizeOption(label: '1 Whole Piece (100g)', multiplier: 0.83, defaultWeightG: 100),
        ],
        contextualAddons: [
          CatalogAddonOption(id: 'olive_oil', label: 'Extra Virgin Olive Oil (1 tsp)', calories: 40, protein: 0.0, carbs: 0.0, fats: 4.5, fiber: 0.0, category: 'Dressings & Oils'),
          CatalogAddonOption(id: 'black_salt_lemon', label: 'Fresh Lemon Drizzle & Black Salt', calories: 4, protein: 0.1, carbs: 1.0, fats: 0.0, fiber: 0.1, category: 'Seasoning'),
          CatalogAddonOption(id: 'chaat_masala', label: 'Tangy Chaat Masala Sprinkle', calories: 5, protein: 0.1, carbs: 1.0, fats: 0.0, fiber: 0.2, category: 'Seasoning'),
          CatalogAddonOption(id: 'black_pepper_salt', label: 'Cracked Black Pepper & Sea Salt', calories: 4, protein: 0.1, carbs: 0.8, fats: 0.0, fiber: 0.2, category: 'Seasoning'),
          CatalogAddonOption(id: 'desi_ghee', label: 'Pure Desi Ghee Drizzle (1 tsp)', calories: 45, protein: 0.0, carbs: 0.0, fats: 5.0, fiber: 0.0, category: 'Ghee & Oils'),
          CatalogAddonOption(id: 'hummus_dip', label: 'Creamy Hummus Dip (2 tbsp)', calories: 50, protein: 1.8, carbs: 4.2, fats: 3.0, fiber: 1.5, category: 'Healthy Dips'),
          CatalogAddonOption(id: 'ranch_dip', label: 'Creamy Ranch Dip (1 tbsp)', calories: 70, protein: 0.5, carbs: 1.8, fats: 7.0, fiber: 0.0, category: 'Healthy Dips'),
        ],
      );
    }

    // 11. SALADS & HEALTHY BOWLS
    if (lower.contains('salad') || lower.contains('bowl') || lower.contains('sprouts')) {
      return const FoodServingSpec(
        foodType: 'salad',
        unitName: 'bowl',
        countLabel: 'Bowls',
        countOptions: [1, 2, 3],
        baseWeightG: 200,
        sizeOptions: [
          ServingSizeOption(label: 'Side Salad (120g)', multiplier: 0.6, defaultWeightG: 120),
          ServingSizeOption(label: 'Standard Meal Salad (200g)', multiplier: 1.0, defaultWeightG: 200),
          ServingSizeOption(label: 'Large Protein Bowl (320g)', multiplier: 1.6, defaultWeightG: 320),
        ],
        contextualAddons: [
          CatalogAddonOption(id: 'olive_oil', label: 'Extra Virgin Olive Oil (1 tsp)', calories: 40, protein: 0.0, carbs: 0.0, fats: 4.5, fiber: 0.0, category: 'Ghee & Oils'),
          CatalogAddonOption(id: 'curd', label: 'Greek Yogurt / Hung Curd (2 tbsp)', calories: 45, protein: 3.5, carbs: 2.0, fats: 2.5, fiber: 0.0, category: 'Dressings & Extras'),
          CatalogAddonOption(id: 'boiled_egg', label: 'Boiled Egg (1 whole)', calories: 78, protein: 6.3, carbs: 0.6, fats: 5.3, fiber: 0.0, category: 'Protein Extras'),
          CatalogAddonOption(id: 'paneer_cubes', label: 'Fresh Paneer / Feta Cubes (40g)', calories: 95, protein: 7.2, carbs: 1.5, fats: 7.0, fiber: 0.0, category: 'Protein Extras'),
          CatalogAddonOption(id: 'nuts', label: 'Roasted Pumpkin & Sunflower Seeds', calories: 50, protein: 1.8, carbs: 1.8, fats: 4.2, fiber: 0.9, category: 'Sides & Extras'),
        ],
      );
    }

    // 15. BEVERAGES (Tea, Coffee, Lassi, Shakes, Juices)
    if (lower.contains('tea') || lower.contains('chai') || lower.contains('coffee') || lower.contains('lassi') || lower.contains('shake') || lower.contains('juice') || lower.contains('smoothie')) {
      return const FoodServingSpec(
        foodType: 'beverage',
        unitName: 'cup / glass',
        countLabel: 'Number of Cups',
        countOptions: [1, 2, 3, 4],
        baseWeightG: 180,
        sizeOptions: [
          ServingSizeOption(label: 'Small / Cutting (100 ml)', multiplier: 0.55, defaultWeightG: 100),
          ServingSizeOption(label: 'Standard Cup (180 ml)', multiplier: 1.0, defaultWeightG: 180),
          ServingSizeOption(label: 'Large Mug / Tall Glass (300 ml)', multiplier: 1.65, defaultWeightG: 300),
        ],
        contextualAddons: [
          CatalogAddonOption(id: 'extra_sugar', label: 'Sugar / Jaggery (+1 tsp)', calories: 25, protein: 0.0, carbs: 6.0, fats: 0.0, fiber: 0.0, category: 'Sweeteners'),
          CatalogAddonOption(id: 'extra_milk', label: 'Full Cream Milk (50 ml)', calories: 35, protein: 1.6, carbs: 2.4, fats: 2.1, fiber: 0.0, category: 'Dairy Extras'),
          CatalogAddonOption(id: 'fresh_cream', label: 'Whipped Cream / Malai Float', calories: 50, protein: 0.5, carbs: 0.8, fats: 5.2, fiber: 0.0, category: 'Dairy Extras'),
        ],
      );
    }

    // 12. GENERAL FOOD (All other items in 336k+ datasets)
    final unit = record?.servingUnit.isNotEmpty == true ? record!.servingUnit : 'serving';
    final weight = record?.servingWeightG != null && record!.servingWeightG > 0 ? record.servingWeightG : 150;

    return FoodServingSpec(
      foodType: 'general',
      unitName: unit,
      countLabel: 'Serving Quantity',
      countOptions: const [1, 2, 3, 4, 5],
      baseWeightG: weight,
      sizeOptions: [
        ServingSizeOption(label: 'Small Portion', multiplier: 0.7, defaultWeightG: (weight * 0.7).round()),
        ServingSizeOption(label: 'Standard Serving ($weight g)', multiplier: 1.0, defaultWeightG: weight),
        ServingSizeOption(label: 'Large / Hungry (+50%)', multiplier: 1.5, defaultWeightG: (weight * 1.5).round()),
      ],
      contextualAddons: const [
        // Ghee & Oils
        CatalogAddonOption(id: 'desi_ghee', label: 'Pure Desi Ghee (1 tsp)', calories: 45, protein: 0.0, carbs: 0.0, fats: 5.0, fiber: 0.0, category: 'Ghee & Oils'),
        CatalogAddonOption(id: 'extra_oil', label: 'Extra Oil (1 tsp)', calories: 40, protein: 0.0, carbs: 0.0, fats: 4.5, fiber: 0.0, category: 'Ghee & Oils'),
        CatalogAddonOption(id: 'olive_oil', label: 'Extra Virgin Olive Oil (1 tsp)', calories: 40, protein: 0.0, carbs: 0.0, fats: 4.5, fiber: 0.0, category: 'Ghee & Oils'),
        CatalogAddonOption(id: 'white_butter', label: 'Fresh White Butter (Makhan)', calories: 55, protein: 0.2, carbs: 0.1, fats: 6.0, fiber: 0.0, category: 'Ghee & Oils'),

        // Pickles & Chutneys
        CatalogAddonOption(id: 'mango_pickle', label: 'Traditional Mango Pickle', calories: 22, protein: 0.3, carbs: 1.5, fats: 1.8, fiber: 0.4, category: 'Pickles'),
        CatalogAddonOption(id: 'lemon_pickle', label: 'Spicy Lemon Pickle', calories: 15, protein: 0.2, carbs: 1.8, fats: 0.8, fiber: 0.5, category: 'Pickles'),
        CatalogAddonOption(id: 'coconut_chutney', label: 'Fresh Coconut Chutney', calories: 45, protein: 0.8, carbs: 2.2, fats: 4.0, fiber: 1.0, category: 'Chutneys'),
        CatalogAddonOption(id: 'pudina_chutney', label: 'Green Mint Chutney', calories: 22, protein: 0.8, carbs: 2.5, fats: 0.9, fiber: 1.1, category: 'Chutneys'),

        // Sides
        CatalogAddonOption(id: 'curd', label: 'Fresh Curd / Dahi (1 bowl)', calories: 60, protein: 3.5, carbs: 4.5, fats: 3.2, fiber: 0.0, category: 'Sides & Extras'),
        CatalogAddonOption(id: 'sambar', label: 'Hot Vegetable Sambar', calories: 65, protein: 3.2, carbs: 9.5, fats: 1.8, fiber: 2.2, category: 'Sides & Extras'),
        CatalogAddonOption(id: 'onion_salad', label: 'Lachha Onion with Lemon', calories: 15, protein: 0.4, carbs: 3.2, fats: 0.1, fiber: 0.7, category: 'Sides & Extras'),
      ],
    );
  }
}
