import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hiw/core/food_item.dart';
import 'package:hiw/core/generic_nutrition_engine.dart';
import 'package:hiw/core/serving_catalog.dart';
import 'package:hiw/widgets/rainbow_scan_overlay.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Smart Real-World Food Add-ons Tests', () {
    test('Dosa yields authentic real-world chutneys, pickles, and ghee options', () {
      final spec = ServingCatalog.getSpec('Masala Dosa');
      expect(spec.foodType, 'dosa');

      final ids = spec.contextualAddons.map((a) => a.id).toSet();
      // Chutneys
      expect(ids.contains('coconut_chutney'), isTrue);
      expect(ids.contains('peanut_chutney'), isTrue);
      expect(ids.contains('tomato_chutney'), isTrue);
      expect(ids.contains('allam_chutney'), isTrue);

      // Ghee & Oils
      expect(ids.contains('desi_ghee'), isTrue);
      expect(ids.contains('extra_oil'), isTrue);
      expect(ids.contains('ghee_karam_podi'), isTrue);

      // Pickles
      expect(ids.contains('mango_pickle'), isTrue);
      expect(ids.contains('lemon_pickle'), isTrue);

      // Sambar
      expect(ids.contains('sambar'), isTrue);
    });

    test('Biryani yields contextual raitas, salan, boiled egg, and ghee', () {
      final spec = ServingCatalog.getSpec('Chicken Dum Biryani');
      expect(spec.foodType, 'biryani');

      final ids = spec.contextualAddons.map((a) => a.id).toSet();
      expect(ids.contains('raita'), isTrue);
      expect(ids.contains('salan'), isTrue);
      expect(ids.contains('boiled_egg'), isTrue);
      expect(ids.contains('desi_ghee'), isTrue);
      expect(ids.contains('papad'), isTrue);
    });

    test('Roti/Chapati yields ghee, white butter, achaar, and dahi', () {
      final spec = ServingCatalog.getSpec('Butter Roti');
      expect(spec.foodType, 'bread');

      final ids = spec.contextualAddons.map((a) => a.id).toSet();
      expect(ids.contains('desi_ghee'), isTrue);
      expect(ids.contains('white_butter'), isTrue);
      expect(ids.contains('mango_pickle'), isTrue);
      expect(ids.contains('mixed_pickle'), isTrue);
      expect(ids.contains('curd'), isTrue);
    });

    test('Addon nutrition engine accurately computes macro deltas', () {
      final base = FoodItem(
        name: 'Plain Dosa',
        mealType: MealType.breakfast,
        calories: 160,
        protein: 3.5,
        carbs: 28.0,
        fats: 3.8,
        fiber: 1.5,
      );

      // Add Desi Ghee (45 kcal, 5g fat) + Coconut Chutney (45 kcal, 0.8g protein, 4g fat)
      final withAddons = applyAddonExtras(
        base: base,
        addons: {
          'sides': {'desi_ghee', 'coconut_chutney'},
        },
      );

      expect(withAddons.calories, 160 + 45 + 45); // 250 kcal
      expect(withAddons.fats, closeTo(3.8 + 5.0 + 4.0, 0.1));
      expect(withAddons.protein, closeTo(3.5 + 0.0 + 0.8, 0.1));
    });
  });

  group('DayTrace Rainbow Scan Overlay Widget Tests', () {
    testWidgets('RainbowScanOverlay renders smoothly without throwing exceptions', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: ScreenUtilInit(
              designSize: Size(393, 851),
              child: RainbowScanOverlay(
                statusText: 'Analyzing Food Nutrition...',
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      // Verify overlay renders cleanly
      expect(find.byType(RainbowScanOverlay), findsOneWidget);
      expect(find.text('AI NUTRITION SCANNER'), findsOneWidget);
      expect(find.text('Analyzing Food Nutrition...'), findsOneWidget);

      // Advance animation frame
      await tester.pump(const Duration(milliseconds: 200));
    });
  });
}
