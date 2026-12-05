enum AddonType {
  counter,
  toggle,
  singleChoice,
  multiChoice,
}

class FoodAddonOption {
  final String id;
  final String label;

  const FoodAddonOption({
    required this.id,
    required this.label,
  });
}

class FoodAddon {
  final String id;
  final String title;
  final AddonType type;
  final int min;
  final int max;
  final List<FoodAddonOption> options;

  const FoodAddon({
    required this.id,
    required this.title,
    required this.type,
    this.min = 0,
    this.max = 10,
    this.options = const [],
  });
}

final Map<String, List<FoodAddon>> foodAddons = {
  // -------- SOUTH INDIAN BREAKFAST --------
  "dosa": [
    const FoodAddon(
        id: "count",
        title: "Number of Dosa",
        type: AddonType.counter,
        min: 1,
        max: 6),
    const FoodAddon(
      id: "chutneys",
      title: "Chutneys & Sauces",
      type: AddonType.multiChoice,
      options: [
        FoodAddonOption(id: "coconut_chutney", label: "Coconut Chutney"),
        FoodAddonOption(id: "peanut_chutney", label: "Peanut (Palli) Chutney"),
        FoodAddonOption(id: "tomato_chutney", label: "Tomato Onion Chutney"),
        FoodAddonOption(id: "allam_chutney", label: "Allam (Ginger) Chutney"),
        FoodAddonOption(id: "pudina_chutney", label: "Pudina Mint Chutney"),
      ],
    ),
    const FoodAddon(
      id: "fats",
      title: "Ghee & Oils",
      type: AddonType.multiChoice,
      options: [
        FoodAddonOption(id: "desi_ghee", label: "Pure Desi Ghee (1 tsp)"),
        FoodAddonOption(id: "extra_ghee_2tsp", label: "Crisp Roast Ghee (2 tsp)"),
        FoodAddonOption(id: "extra_oil", label: "Extra Oil (1 tsp)"),
        FoodAddonOption(id: "ghee_karam_podi", label: "Ghee Karam Podi"),
        FoodAddonOption(id: "white_butter", label: "Makhan / White Butter"),
      ],
    ),
    const FoodAddon(
      id: "pickles_sides",
      title: "Pickles & Sides",
      type: AddonType.multiChoice,
      options: [
        FoodAddonOption(id: "sambar", label: "Hot Sambar"),
        FoodAddonOption(id: "potato_masala", label: "Aloo Potato Masala"),
        FoodAddonOption(id: "mango_pickle", label: "Avakaya Mango Pickle"),
        FoodAddonOption(id: "lemon_pickle", label: "Lemon Pickle"),
        FoodAddonOption(id: "gongura_pickle", label: "Gongura Pachadi"),
      ],
    ),
  ],

  "idli": [
    const FoodAddon(
        id: "count",
        title: "Number of Idli",
        type: AddonType.counter,
        min: 1,
        max: 6),
    const FoodAddon(
      id: "chutneys",
      title: "Chutneys",
      type: AddonType.multiChoice,
      options: [
        FoodAddonOption(id: "coconut_chutney", label: "Coconut Chutney"),
        FoodAddonOption(id: "peanut_chutney", label: "Peanut Chutney"),
        FoodAddonOption(id: "tomato_chutney", label: "Tomato Chutney"),
        FoodAddonOption(id: "allam_chutney", label: "Allam Chutney"),
      ],
    ),
    const FoodAddon(
      id: "ghee_oils",
      title: "Ghee & Podi",
      type: AddonType.multiChoice,
      options: [
        FoodAddonOption(id: "desi_ghee", label: "Hot Desi Ghee Dollop"),
        FoodAddonOption(id: "ghee_karam_podi", label: "Gunpowder Karam Podi + Ghee"),
        FoodAddonOption(id: "extra_oil", label: "Extra Gingelly Oil"),
      ],
    ),
    const FoodAddon(
      id: "sides",
      title: "Sides & Pickles",
      type: AddonType.multiChoice,
      options: [
        FoodAddonOption(id: "sambar", label: "Vegetable Sambar"),
        FoodAddonOption(id: "mango_pickle", label: "Mango Achaar / Avakaya"),
        FoodAddonOption(id: "gongura_pickle", label: "Gongura Pachadi"),
      ],
    ),
  ],

  "vada": [
    const FoodAddon(
        id: "count",
        title: "Number of Vada",
        type: AddonType.counter,
        min: 1,
        max: 6),
    const FoodAddon(
      id: "sides",
      title: "Chutneys & Sambar",
      type: AddonType.multiChoice,
      options: [
        FoodAddonOption(id: "coconut_chutney", label: "Fresh Coconut Chutney"),
        FoodAddonOption(id: "sambar", label: "Vada Sambar Dip"),
        FoodAddonOption(id: "tomato_chutney", label: "Tomato Chutney"),
      ],
    ),
  ],

  "upma": [
    const FoodAddon(
        id: "plate", title: "Bowls", type: AddonType.counter, min: 1, max: 4),
    const FoodAddon(
      id: "sides",
      title: "Chutneys & Pickles",
      type: AddonType.multiChoice,
      options: [
        FoodAddonOption(id: "coconut_chutney", label: "Coconut Chutney"),
        FoodAddonOption(id: "allam_chutney", label: "Allam Ginger Chutney"),
        FoodAddonOption(id: "desi_ghee", label: "Desi Ghee Spoonful"),
        FoodAddonOption(id: "mango_pickle", label: "Avakaya Mango Pickle"),
        FoodAddonOption(id: "sambar", label: "Hot Sambar"),
      ],
    ),
  ],

  "boiled_egg": [
    const FoodAddon(
        id: "count",
        title: "Egg Count",
        type: AddonType.counter,
        min: 1,
        max: 6),
  ],

  "omelette": [
    const FoodAddon(
      id: "eggs",
      title: "Egg Count",
      type: AddonType.singleChoice,
      options: [
        FoodAddonOption(id: "1", label: "Single Egg"),
        FoodAddonOption(id: "2", label: "Double Egg"),
      ],
    ),
    const FoodAddon(
      id: "extras",
      title: "Add-ons",
      type: AddonType.multiChoice,
      options: [
        FoodAddonOption(id: "extra_cheese", label: "Melted Cheese"),
        FoodAddonOption(id: "extra_oil", label: "Extra Butter / Oil"),
      ],
    ),
  ],

  // -------- BREADS & ROTI --------
  "roti": [
    const FoodAddon(
        id: "count",
        title: "Number of Roti",
        type: AddonType.counter,
        min: 1,
        max: 8),
    const FoodAddon(
      id: "fats",
      title: "Ghee & Butter",
      type: AddonType.multiChoice,
      options: [
        FoodAddonOption(id: "desi_ghee", label: "Desi Ghee Spread (1 tsp)"),
        FoodAddonOption(id: "white_butter", label: "Makhan / White Butter"),
        FoodAddonOption(id: "extra_oil", label: "Extra Oil (1 tsp)"),
      ],
    ),
    const FoodAddon(
      id: "pickles_sides",
      title: "Pickles & Accompaniments",
      type: AddonType.multiChoice,
      options: [
        FoodAddonOption(id: "mango_pickle", label: "Punjabi Mango Achaar"),
        FoodAddonOption(id: "mixed_pickle", label: "Mixed Vegetable Pickle"),
        FoodAddonOption(id: "lemon_pickle", label: "Lemon Pickle"),
        FoodAddonOption(id: "curd", label: "Fresh Dahi / Curd"),
        FoodAddonOption(id: "boondi_raita", label: "Boondi Raita"),
        FoodAddonOption(id: "onion_salad", label: "Lachha Onion Salad"),
      ],
    ),
  ],

  "chapati": [
    const FoodAddon(
        id: "count",
        title: "Number of Chapati",
        type: AddonType.counter,
        min: 1,
        max: 8),
    const FoodAddon(
      id: "fats",
      title: "Ghee & Butter",
      type: AddonType.multiChoice,
      options: [
        FoodAddonOption(id: "desi_ghee", label: "Pure Desi Ghee (1 tsp)"),
        FoodAddonOption(id: "white_butter", label: "White Butter / Makhan"),
        FoodAddonOption(id: "extra_oil", label: "Extra Oil (1 tsp)"),
      ],
    ),
    const FoodAddon(
      id: "pickles_sides",
      title: "Pickles & Sides",
      type: AddonType.multiChoice,
      options: [
        FoodAddonOption(id: "mango_pickle", label: "Mango Pickle"),
        FoodAddonOption(id: "curd", label: "Fresh Curd / Dahi"),
        FoodAddonOption(id: "dal_tadka_side", label: "Dal Tadka Cup"),
        FoodAddonOption(id: "onion_salad", label: "Lachha Onion & Lemon"),
      ],
    ),
  ],

  "paratha": [
    const FoodAddon(
        id: "count",
        title: "Number of Parathas",
        type: AddonType.counter,
        min: 1,
        max: 6),
    const FoodAddon(
      id: "fats",
      title: "Butter & Ghee",
      type: AddonType.multiChoice,
      options: [
        FoodAddonOption(id: "white_butter", label: "Makhan / White Butter"),
        FoodAddonOption(id: "desi_ghee", label: "Desi Ghee (1 tsp)"),
        FoodAddonOption(id: "extra_oil", label: "Extra Oil"),
      ],
    ),
    const FoodAddon(
      id: "pickles_sides",
      title: "Achaar & Dahi",
      type: AddonType.multiChoice,
      options: [
        FoodAddonOption(id: "mango_pickle", label: "Mango Achaar"),
        FoodAddonOption(id: "mixed_pickle", label: "Mixed Pickle"),
        FoodAddonOption(id: "chilli_pickle", label: "Green Chilli Pickle"),
        FoodAddonOption(id: "curd", label: "Fresh Dahi / Curd"),
        FoodAddonOption(id: "boondi_raita", label: "Boondi Raita"),
        FoodAddonOption(id: "pudina_chutney", label: "Mint Chutney"),
      ],
    ),
  ],

  "puri": [
    const FoodAddon(
        id: "count",
        title: "Number of Puri",
        type: AddonType.counter,
        min: 1,
        max: 8),
    const FoodAddon(
      id: "sides",
      title: "Bhaji & Pickles",
      type: AddonType.multiChoice,
      options: [
        FoodAddonOption(id: "potato_masala", label: "Aloo Bhaji / Potato Masala"),
        FoodAddonOption(id: "mango_pickle", label: "Mango Pickle"),
        FoodAddonOption(id: "onion_salad", label: "Sliced Onions & Lemon"),
      ],
    ),
  ],

  // -------- RICE & BIRYANI --------
  "chicken_biryani": [
    const FoodAddon(
        id: "plate", title: "Plates", type: AddonType.counter, min: 1, max: 4),
    const FoodAddon(
      id: "gravies_raitas",
      title: "Raitas & Gravy",
      type: AddonType.multiChoice,
      options: [
        FoodAddonOption(id: "raita", label: "Cool Onion Cucumber Raita"),
        FoodAddonOption(id: "boondi_raita", label: "Spiced Boondi Raita"),
        FoodAddonOption(id: "salan", label: "Mirchi Ka Salan"),
      ],
    ),
    const FoodAddon(
      id: "extras",
      title: "Ghee & Accompaniments",
      type: AddonType.multiChoice,
      options: [
        FoodAddonOption(id: "desi_ghee", label: "Desi Ghee Pour (1 tsp)"),
        FoodAddonOption(id: "boiled_egg", label: "Boiled Egg (1 whole)"),
        FoodAddonOption(id: "birista", label: "Fried Crispy Onions"),
        FoodAddonOption(id: "papad", label: "Roasted Papad"),
        FoodAddonOption(id: "mango_pickle", label: "Lime / Mango Pickle"),
      ],
    ),
  ],

  "rice": [
    const FoodAddon(
        id: "plate", title: "Plates", type: AddonType.counter, min: 1, max: 4),
    const FoodAddon(
      id: "ghee_oils",
      title: "Ghee, Podi & Oils",
      type: AddonType.multiChoice,
      options: [
        FoodAddonOption(id: "desi_ghee", label: "Pure Desi Ghee (1 tsp)"),
        FoodAddonOption(id: "extra_ghee_2tsp", label: "Double Ghee (2 tsp)"),
        FoodAddonOption(id: "extra_oil", label: "Gingelly / Sesame Oil (1 tsp)"),
        FoodAddonOption(id: "ghee_karam_podi", label: "Kandi / Karam Podi + Ghee"),
      ],
    ),
    const FoodAddon(
      id: "pickles_chutneys",
      title: "Pickles & Chutneys",
      type: AddonType.multiChoice,
      options: [
        FoodAddonOption(id: "mango_pickle", label: "Avakaya Mango Pickle"),
        FoodAddonOption(id: "gongura_pickle", label: "Gongura Pachadi"),
        FoodAddonOption(id: "lemon_pickle", label: "Lemon Pickle"),
        FoodAddonOption(id: "coconut_chutney", label: "Fresh Coconut Chutney"),
        FoodAddonOption(id: "tomato_chutney", label: "Tomato Thokku"),
      ],
    ),
    const FoodAddon(
      id: "sides",
      title: "Sides & Accompaniments",
      type: AddonType.multiChoice,
      options: [
        FoodAddonOption(id: "curd", label: "Fresh Curd / Dahi"),
        FoodAddonOption(id: "sambar", label: "Hot Sambar"),
        FoodAddonOption(id: "papad", label: "Roasted Papad / Appalam"),
        FoodAddonOption(id: "fried_chillies", label: "Fried Curd Chilli"),
      ],
    ),
  ],

  "dal_curry": [
    const FoodAddon(
        id: "serving",
        title: "Servings",
        type: AddonType.counter,
        min: 1,
        max: 4),
    const FoodAddon(
      id: "enhancements",
      title: "Ghee Tadka & Enhancements",
      type: AddonType.multiChoice,
      options: [
        FoodAddonOption(id: "desi_ghee", label: "Desi Ghee Tadka (1 tsp)"),
        FoodAddonOption(id: "extra_oil", label: "Extra Oil (1 tsp)"),
        FoodAddonOption(id: "white_butter", label: "Makhan / Butter Dollop"),
        FoodAddonOption(id: "fresh_cream", label: "Fresh Cream Swirl"),
      ],
    ),
    const FoodAddon(
      id: "pickles_sides",
      title: "Pickles & Sides",
      type: AddonType.multiChoice,
      options: [
        FoodAddonOption(id: "mango_pickle", label: "Mango Achaar"),
        FoodAddonOption(id: "papad", label: "Roasted Papad"),
        FoodAddonOption(id: "onion_salad", label: "Lachha Onion & Lemon"),
      ],
    ),
  ],

  "sambar": [
    const FoodAddon(
        id: "bowl", title: "Bowls", type: AddonType.counter, min: 1, max: 4),
    const FoodAddon(
      id: "ghee_sides",
      title: "Ghee & Sides",
      type: AddonType.multiChoice,
      options: [
        FoodAddonOption(id: "desi_ghee", label: "Desi Ghee Spoonful"),
        FoodAddonOption(id: "papad", label: "Crispy Appalam"),
      ],
    ),
  ],

  // -------- FAST FOOD --------
  "burger": [
    const FoodAddon(
      id: "type",
      title: "Burger Type",
      type: AddonType.singleChoice,
      options: [
        FoodAddonOption(id: "veg", label: "Veg Patty"),
        FoodAddonOption(id: "chicken", label: "Chicken Patty"),
      ],
    ),
    const FoodAddon(
      id: "extras",
      title: "Cheese & Sauces",
      type: AddonType.multiChoice,
      options: [
        FoodAddonOption(id: "extra_cheese", label: "Extra Cheddar Cheese Slice"),
        FoodAddonOption(id: "mayo_dip", label: "Garlic Mayo / Aioli"),
        FoodAddonOption(id: "jalapenos", label: "Pickled Jalapenos"),
      ],
    ),
  ],

  "pizza": [
    const FoodAddon(
      id: "size",
      title: "Pizza Size",
      type: AddonType.singleChoice,
      options: [
        FoodAddonOption(id: "small", label: "Small (4 slices)"),
        FoodAddonOption(id: "medium", label: "Medium (6 slices)"),
        FoodAddonOption(id: "large", label: "Large (8 slices)"),
      ],
    ),
    const FoodAddon(
      id: "extras",
      title: "Crust & Cheese",
      type: AddonType.multiChoice,
      options: [
        FoodAddonOption(id: "extra_cheese", label: "Extra Mozzarella Cheese"),
        FoodAddonOption(id: "mayo_dip", label: "Cheesy Garlic Dip"),
        FoodAddonOption(id: "jalapenos", label: "Jalapenos & Black Olives"),
        FoodAddonOption(id: "olive_oil", label: "Extra Virgin Olive Oil Drizzle"),
      ],
    ),
  ],

  "noodles": [
    const FoodAddon(
      id: "type",
      title: "Noodles Type",
      type: AddonType.singleChoice,
      options: [
        FoodAddonOption(id: "veg", label: "Veg"),
        FoodAddonOption(id: "egg", label: "Egg"),
        FoodAddonOption(id: "chicken", label: "Chicken"),
      ],
    ),
    const FoodAddon(
      id: "extras",
      title: "Sauces & Oils",
      type: AddonType.multiChoice,
      options: [
        FoodAddonOption(id: "extra_oil", label: "Extra Chilli / Sesame Oil"),
      ],
    ),
  ],

  "samosa": [
    const FoodAddon(
        id: "count",
        title: "Number of Samosa",
        type: AddonType.counter,
        min: 1,
        max: 6),
    const FoodAddon(
      id: "chutneys",
      title: "Chutneys & Fried Chilli",
      type: AddonType.multiChoice,
      options: [
        FoodAddonOption(id: "pudina_chutney", label: "Teekha Mint Chutney"),
        FoodAddonOption(id: "sweet_imli_chutney", label: "Sweet Tamarind Chutney"),
        FoodAddonOption(id: "fried_chillies", label: "Salted Fried Chilli"),
      ],
    ),
  ],

  // -------- SWEETS / DRINKS --------
  "gulab_jamun": [
    const FoodAddon(
        id: "count", title: "Pieces", type: AddonType.counter, min: 1, max: 6),
    const FoodAddon(
      id: "toppings",
      title: "Toppings",
      type: AddonType.multiChoice,
      options: [
        FoodAddonOption(id: "rabdi", label: "Rich Malai Rabdi"),
        FoodAddonOption(id: "vanilla_scoop", label: "Vanilla Ice Cream Scoop"),
        FoodAddonOption(id: "nuts", label: "Crushed Pistachios"),
      ],
    ),
  ],

  "jalebi": [
    const FoodAddon(
        id: "count", title: "Pieces", type: AddonType.counter, min: 1, max: 8),
    const FoodAddon(
      id: "toppings",
      title: "Accompaniments",
      type: AddonType.multiChoice,
      options: [
        FoodAddonOption(id: "rabdi", label: "Thick Malai Rabdi"),
      ],
    ),
  ],

  "soft_drinks": [
    const FoodAddon(
        id: "glass", title: "Glasses", type: AddonType.counter, min: 1, max: 4),
  ],

  "mango_pickle": [
    const FoodAddon(
        id: "spoon", title: "Spoons", type: AddonType.counter, min: 1, max: 4),
  ],
  "manchurian": [
    const FoodAddon(
        id: "plate", title: "Plates", type: AddonType.counter, min: 1, max: 3),
  ],

  // -------- FRUITS & VEGGIES --------
  "fruit_slices": [
    const FoodAddon(
      id: "count",
      title: "Number of Slices",
      type: AddonType.counter,
      min: 1,
      max: 12,
    ),
    const FoodAddon(
      id: "seasoning",
      title: "Seasoning & Drizzles",
      type: AddonType.multiChoice,
      options: [
        FoodAddonOption(id: "chaat_masala", label: "Chaat Masala"),
        FoodAddonOption(id: "black_salt_lemon", label: "Kala Namak & Lemon"),
        FoodAddonOption(id: "honey_drizzle", label: "Pure Wild Honey (1 tsp)"),
        FoodAddonOption(id: "chilli_salt", label: "Street-Style Chilli & Salt"),
      ],
    ),
    const FoodAddon(
      id: "dips",
      title: "Superfoods & Dips",
      type: AddonType.multiChoice,
      options: [
        FoodAddonOption(id: "peanut_butter_dip", label: "Peanut Butter (1 tbsp)"),
        FoodAddonOption(id: "yogurt_honey_dip", label: "Greek Yogurt & Honey (2 tbsp)"),
        FoodAddonOption(id: "chia_pumpkin_seeds", label: "Chia & Pumpkin Seeds"),
      ],
    ),
  ],

  "fruit": [
    const FoodAddon(
      id: "count",
      title: "Number of Fruits",
      type: AddonType.counter,
      min: 1,
      max: 6,
    ),
    const FoodAddon(
      id: "seasoning",
      title: "Accompaniments",
      type: AddonType.multiChoice,
      options: [
        FoodAddonOption(id: "chaat_masala", label: "Chaat Masala"),
        FoodAddonOption(id: "black_salt_lemon", label: "Kala Namak & Lemon"),
        FoodAddonOption(id: "honey_drizzle", label: "Honey Drizzle"),
        FoodAddonOption(id: "peanut_butter_dip", label: "Peanut Butter (1 tbsp)"),
        FoodAddonOption(id: "yogurt_honey_dip", label: "Greek Yogurt & Honey"),
      ],
    ),
  ],

  "vegetable_slices": [
    const FoodAddon(
      id: "count",
      title: "Number of Slices",
      type: AddonType.counter,
      min: 2,
      max: 20,
    ),
    const FoodAddon(
      id: "dressings",
      title: "Dressings & Seasoning",
      type: AddonType.multiChoice,
      options: [
        FoodAddonOption(id: "black_salt_lemon", label: "Lemon Juice & Black Salt"),
        FoodAddonOption(id: "chaat_masala", label: "Chaat Masala"),
        FoodAddonOption(id: "black_pepper_salt", label: "Cracked Pepper & Salt"),
        FoodAddonOption(id: "olive_oil", label: "Extra Virgin Olive Oil (1 tsp)"),
      ],
    ),
    const FoodAddon(
      id: "dips",
      title: "Healthy Dips",
      type: AddonType.multiChoice,
      options: [
        FoodAddonOption(id: "hummus_dip", label: "Creamy Hummus (2 tbsp)"),
        FoodAddonOption(id: "tzatziki_dip", label: "Greek Tzatziki Dip (2 tbsp)"),
        FoodAddonOption(id: "ranch_dip", label: "Ranch Dip (1 tbsp)"),
        FoodAddonOption(id: "feta_cheese_crumbles", label: "Feta / Paneer Crumbles (20g)"),
      ],
    ),
  ],

  "vegetable": [
    const FoodAddon(
      id: "count",
      title: "Servings / Cups",
      type: AddonType.counter,
      min: 1,
      max: 5,
    ),
    const FoodAddon(
      id: "dressings",
      title: "Seasoning & Dips",
      type: AddonType.multiChoice,
      options: [
        FoodAddonOption(id: "olive_oil", label: "Olive Oil (1 tsp)"),
        FoodAddonOption(id: "black_salt_lemon", label: "Lemon Drizzle & Salt"),
        FoodAddonOption(id: "chaat_masala", label: "Chaat Masala"),
        FoodAddonOption(id: "hummus_dip", label: "Hummus Dip (2 tbsp)"),
        FoodAddonOption(id: "desi_ghee", label: "Desi Ghee (1 tsp)"),
      ],
    ),
  ],

  "hots_namkeen": [
    const FoodAddon(
      id: "count",
      title: "Servings / Bowls",
      type: AddonType.counter,
      min: 1,
      max: 5,
    ),
    const FoodAddon(
      id: "seasoning_sides",
      title: "Toppings & Chutneys",
      type: AddonType.multiChoice,
      options: [
        FoodAddonOption(id: "chaat_masala", label: "Chaat Masala"),
        FoodAddonOption(id: "fried_chillies", label: "Fried Green Chillies"),
        FoodAddonOption(id: "onion_salad", label: "Chopped Onions & Lemon"),
        FoodAddonOption(id: "sweet_imli_chutney", label: "Sweet Imli Chutney"),
        FoodAddonOption(id: "pudina_chutney", label: "Teekha Pudina Chutney"),
      ],
    ),
  ],

  "fruit_salad": [
    const FoodAddon(
      id: "count",
      title: "Number of Bowls",
      type: AddonType.counter,
      min: 1,
      max: 4,
    ),
    const FoodAddon(
      id: "toppings",
      title: "Drizzles & Toppings",
      type: AddonType.multiChoice,
      options: [
        FoodAddonOption(id: "honey_drizzle", label: "Pure Wild Honey (1 tsp)"),
        FoodAddonOption(id: "chia_pumpkin_seeds", label: "Chia & Pumpkin Seeds"),
        FoodAddonOption(id: "nuts", label: "Roasted Pistachios & Almonds"),
        FoodAddonOption(id: "chaat_masala", label: "Tangy Chaat Masala"),
        FoodAddonOption(id: "vanilla_scoop", label: "Vanilla Ice Cream Scoop"),
      ],
    ),
  ],

  "sweet": [
    const FoodAddon(
      id: "count",
      title: "Pieces / Servings",
      type: AddonType.counter,
      min: 1,
      max: 5,
    ),
    const FoodAddon(
      id: "toppings",
      title: "Accompaniments",
      type: AddonType.multiChoice,
      options: [
        FoodAddonOption(id: "rabdi", label: "Rich Malai Rabdi"),
        FoodAddonOption(id: "nuts", label: "Roasted Pistachios & Almonds"),
        FoodAddonOption(id: "vanilla_scoop", label: "Vanilla Ice Cream Scoop"),
        FoodAddonOption(id: "desi_ghee", label: "Desi Ghee Drizzle (1 tsp)"),
      ],
    ),
  ],

  "snack": [
    const FoodAddon(
      id: "count",
      title: "Pieces / Servings",
      type: AddonType.counter,
      min: 1,
      max: 6,
    ),
    const FoodAddon(
      id: "chutneys",
      title: "Chutneys & Sauces",
      type: AddonType.multiChoice,
      options: [
        FoodAddonOption(id: "pudina_chutney", label: "Spicy Mint Chutney"),
        FoodAddonOption(id: "sweet_imli_chutney", label: "Sweet Imli Chutney"),
        FoodAddonOption(id: "garlic_chutney", label: "Red Garlic Chutney"),
        FoodAddonOption(id: "crispy_sev", label: "Crunchy Sev"),
        FoodAddonOption(id: "curd", label: "Sweet Curd / Dahi"),
      ],
    ),
  ],

  "dry_fruits": [
    const FoodAddon(
      id: "count",
      title: "Pieces / Quantity",
      type: AddonType.counter,
      min: 1,
      max: 30,
    ),
    const FoodAddon(
      id: "preparations",
      title: "Preparation & Boosters",
      type: AddonType.multiChoice,
      options: [
        FoodAddonOption(id: "soaked_overnight", label: "Soaked Overnight (Peeled)"),
        FoodAddonOption(id: "ghee_roast", label: "Desi Ghee Roast (1 tsp)"),
        FoodAddonOption(id: "honey_drizzle", label: "Wild Honey Drizzle (1 tsp)"),
        FoodAddonOption(id: "warm_turmeric_milk", label: "Warm Turmeric Milk Cup"),
        FoodAddonOption(id: "superfood_seeds", label: "Chia & Pumpkin Seeds Booster"),
      ],
    ),
  ],
};
