import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:hiw/core/serving_catalog.dart';
import 'package:hiw/core/food_nutrition_database.dart';
import 'package:hiw/core/food_nutrition_base.dart';
import 'package:hiw/core/addon_nutrition_rules.dart';
import 'package:hiw/core/food_search_service.dart';

void main() {
  group('Comprehensive Fruits & Vegetables Serving Specs Tests', () {
    test('Fruit slices yield authentic slice units, wedge sizing, and seasoning add-ons', () {
      final watermelonSpec = ServingCatalog.getSpec('Watermelon Slices');
      expect(watermelonSpec.foodType, equals('fruit_slices'));
      expect(watermelonSpec.unitName, equals('slice'));
      expect(watermelonSpec.countLabel, contains('Slices'));
      expect(watermelonSpec.countOptions, containsAll([1, 2, 3, 4, 6, 8, 10, 12]));
      expect(watermelonSpec.sizeOptions.any((s) => s.label.contains('Wedge')), isTrue);
      expect(watermelonSpec.sizeOptions.any((s) => s.label.contains('Thin')), isTrue);
      expect(watermelonSpec.contextualAddons.any((a) => a.id == 'chaat_masala'), isTrue);
      expect(watermelonSpec.contextualAddons.any((a) => a.id == 'black_salt_lemon'), isTrue);
      expect(watermelonSpec.contextualAddons.any((a) => a.id == 'honey_drizzle'), isTrue);

      final appleSliceSpec = ServingCatalog.getSpec('Apple Slices');
      expect(appleSliceSpec.foodType, equals('fruit_slices'));
      expect(appleSliceSpec.unitName, equals('slice'));
      expect(appleSliceSpec.contextualAddons.any((a) => a.id == 'peanut_butter_dip'), isTrue);

      final mangoSliceSpec = ServingCatalog.getSpec('Mango Slices');
      expect(mangoSliceSpec.foodType, equals('fruit_slices'));
      expect(mangoSliceSpec.contextualAddons.any((a) => a.id == 'chilli_salt'), isTrue);
    });

    test('Whole fruits yield count of fruits eaten (1..6) and size portions (small, med, large, slices, cup)', () {
      final appleSpec = ServingCatalog.getSpec('Apple');
      expect(appleSpec.foodType, equals('whole_fruit'));
      expect(appleSpec.unitName, equals('fruit'));
      expect(appleSpec.countLabel, equals('Number of Fruits Eaten'));
      expect(appleSpec.countOptions, equals([1, 2, 3, 4, 5, 6]));
      expect(appleSpec.sizeOptions.any((s) => s.label.contains('Medium Standard')), isTrue);
      expect(appleSpec.sizeOptions.any((s) => s.label.contains('Small Fruit')), isTrue);
      expect(appleSpec.sizeOptions.any((s) => s.label.contains('Cut Slices')), isTrue);
      expect(appleSpec.sizeOptions.any((s) => s.label.contains('1 Cup Chopped')), isTrue);

      final bananaSpec = ServingCatalog.getSpec('Banana');
      expect(bananaSpec.foodType, equals('whole_fruit'));

      final guavaSpec = ServingCatalog.getSpec('Guava');
      expect(guavaSpec.foodType, equals('whole_fruit'));
      expect(guavaSpec.contextualAddons.any((a) => a.id == 'chaat_masala'), isTrue);
    });

    test('Berries and small fruits yield piece/cup quantities and superfood dips', () {
      final grapeSpec = ServingCatalog.getSpec('Grapes');
      expect(grapeSpec.foodType, equals('berries_grapes'));
      expect(grapeSpec.unitName, equals('grape'));
      expect(grapeSpec.countOptions, containsAll([5, 10, 15, 20, 25, 30]));
      expect(grapeSpec.sizeOptions.any((s) => s.label.contains('Handful')), isTrue);

      final berrySpec = ServingCatalog.getSpec('Strawberries');
      expect(berrySpec.foodType, equals('berries_grapes'));
      expect(berrySpec.contextualAddons.any((a) => a.id == 'yogurt_honey_dip'), isTrue);

      final cherrySpec = ServingCatalog.getSpec('Cherries');
      expect(cherrySpec.foodType, equals('berries_grapes'));
      expect(cherrySpec.unitName, equals('berry / piece'));
    });

    test('Vegetable slices yield slice/stick counts, full plate sizing, and authentic healthy dips', () {
      final cucumberSliceSpec = ServingCatalog.getSpec('Cucumber Slices');
      expect(cucumberSliceSpec.foodType, equals('veggie_slices'));
      expect(cucumberSliceSpec.unitName, equals('slice'));
      expect(cucumberSliceSpec.countOptions, containsAll([2, 4, 6, 8, 10, 12, 15, 20]));
      expect(cucumberSliceSpec.sizeOptions.any((s) => s.label.contains('Full Plate')), isTrue);
      expect(cucumberSliceSpec.contextualAddons.any((a) => a.id == 'black_salt_lemon'), isTrue);
      expect(cucumberSliceSpec.contextualAddons.any((a) => a.id == 'hummus_dip'), isTrue);
      expect(cucumberSliceSpec.contextualAddons.any((a) => a.id == 'tzatziki_dip'), isTrue);
      expect(cucumberSliceSpec.contextualAddons.any((a) => a.id == 'olive_oil'), isTrue);

      final tomatoSliceSpec = ServingCatalog.getSpec('Tomato Slices');
      expect(tomatoSliceSpec.foodType, equals('veggie_slices'));
      expect(tomatoSliceSpec.contextualAddons.any((a) => a.id == 'black_pepper_salt'), isTrue);

      final carrotStickSpec = ServingCatalog.getSpec('Carrot Sticks');
      expect(carrotStickSpec.foodType, equals('veggie_slices'));
      expect(carrotStickSpec.unitName, equals('stick'));
      expect(carrotStickSpec.contextualAddons.any((a) => a.id == 'ranch_dip'), isTrue);
    });

    test('Cooked, steamed, and florets vegetables yield cups/servings and seasonings', () {
      final broccoliSpec = ServingCatalog.getSpec('Broccoli Florets');
      expect(broccoliSpec.foodType, equals('vegetable'));
      expect(broccoliSpec.countOptions, equals([1, 2, 3, 4, 5]));
      expect(broccoliSpec.sizeOptions.any((s) => s.label.contains('1 Cup Florets')), isTrue);
      expect(broccoliSpec.contextualAddons.any((a) => a.id == 'olive_oil'), isTrue);

      final spinachSpec = ServingCatalog.getSpec('Spinach (Palak)');
      expect(spinachSpec.foodType, equals('vegetable'));

      final bhindiSpec = ServingCatalog.getSpec('Bhindi Okra');
      expect(bhindiSpec.foodType, equals('vegetable'));
    });

    test('Curries and dals yield katori (bowl) serving units and desi ghee / cream add-ons', () {
      final dalFrySpec = ServingCatalog.getSpec('Dal Fry');
      expect(dalFrySpec.foodType, equals('curry'));
      expect(dalFrySpec.unitName, contains('bowl'));
      expect(dalFrySpec.contextualAddons.any((a) => a.id == 'desi_ghee'), isTrue);

      final pappuSpec = ServingCatalog.getSpec('Andhra Pappu (Tomato Pappu)');
      expect(pappuSpec.foodType, equals('curry'));

      final rasamSpec = ServingCatalog.getSpec('Tomato Rasam');
      expect(rasamSpec.foodType, equals('curry'));

      final butterChickenSpec = ServingCatalog.getSpec('Butter Chicken');
      expect(butterChickenSpec.foodType, equals('curry'));
      expect(butterChickenSpec.contextualAddons.any((a) => a.id == 'fresh_cream'), isTrue);

      final avialSpec = ServingCatalog.getSpec('Avial');
      expect(avialSpec.foodType, equals('curry'));
    });

    test('Leafy greens (Amaranth, Moringa, Gongura, Methi, Sarson) yield authentic vegetable specs', () {
      final thotakuraSpec = ServingCatalog.getSpec('Amaranth Leaves (Thotakura)');
      expect(thotakuraSpec.foodType, equals('vegetable'));
      expect(thotakuraSpec.contextualAddons.any((a) => a.id == 'olive_oil'), isTrue);

      final moringaSpec = ServingCatalog.getSpec('Moringa Leaves (Munagaku)');
      expect(moringaSpec.foodType, equals('vegetable'));

      final gonguraSpec = ServingCatalog.getSpec('Fresh Gongura Leaves');
      expect(gonguraSpec.foodType, equals('vegetable'));

      final kaleSpec = ServingCatalog.getSpec('Kale (Raw Leaves)');
      expect(kaleSpec.foodType, equals('vegetable'));
    });
  });

  group('Food Nutrition Database Fruits & Veggies Indexing Tests', () {
    test('DB findMatch correctly indexes clean names, aliases, and handles plurals without false positives', () {
      final testJson = json.encode([
        {
          "name": "Apple",
          "region": "Global",
          "diet": "Veg",
          "meal_type": "Snack",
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
          "name": "Pineapple Rice",
          "region": "India",
          "diet": "Veg",
          "meal_type": "Lunch",
          "serving_unit": "1 plate",
          "serving_weight_g": 250,
          "calories_per_100g": 140,
          "protein_g": 2.5,
          "carbs_g": 26.0,
          "fats_g": 2.8,
          "fiber_g": 1.2,
          "healthy_score": 75.0,
          "micronutrients_per_100g": {}
        },
        {
          "name": "Watermelon Slices",
          "region": "Global",
          "diet": "Veg",
          "meal_type": "Snack",
          "serving_unit": "1 wedge",
          "serving_weight_g": 280,
          "calories_per_100g": 30,
          "protein_g": 0.6,
          "carbs_g": 7.6,
          "fats_g": 0.2,
          "fiber_g": 0.4,
          "healthy_score": 95.0,
          "micronutrients_per_100g": {}
        },
        {
          "name": "Spinach (Palak)",
          "region": "India",
          "diet": "Veg",
          "meal_type": "Dinner",
          "serving_unit": "1 cup",
          "serving_weight_g": 180,
          "calories_per_100g": 23,
          "protein_g": 3.0,
          "carbs_g": 3.8,
          "fats_g": 0.3,
          "fiber_g": 2.4,
          "healthy_score": 99.0,
          "micronutrients_per_100g": {}
        },
        {
          "name": "Cucumber Slices",
          "region": "Global",
          "diet": "Veg",
          "meal_type": "Salad",
          "serving_unit": "10 slices",
          "serving_weight_g": 60,
          "calories_per_100g": 15,
          "protein_g": 0.7,
          "carbs_g": 3.6,
          "fats_g": 0.1,
          "fiber_g": 0.5,
          "healthy_score": 98.0,
          "micronutrients_per_100g": {}
        },
        {
          "name": "Tomato",
          "region": "Global",
          "diet": "Veg",
          "meal_type": "Salad",
          "serving_unit": "1 medium tomato",
          "serving_weight_g": 123,
          "calories_per_100g": 18,
          "protein_g": 0.9,
          "carbs_g": 3.9,
          "fats_g": 0.2,
          "fiber_g": 1.2,
          "healthy_score": 96.0,
          "micronutrients_per_100g": {}
        }
      ]);

      final db = FoodNutritionDatabase();
      db.initWithJsonString(testJson);

      // Verify exact apple matches Apple, NOT Pineapple Rice
      final appleMatch = db.findMatch('apple');
      expect(appleMatch, isNotNull);
      expect(appleMatch!.name, equals('Apple'));

      // Verify plural apples matches Apple
      final applesMatch = db.findMatch('apples');
      expect(applesMatch, isNotNull);
      expect(applesMatch!.name, equals('Apple'));

      // Verify watermelon slices
      final wmMatch = db.findMatch('watermelon slices');
      expect(wmMatch, isNotNull);
      expect(wmMatch!.name, equals('Watermelon Slices'));

      // Verify spinach without parentheses matches Spinach (Palak)
      final spinachMatch = db.findMatch('spinach');
      expect(spinachMatch, isNotNull);
      expect(spinachMatch!.name, equals('Spinach (Palak)'));

      // Verify palak inside parentheses matches Spinach (Palak)
      final palakMatch = db.findMatch('palak');
      expect(palakMatch, isNotNull);
      expect(palakMatch!.name, equals('Spinach (Palak)'));

      // Verify cucumber slices
      final cucMatch = db.findMatch('cucumber slices');
      expect(cucMatch, isNotNull);
      expect(cucMatch!.name, equals('Cucumber Slices'));

      // Verify plural tomatoes matches Tomato
      final tomatoesMatch = db.findMatch('tomatoes');
      expect(tomatoesMatch, isNotNull);
      expect(tomatoesMatch!.name, equals('Tomato'));
    });
  });

  group('Base Nutrition and Addon Rules Coverage', () {
    test('baseNutritionMap contains comprehensive fruit & veggie records', () {
      expect(baseNutritionMap.containsKey('apple'), isTrue);
      expect(baseNutritionMap.containsKey('apple_slices'), isTrue);
      expect(baseNutritionMap.containsKey('banana'), isTrue);
      expect(baseNutritionMap.containsKey('banana_slices'), isTrue);
      expect(baseNutritionMap.containsKey('watermelon'), isTrue);
      expect(baseNutritionMap.containsKey('watermelon_slices'), isTrue);
      expect(baseNutritionMap.containsKey('cucumber'), isTrue);
      expect(baseNutritionMap.containsKey('cucumber_slices'), isTrue);
      expect(baseNutritionMap.containsKey('carrot'), isTrue);
      expect(baseNutritionMap.containsKey('carrot_slices'), isTrue);
      expect(baseNutritionMap.containsKey('spinach'), isTrue);
      expect(baseNutritionMap.containsKey('broccoli'), isTrue);
      expect(baseNutritionMap.containsKey('green_salad'), isTrue);
      expect(baseNutritionMap.containsKey('mixed_fruit_salad'), isTrue);

      // Curries & Dals
      expect(baseNutritionMap.containsKey('dal_fry'), isTrue);
      expect(baseNutritionMap.containsKey('andhra_pappu'), isTrue);
      expect(baseNutritionMap.containsKey('tomato_rasam'), isTrue);
      expect(baseNutritionMap.containsKey('chicken_curry'), isTrue);
      expect(baseNutritionMap.containsKey('fish_curry'), isTrue);

      // Leafy Greens
      expect(baseNutritionMap.containsKey('thotakura'), isTrue);
      expect(baseNutritionMap.containsKey('moringa_leaves'), isTrue);
      expect(baseNutritionMap.containsKey('gongura_leaves'), isTrue);
      expect(baseNutritionMap.containsKey('curry_leaves'), isTrue);
      expect(baseNutritionMap.containsKey('kale'), isTrue);

      final apple = baseNutritionMap['apple']!;
      expect(apple.calories, greaterThan(0));
      expect(apple.isHealthy, isTrue);

      final cucumber = baseNutritionMap['cucumber_slices']!;
      expect(cucumber.calories, equals(15));
      expect(cucumber.isHealthy, isTrue);
    });

    test('addonNutritionRules contains fruit & vegetable seasonings and dips', () {
      expect(addonNutritionRules.containsKey('chaat_masala'), isTrue);
      expect(addonNutritionRules.containsKey('black_salt_lemon'), isTrue);
      expect(addonNutritionRules.containsKey('honey_drizzle'), isTrue);
      expect(addonNutritionRules.containsKey('peanut_butter_dip'), isTrue);
      expect(addonNutritionRules.containsKey('yogurt_honey_dip'), isTrue);
      expect(addonNutritionRules.containsKey('chia_pumpkin_seeds'), isTrue);
      expect(addonNutritionRules.containsKey('hummus_dip'), isTrue);
      expect(addonNutritionRules.containsKey('tzatziki_dip'), isTrue);
      expect(addonNutritionRules.containsKey('ranch_dip'), isTrue);
      expect(addonNutritionRules.containsKey('feta_cheese_crumbles'), isTrue);

      final honey = addonNutritionRules['honey_drizzle']!;
      expect(honey.calories, equals(32));
      expect(honey.carbs, greaterThan(8.0));

      final pb = addonNutritionRules['peanut_butter_dip']!;
      expect(pb.calories, equals(95));
      expect(pb.protein, equals(4.0));
    });
  });

  group('Sweets, Hots/Namkeen, Street Snacks & Fruit Salads Tests', () {
    test('Hots & Namkeen yield authentic handful/bowl portions and savory add-ons', () {
      final mixtureSpec = ServingCatalog.getSpec('Madras Mixture (Spicy Mixture)');
      expect(mixtureSpec.foodType, equals('hots_namkeen'));
      expect(mixtureSpec.unitName, contains('bowl'));
      expect(mixtureSpec.countOptions, equals([1, 2, 3, 4, 5]));
      expect(mixtureSpec.sizeOptions.any((s) => s.label.contains('Small Handful')), isTrue);
      expect(mixtureSpec.sizeOptions.any((s) => s.label.contains('Standard Bowl')), isTrue);
      expect(mixtureSpec.sizeOptions.any((s) => s.label.contains('Family / Sharing')), isTrue);
      expect(mixtureSpec.contextualAddons.any((a) => a.id == 'chaat_masala'), isTrue);
      expect(mixtureSpec.contextualAddons.any((a) => a.id == 'fried_chillies'), isTrue);
      expect(mixtureSpec.contextualAddons.any((a) => a.id == 'sweet_imli_chutney'), isTrue);

      final ribbonPakodaSpec = ServingCatalog.getSpec('Ribbon Pakoda (Ribbon Murukku)');
      expect(ribbonPakodaSpec.foodType, equals('hots_namkeen'));

      final chekkaluSpec = ServingCatalog.getSpec('Chekkalu (Thattai / Rice Crackers)');
      expect(chekkaluSpec.foodType, equals('hots_namkeen'));

      final boondiSpec = ServingCatalog.getSpec('Kara Boondi (Spicy Boondi)');
      expect(boondiSpec.foodType, equals('hots_namkeen'));

      final chipsSpec = ServingCatalog.getSpec('Potato Chips (Salted / Masala)');
      expect(chipsSpec.foodType, equals('hots_namkeen'));

      final bananaChipsSpec = ServingCatalog.getSpec('Banana Chips');
      expect(bananaChipsSpec.foodType, equals('hots_namkeen'));

      final peanutsSpec = ServingCatalog.getSpec('Masala Peanuts (Spicy Fried Peanuts)');
      expect(peanutsSpec.foodType, equals('hots_namkeen'));

      final chivdaSpec = ServingCatalog.getSpec('Poha Chivda (Roasted Beaten Rice Mixture)');
      expect(chivdaSpec.foodType, equals('hots_namkeen'));

      final bhakarwadiSpec = ServingCatalog.getSpec('Bhakarwadi');
      expect(bhakarwadiSpec.foodType, equals('hots_namkeen'));

      final namakParaSpec = ServingCatalog.getSpec('Namak Para (Crispy Salted Diamonds)');
      expect(namakParaSpec.foodType, equals('hots_namkeen'));
    });

    test('Sweets & Mithai yield piece/bowl serving specs, rich rabdi, and desi ghee toppings', () {
      final rasmalaiSpec = ServingCatalog.getSpec('Rasmalai');
      expect(rasmalaiSpec.foodType, equals('sweet'));
      expect(rasmalaiSpec.unitName, contains('piece / bowl'));
      expect(rasmalaiSpec.contextualAddons.any((a) => a.id == 'rabdi'), isTrue);
      expect(rasmalaiSpec.contextualAddons.any((a) => a.id == 'nuts'), isTrue);

      final halwaSpec = ServingCatalog.getSpec('Gajar Ka Halwa (Carrot Halwa)');
      expect(halwaSpec.foodType, equals('sweet'));
      expect(halwaSpec.contextualAddons.any((a) => a.id == 'desi_ghee'), isTrue);

      final ladooSpec = ServingCatalog.getSpec('Motichoor Ladoo');
      expect(ladooSpec.foodType, equals('sweet'));

      final soanPapdiSpec = ServingCatalog.getSpec('Soan Papdi');
      expect(soanPapdiSpec.foodType, equals('sweet'));

      final kheerSpec = ServingCatalog.getSpec('Rice Kheer (Chawal Ki Kheer)');
      expect(kheerSpec.foodType, equals('sweet'));

      final payasamSpec = ServingCatalog.getSpec('Semiya Payasam (Vermicelli Kheer)');
      expect(payasamSpec.foodType, equals('sweet'));

      final kulfiSpec = ServingCatalog.getSpec('Malai Kulfi');
      expect(kulfiSpec.foodType, equals('sweet'));

      final rabdiSpec = ServingCatalog.getSpec('Rabdi (Rich Condensed Milk)');
      expect(rabdiSpec.foodType, equals('sweet'));

      final modakSpec = ServingCatalog.getSpec('Modak (Ukadiche Modak)');
      expect(modakSpec.foodType, equals('sweet'));

      final brownieSpec = ServingCatalog.getSpec('Chocolate Brownie');
      expect(brownieSpec.foodType, equals('sweet'));
      expect(brownieSpec.contextualAddons.any((a) => a.id == 'vanilla_scoop'), isTrue);
    });

    test('Street Snacks & Chaats yield plates/pieces and street-style chutneys & sev', () {
      final sevPuriSpec = ServingCatalog.getSpec('Sev Puri');
      expect(sevPuriSpec.foodType, equals('snack'));
      expect(sevPuriSpec.unitName, equals('plate'));
      expect(sevPuriSpec.contextualAddons.any((a) => a.id == 'crispy_sev'), isTrue);
      expect(sevPuriSpec.contextualAddons.any((a) => a.id == 'sweet_imli_chutney'), isTrue);
      expect(sevPuriSpec.contextualAddons.any((a) => a.id == 'pudina_chutney'), isTrue);

      final tikkiChaatSpec = ServingCatalog.getSpec('Aloo Tikki Chaat');
      expect(tikkiChaatSpec.foodType, equals('snack'));
      expect(tikkiChaatSpec.unitName, equals('plate'));
      expect(tikkiChaatSpec.contextualAddons.any((a) => a.id == 'curd'), isTrue);

      final dahiVadaSpec = ServingCatalog.getSpec('Dahi Vada / Dahi Bhalla');
      expect(dahiVadaSpec.foodType, equals('snack'));
      expect(dahiVadaSpec.unitName, equals('plate'));

      final bondaSpec = ServingCatalog.getSpec('Mysore Bonda');
      expect(bondaSpec.foodType, equals('snack'));

      final punuguluSpec = ServingCatalog.getSpec('Punugulu (Crispy Andhra Street Snack)');
      expect(punuguluSpec.foodType, equals('snack'));
      expect(punuguluSpec.unitName, equals('plate'));

      final vegPuffSpec = ServingCatalog.getSpec('Veg Puff (Curry Puff)');
      expect(vegPuffSpec.foodType, equals('snack'));
      expect(vegPuffSpec.unitName, equals('piece'));

      final eggPuffSpec = ServingCatalog.getSpec('Egg Puff');
      expect(eggPuffSpec.foodType, equals('snack'));

      final momosSpec = ServingCatalog.getSpec('Veg Momos (Steamed Dumplings)');
      expect(momosSpec.foodType, equals('snack'));
      expect(momosSpec.unitName, equals('plate'));
    });

    test('Fruit salads, custards & creams yield bowl serving units and superfood toppings', () {
      final custardSpec = ServingCatalog.getSpec('Fruit Custard');
      expect(custardSpec.foodType, equals('fruit_salad'));
      expect(custardSpec.unitName, equals('bowl'));
      expect(custardSpec.countLabel, contains('Bowls'));
      expect(custardSpec.sizeOptions.any((s) => s.label.contains('Standard Medium Bowl')), isTrue);
      expect(custardSpec.contextualAddons.any((a) => a.id == 'chia_pumpkin_seeds'), isTrue);
      expect(custardSpec.contextualAddons.any((a) => a.id == 'nuts'), isTrue);
      expect(custardSpec.contextualAddons.any((a) => a.id == 'honey_drizzle'), isTrue);
      expect(custardSpec.contextualAddons.any((a) => a.id == 'vanilla_scoop'), isTrue);

      final creamSpec = ServingCatalog.getSpec('Fruit Cream (Cream Fruit Salad)');
      expect(creamSpec.foodType, equals('fruit_salad'));
      expect(creamSpec.unitName, equals('bowl'));

      final sproutsFruitSpec = ServingCatalog.getSpec('Sprouts Fruit Salad');
      expect(sproutsFruitSpec.foodType, equals('fruit_salad'));

      final mixedFruitSpec = ServingCatalog.getSpec('Mixed Fruit Salad');
      expect(mixedFruitSpec.foodType, equals('fruit_salad'));
      expect(mixedFruitSpec.unitName, equals('bowl'));
    });

    test('baseNutritionMap and kFoodAliases have complete sweets, hots, and snacks entries', () {
      // Sweets
      expect(baseNutritionMap.containsKey('rasmalai'), isTrue);
      expect(baseNutritionMap.containsKey('gajar_ka_halwa'), isTrue);
      expect(baseNutritionMap.containsKey('motichoor_ladoo'), isTrue);
      expect(baseNutritionMap.containsKey('soan_papdi'), isTrue);
      expect(baseNutritionMap.containsKey('rice_kheer'), isTrue);
      expect(baseNutritionMap.containsKey('semiya_payasam'), isTrue);
      expect(baseNutritionMap.containsKey('malai_kulfi'), isTrue);
      expect(baseNutritionMap.containsKey('rabdi'), isTrue);
      expect(baseNutritionMap.containsKey('modak'), isTrue);
      expect(baseNutritionMap.containsKey('kaju_katli'), isTrue);
      expect(baseNutritionMap.containsKey('chocolate_brownie'), isTrue);

      // Hots & Namkeen
      expect(baseNutritionMap.containsKey('madras_mixture'), isTrue);
      expect(baseNutritionMap.containsKey('ribbon_pakoda'), isTrue);
      expect(baseNutritionMap.containsKey('chekkalu'), isTrue);
      expect(baseNutritionMap.containsKey('kara_boondi'), isTrue);
      expect(baseNutritionMap.containsKey('potato_chips'), isTrue);
      expect(baseNutritionMap.containsKey('masala_peanuts'), isTrue);
      expect(baseNutritionMap.containsKey('poha_chivda'), isTrue);
      expect(baseNutritionMap.containsKey('bhakarwadi'), isTrue);
      expect(baseNutritionMap.containsKey('namak_para'), isTrue);

      // Street Snacks & Chaat
      expect(baseNutritionMap.containsKey('sev_puri'), isTrue);
      expect(baseNutritionMap.containsKey('aloo_tikki_chaat'), isTrue);
      expect(baseNutritionMap.containsKey('dahi_vada'), isTrue);
      expect(baseNutritionMap.containsKey('mysore_bonda'), isTrue);
      expect(baseNutritionMap.containsKey('punugulu'), isTrue);
      expect(baseNutritionMap.containsKey('veg_puff'), isTrue);
      expect(baseNutritionMap.containsKey('egg_puff'), isTrue);
      expect(baseNutritionMap.containsKey('veg_momos'), isTrue);

      // Fruit Salads & Custards
      expect(baseNutritionMap.containsKey('fruit_custard'), isTrue);
      expect(baseNutritionMap.containsKey('fruit_cream'), isTrue);
      expect(baseNutritionMap.containsKey('sprouts_fruit_salad'), isTrue);

      // Food Aliases
      expect(kFoodAliases.containsKey('rasmalai'), isTrue);
      expect(kFoodAliases.containsKey('madras mixture'), isTrue);
      expect(kFoodAliases.containsKey('sev puri'), isTrue);
      expect(kFoodAliases.containsKey('fruit custard'), isTrue);
    });
  });

  group('Dry Fruits & Nuts Comprehensive Serving Specs & Portions Tests', () {
    test('Almonds yield authentic piece counts (2..30), soaked morning doses, and preparation add-ons', () {
      final almondSpec = ServingCatalog.getSpec('Almonds (Badam)');
      expect(almondSpec.foodType, equals('dry_fruits'));
      expect(almondSpec.unitName, equals('almond'));
      expect(almondSpec.countLabel, contains('Almonds'));
      expect(almondSpec.countOptions, containsAll([2, 5, 8, 10, 15, 20, 25, 30]));
      expect(almondSpec.sizeOptions.any((s) => s.label.contains('Morning Soaked Dose')), isTrue);
      expect(almondSpec.sizeOptions.any((s) => s.label.contains('Single Almond')), isTrue);
      expect(almondSpec.sizeOptions.any((s) => s.label.contains('Standard Handful')), isTrue);
      expect(almondSpec.contextualAddons.any((a) => a.id == 'soaked_overnight'), isTrue);
      expect(almondSpec.contextualAddons.any((a) => a.id == 'ghee_roast'), isTrue);
      expect(almondSpec.contextualAddons.any((a) => a.id == 'honey_drizzle'), isTrue);
      expect(almondSpec.contextualAddons.any((a) => a.id == 'warm_turmeric_milk'), isTrue);
      expect(almondSpec.contextualAddons.any((a) => a.id == 'superfood_seeds'), isTrue);
    });

    test('Walnuts yield walnut halves (1..12), daily brain doses, and soaking options', () {
      final walnutSpec = ServingCatalog.getSpec('Walnuts (Akhrot)');
      expect(walnutSpec.foodType, equals('dry_fruits'));
      expect(walnutSpec.unitName, equals('walnut half'));
      expect(walnutSpec.countLabel, contains('Walnut Halves'));
      expect(walnutSpec.countOptions, equals([1, 2, 3, 4, 5, 6, 8, 10, 12]));
      expect(walnutSpec.sizeOptions.any((s) => s.label.contains('Daily Brain Dose')), isTrue);
      expect(walnutSpec.sizeOptions.any((s) => s.label.contains('Generous Handful')), isTrue);
      expect(walnutSpec.contextualAddons.any((a) => a.id == 'soaked_overnight'), isTrue);
    });

    test('Cashews and Pistachios yield authentic kernel counts, ghee roast, and pepper seasonings', () {
      final cashewSpec = ServingCatalog.getSpec('Cashews (Kaju)');
      expect(cashewSpec.foodType, equals('dry_fruits'));
      expect(cashewSpec.unitName, equals('cashew'));
      expect(cashewSpec.countOptions, containsAll([5, 10, 15, 20, 25]));
      expect(cashewSpec.contextualAddons.any((a) => a.id == 'ghee_roast'), isTrue);
      expect(cashewSpec.contextualAddons.any((a) => a.id == 'black_pepper_salt'), isTrue);

      final pistaSpec = ServingCatalog.getSpec('Pistachios (Pista)');
      expect(pistaSpec.foodType, equals('dry_fruits'));
      expect(pistaSpec.unitName, equals('pistachio'));
      expect(pistaSpec.countOptions, containsAll([10, 20, 30, 40, 50]));
      expect(pistaSpec.sizeOptions.any((s) => s.label.contains('Standard Handful')), isTrue);
    });

    test('Dates and Dried Figs yield piece counts, soaking, and warm milk accompaniments', () {
      final dateSpec = ServingCatalog.getSpec('Dates (Khajoor)');
      expect(dateSpec.foodType, equals('dry_fruits'));
      expect(dateSpec.unitName, equals('date'));
      expect(dateSpec.countLabel, contains('Dates Eaten'));
      expect(dateSpec.countOptions, equals([1, 2, 3, 4, 5, 6, 8]));
      expect(dateSpec.sizeOptions.any((s) => s.label.contains('1 Single Date')), isTrue);
      expect(dateSpec.sizeOptions.any((s) => s.label.contains('Medjool')), isTrue);
      expect(dateSpec.contextualAddons.any((a) => a.id == 'warm_turmeric_milk'), isTrue);
      expect(dateSpec.contextualAddons.any((a) => a.id == 'peanut_butter_dip'), isTrue);

      final figSpec = ServingCatalog.getSpec('Dried Figs (Sukha Anjeer)');
      expect(figSpec.foodType, equals('dry_fruits'));
      expect(figSpec.unitName, contains('fig'));
      expect(figSpec.countOptions, equals([1, 2, 3, 4, 5, 6]));
      expect(figSpec.sizeOptions.any((s) => s.label.contains('Daily Soaked Dose')), isTrue);
      expect(figSpec.contextualAddons.any((a) => a.id == 'soaked_overnight'), isTrue);
    });

    test('Raisins, Munakka, Cranberries, Apricots & Prunes yield piece/tbsp options and doses', () {
      final raisinSpec = ServingCatalog.getSpec('Raisins (Kishmish)');
      expect(raisinSpec.foodType, equals('dry_fruits'));
      expect(raisinSpec.countOptions, containsAll([5, 10, 15, 20, 25, 30]));
      expect(raisinSpec.sizeOptions.any((s) => s.label.contains('1 Tbsp')), isTrue);
      expect(raisinSpec.sizeOptions.any((s) => s.label.contains('Standard Daily Handful')), isTrue);

      final munakkaSpec = ServingCatalog.getSpec('Black Raisins (Munakka / Kali Kishmish)');
      expect(munakkaSpec.foodType, equals('dry_fruits'));

      final apricotSpec = ServingCatalog.getSpec('Dried Apricots (Khubani / Jardalu)');
      expect(apricotSpec.foodType, equals('dry_fruits'));
      expect(apricotSpec.unitName, equals('apricot'));

      final pruneSpec = ServingCatalog.getSpec('Prunes (Dried Plums)');
      expect(pruneSpec.foodType, equals('dry_fruits'));
      expect(pruneSpec.unitName, equals('prune'));
    });

    test('Roasted Makhana yields cups, ghee roast drizzle, and rock salt seasoning', () {
      final makhanaSpec = ServingCatalog.getSpec('Roasted Makhana (Foxnuts / Phool Makhana)');
      expect(makhanaSpec.foodType, equals('dry_fruits'));
      expect(makhanaSpec.unitName, equals('cup'));
      expect(makhanaSpec.countLabel, contains('Cups'));
      expect(makhanaSpec.countOptions, equals([1, 2, 3, 4, 5]));
      expect(makhanaSpec.sizeOptions.any((s) => s.label.contains('1 Cup')), isTrue);
      expect(makhanaSpec.sizeOptions.any((s) => s.label.contains('Standard Bowl')), isTrue);
      expect(makhanaSpec.contextualAddons.any((a) => a.id == 'desi_ghee'), isTrue);
      expect(makhanaSpec.contextualAddons.any((a) => a.id == 'chaat_masala'), isTrue);
      expect(makhanaSpec.contextualAddons.any((a) => a.id == 'black_pepper_salt'), isTrue);
    });

    test('Mixed Dry Fruits / Trail Mix yields handfuls and sharing portions', () {
      final trailMixSpec = ServingCatalog.getSpec('Mixed Dry Fruits (Trail Mix / Panch Meva)');
      expect(trailMixSpec.foodType, equals('dry_fruits'));
      expect(trailMixSpec.countOptions, containsAll([5, 10, 15, 20, 25]));
      expect(trailMixSpec.sizeOptions.any((s) => s.label.contains('Standard Daily Handful')), isTrue);
      expect(trailMixSpec.contextualAddons.any((a) => a.id == 'ghee_roast'), isTrue);
      expect(trailMixSpec.contextualAddons.any((a) => a.id == 'honey_drizzle'), isTrue);
    });

    test('baseNutritionMap and kFoodAliases have complete dry fruits and nuts entries', () {
      expect(baseNutritionMap.containsKey('almonds'), isTrue);
      expect(baseNutritionMap.containsKey('walnuts'), isTrue);
      expect(baseNutritionMap.containsKey('cashews'), isTrue);
      expect(baseNutritionMap.containsKey('pistachios'), isTrue);
      expect(baseNutritionMap.containsKey('raisins'), isTrue);
      expect(baseNutritionMap.containsKey('black_raisins'), isTrue);
      expect(baseNutritionMap.containsKey('dried_figs'), isTrue);
      expect(baseNutritionMap.containsKey('dates'), isTrue);
      expect(baseNutritionMap.containsKey('dry_dates'), isTrue);
      expect(baseNutritionMap.containsKey('dried_apricots'), isTrue);
      expect(baseNutritionMap.containsKey('prunes'), isTrue);
      expect(baseNutritionMap.containsKey('dried_cranberries'), isTrue);
      expect(baseNutritionMap.containsKey('pine_nuts'), isTrue);
      expect(baseNutritionMap.containsKey('hazelnuts'), isTrue);
      expect(baseNutritionMap.containsKey('brazil_nuts'), isTrue);
      expect(baseNutritionMap.containsKey('pecan_nuts'), isTrue);
      expect(baseNutritionMap.containsKey('roasted_makhana'), isTrue);
      expect(baseNutritionMap.containsKey('mixed_dry_fruits'), isTrue);

      final almondNutrition = baseNutritionMap['almonds']!;
      expect(almondNutrition.calories, equals(579));
      expect(almondNutrition.protein, greaterThan(20.0));
      expect(almondNutrition.isHealthy, isTrue);

      final walnutNutrition = baseNutritionMap['walnuts']!;
      expect(walnutNutrition.calories, equals(654));
      expect(walnutNutrition.isHealthy, isTrue);

      expect(kFoodAliases.containsKey('almonds'), isTrue);
      expect(kFoodAliases.containsKey('walnuts'), isTrue);
      expect(kFoodAliases.containsKey('cashews'), isTrue);
      expect(kFoodAliases.containsKey('pistachios'), isTrue);
      expect(kFoodAliases.containsKey('dates'), isTrue);
      expect(kFoodAliases.containsKey('dried figs'), isTrue);
      expect(kFoodAliases.containsKey('roasted makhana'), isTrue);
      expect(kFoodAliases.containsKey('mixed dry fruits'), isTrue);

      expect(addonNutritionRules.containsKey('soaked_overnight'), isTrue);
      expect(addonNutritionRules.containsKey('ghee_roast'), isTrue);
      expect(addonNutritionRules.containsKey('warm_turmeric_milk'), isTrue);
      expect(addonNutritionRules.containsKey('superfood_seeds'), isTrue);
    });
  });
}
