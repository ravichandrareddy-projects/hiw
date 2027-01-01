// lib/screens/food_text_search_screen.dart
// TEXT MODE: DB-first search -> candidates -> shared FoodResultScreen.
// Glassmorphism with HiwTheme tokens only.
import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../core/food_item.dart';
import '../core/food_nutrition_database.dart';
import '../core/food_result.dart';
import '../core/food_search_service.dart';
import '../themes/hiw_theme.dart';
import '../widgets/hiw_card.dart';
import '../widgets/voice_draft_sheet.dart';
import 'food_result_screen.dart';

class FoodTextSearchScreen extends StatefulWidget {
  final MealType initialMeal;
  final String? initialQuery; // 🆕 barcode flow pre-fills the OFF name
  final VoidCallback? onScanTap;
  const FoodTextSearchScreen({
    super.key,
    this.initialMeal = MealType.lunch,
    this.initialQuery,
    this.onScanTap,
  });

  @override
  State<FoodTextSearchScreen> createState() => _FoodTextSearchScreenState();
}

class _FoodTextSearchScreenState extends State<FoodTextSearchScreen> {
  final _ctrl = TextEditingController();
  final _svc = FoodSearchService();
  List<FoodSearchHit> _hits = [];
  Timer? _deb;
  bool _searched = false;
  String _filter = 'All';

  static const _filters = [
    'All',
    'Indian',
    'USA',
    'UK',
    'Rice Dishes',
    'Non-Veg',
    'Veg',
  ];
  static const _quick = [
    'Biryani',
    'Chicken Biryani',
    'Veg Biryani',
    'Hyderabadi Biryani',
    'Mutton Biryani'
  ];

  @override
  void dispose() {
    FoodNutritionDatabase().indexedCountNotifier.removeListener(_onDbUpdated);
    _ctrl.dispose();
    _deb?.cancel();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    FoodNutritionDatabase().indexedCountNotifier.addListener(_onDbUpdated);
    FoodNutritionDatabase().loadAllCategories();
    final q = widget.initialQuery?.trim() ?? '';
    if (q.isNotEmpty) {
      _ctrl.text = q;
      _searched = true;
      _hits = _svc.search(q, limit: 25, category: _filter);
    }
  }

  void _onDbUpdated() {
    if (!mounted) return;
    setState(() {
      if (_searched && _ctrl.text.trim().isNotEmpty) {
        _hits = _svc.search(_ctrl.text, limit: 25, category: _filter);
      }
    });
  }

  void _onChanged(String v) {
    _deb?.cancel();
    _deb = Timer(const Duration(milliseconds: 200), () {
      if (!mounted) return;
      setState(() {
        _searched = v.trim().isNotEmpty;
        _hits = _svc.search(v, limit: 25, category: _filter);
      });
    });
  }

  List<FoodSearchHit> get _filtered => _hits;

  void _openResult(FoodSearchHit hit) {
    final res = FoodRecognitionResult.fromRecord(
      hit.record,
      mealType: widget.initialMeal,
      source: FoodSource.db,
      confidence: (hit.score / 100).clamp(0.6, 0.98),
    );
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => FoodResultScreen(initial: res),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = HiwTheme.of(context);
    final list = _filtered;
    // Reflects the bundled 3.5M Global Food Nutrition index (3,499,998 rows / 242 countries).
    const formattedTotal = '3.5M';

    const cream = Color(0xFFF5EDE0);
    const creamInk = Color(0xFF2A211A);
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(18.w, 8.h, 18.w, 16.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Reference top row: back + Scan/Text toggle (Text active).
              Row(
                children: [
                  GestureDetector(
                    onTap: () {
                      if (widget.onScanTap != null) {
                        widget.onScanTap!();
                      } else {
                        Navigator.of(context).pop();
                      }
                    },
                    child: Container(
                      padding: EdgeInsets.all(10.r),
                      decoration: BoxDecoration(
                        color: t.cardBackground,
                        shape: BoxShape.circle,
                        border:
                            Border.all(color: t.cardStroke),
                      ),
                      child: Icon(
                          Icons.arrow_back_rounded,
                          color: t.inkColor,
                          size: 20.sp),
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: EdgeInsets.all(4.r),
                    decoration: BoxDecoration(
                      color: t.cardBackground,
                      borderRadius:
                          BorderRadius.circular(24.r),
                      border:
                          Border.all(color: t.cardStroke),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        GestureDetector(
                          onTap: () {
                            if (widget.onScanTap != null) {
                              widget.onScanTap!();
                            } else {
                              Navigator.of(context).pop();
                            }
                          },
                          child: Container(
                            padding: EdgeInsets.symmetric(
                                horizontal: 18.w,
                                vertical: 8.h),
                            decoration: BoxDecoration(
                              color: Colors.transparent,
                              borderRadius:
                                  BorderRadius.circular(
                                      18.r),
                            ),
                            child: Text('Scan',
                                style: TextStyle(
                                    color: t.mutedColor,
                                    fontWeight:
                                        FontWeight.w500,
                                    fontSize: 13.sp)),
                          ),
                        ),
                        Container(
                          padding: EdgeInsets.symmetric(
                              horizontal: 18.w,
                              vertical: 8.h),
                          decoration: BoxDecoration(
                            color: cream,
                            borderRadius:
                                BorderRadius.circular(
                                    18.r),
                          ),
                          child: const Text('Text',
                              style: TextStyle(
                                  color: creamInk,
                                  fontWeight:
                                      FontWeight.bold,
                                  fontSize: 13)),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: EdgeInsets.all(10.r),
                    decoration: BoxDecoration(
                      color: t.cardBackground,
                      shape: BoxShape.circle,
                      border:
                          Border.all(color: t.cardStroke),
                    ),
                    child: Icon(Icons.flash_auto_rounded,
                        color: t.inkColor, size: 20.sp),
                  ),
                ],
              ),
              SizedBox(height: 18.h),
              Text(
                'What did you eat?',
                style: TextStyle(
                  color: t.inkColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 24.sp,
                ),
              ),
              SizedBox(height: 6.h),
              Row(
                children: [
                  Container(
                    padding: EdgeInsets.symmetric(
                        horizontal: 10.w, vertical: 4.h),
                    decoration: BoxDecoration(
                      color: t.accentColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12.r),
                      border: Border.all(
                          color: t.accentColor.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.arrow_upward_rounded,
                            size: 13.sp, color: t.accentColor),
                        SizedBox(width: 4.w),
                        Text(
                          '$formattedTotal Verified Food Index ↑',
                          style: TextStyle(
                            color: t.accentColor,
                            fontWeight: FontWeight.w700,
                            fontSize: 12.sp,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: 14.h),
              // Glass search bar
              ClipRRect(
                borderRadius: BorderRadius.circular(18.r),
                child: BackdropFilter(
                  filter: ImageFilter.blur(
                      sigmaX: t.blurSigma, sigmaY: t.blurSigma),
                  child: Container(
                    decoration: BoxDecoration(
                      color: t.cardBackground,
                      borderRadius: BorderRadius.circular(18.r),
                      border: Border.all(color: t.cardStroke),
                    ),
                    child: TextField(
                      controller: _ctrl,
                      onChanged: _onChanged,
                      style: TextStyle(
                          color: t.inkColor, fontSize: 15.sp),
                      decoration: InputDecoration(
                        hintText: 'Search $formattedTotal verified foods or tap mic...',
                        hintStyle: TextStyle(
                            color: t.mutedColor, fontSize: 14.sp),
                        prefixIcon: Icon(Icons.search_rounded,
                            color: t.mutedColor),
                        suffixIcon: Row(mainAxisSize: MainAxisSize.min, children: [
                              Padding(
                                padding: EdgeInsets.only(right: 4.w),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(20.r),
                                  onTap: () => showVoiceDraftSheet(
                                    context,
                                    source: 'search_voice',
                                  ),
                                  child: Tooltip(
                                    message: 'Record meal by voice (English offline)',
                                    child: Container(
                                      padding: EdgeInsets.all(7.r),
                                      decoration: BoxDecoration(
                                        color: t.accentColor.withValues(alpha: 0.16),
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: t.accentColor.withValues(alpha: 0.45),
                                        ),
                                      ),
                                      child: Icon(
                                        Icons.mic_rounded,
                                        color: t.accentColor,
                                        size: 20.sp,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              if (_ctrl.text.isNotEmpty) IconButton(
                                icon: Icon(Icons.close_rounded,
                                    color: t.mutedColor),
                                onPressed: () {
                                  _ctrl.clear();
                                  setState(() {
                                    _hits = [];
                                    _searched = false;
                                  });
                                },
                              ),
                        ]),
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(
                            horizontal: 8.w, vertical: 14.h),
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(height: 12.h),
              // Quick chips
              Wrap(
                spacing: 8.w,
                runSpacing: 8.h,
                children: _quick
                    .map((q) => GestureDetector(
                          onTap: () {
                            _ctrl.text = q;
                            _onChanged(q);
                          },
                          child: Container(
                            padding: EdgeInsets.symmetric(
                                horizontal: 14.w, vertical: 8.h),
                            decoration: BoxDecoration(
                              color: t.cardBackground,
                              borderRadius:
                                  BorderRadius.circular(20.r),
                              border:
                                  Border.all(color: t.cardStroke),
                            ),
                            child: Text(q,
                                style: TextStyle(
                                    color: t.inkColor,
                                    fontSize: 12.sp)),
                          ),
                        ))
                    .toList(),
              ),
              SizedBox(height: 12.h),
              // Filters
              SizedBox(
                height: 36.h,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _filters.length,
                  separatorBuilder: (_, __) =>
                      SizedBox(width: 8.w),
                  itemBuilder: (ctx, i) {
                    final f = _filters[i];
                    final sel = _filter == f;
                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          _filter = f;
                          if (_searched && _ctrl.text.trim().isNotEmpty) {
                            _hits = _svc.search(
                              _ctrl.text,
                              limit: 25,
                              category: _filter,
                            );
                          }
                        });
                      },
                      child: Container(
                        padding: EdgeInsets.symmetric(
                            horizontal: 14.w, vertical: 8.h),
                        decoration: BoxDecoration(
                          color: sel
                              ? t.accentColor
                              : t.cardBackground,
                          borderRadius:
                              BorderRadius.circular(20.r),
                          border: Border.all(
                              color: sel
                                  ? t.accentColor
                                  : t.cardStroke),
                        ),
                        child: Text(f,
                            style: TextStyle(
                              color: sel
                                  ? Colors.white
                                  : t.mutedColor,
                              fontWeight: sel
                                  ? FontWeight.bold
                                  : FontWeight.w500,
                              fontSize: 12.sp,
                            )),
                      ),
                    );
                  },
                ),
              ),
              SizedBox(height: 12.h),
              Expanded(
                child: !_searched
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.manage_search_rounded,
                              size: 44.sp,
                              color: t.mutedColor.withValues(alpha: 0.5),
                            ),
                            SizedBox(height: 10.h),
                            Text(
                              'Type or tap mic to search $formattedTotal verified foods',
                              style: TextStyle(
                                  color: t.inkColor,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14.sp),
                            ),
                            SizedBox(height: 4.h),
                            Text(
                              'Global nutrition index across 242 countries & Indian regional dishes',
                              style: TextStyle(
                                  color: t.mutedColor,
                                  fontSize: 11.5.sp),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      )
                    : list.isEmpty
                        ? _emptyState(t)
                        : ListView.separated(
                            itemCount: list.length,
                            separatorBuilder: (_, __) =>
                                SizedBox(height: 10.h),
                            itemBuilder: (ctx, i) {
                              final hit = list[i];
                              final r = hit.record;
                              return HiwCard(
                                padding: EdgeInsets.symmetric(
                                    horizontal: 12.w,
                                    vertical: 10.h),
                                child: ListTile(
                                  contentPadding:
                                      EdgeInsets.zero,
                                  leading: Container(
                                    width: 52.w,
                                    height: 52.w,
                                    decoration: BoxDecoration(
                                      color: t.accentColor
                                          .withValues(alpha: 0.12),
                                      borderRadius:
                                          BorderRadius.circular(
                                              14.r),
                                      border: Border.all(
                                          color: t.cardStroke),
                                    ),
                                    child: Icon(
                                      Icons
                                          .restaurant_rounded,
                                      color: t.accentColor,
                                    ),
                                  ),
                                  title: Text(
                                    r.name,
                                    style: TextStyle(
                                      color: t.inkColor,
                                      fontWeight:
                                          FontWeight.bold,
                                      fontSize: 14.sp,
                                    ),
                                  ),
                                  subtitle: Text(
                                    '${r.region} • ${r.servingUnit}\n${r.caloriesPer100g} kcal / 100 g${hit.matchedAlias != null ? ' • ${hit.matchedAlias}' : ''}',
                                    style: TextStyle(
                                        color: t.mutedColor,
                                        fontSize: 12.sp),
                                  ),
                                  trailing: Icon(
                                      Icons
                                          .chevron_right_rounded,
                                      color: t.mutedColor),
                                  onTap: () =>
                                      _openResult(hit),
                                ),
                              );
                            },
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _emptyState(HiwTheme t) {
    return Center(
      child: HiwCard(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.search_off_rounded,
                size: 40.sp, color: t.mutedColor),
            SizedBox(height: 10.h),
            Text(
              "Couldn't find an exact match.",
              style: TextStyle(
                  color: t.inkColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 15.sp),
            ),
            SizedBox(height: 12.h),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: t.inkColor,
                    side: BorderSide(color: t.cardStroke),
                    shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(12.r)),
                  ),
                  onPressed: () {
                    setState(() {
                      _hits = [];
                      _searched = false;
                      _ctrl.clear();
                    });
                  },
                  child: const Text('Try Again'),
                ),
                SizedBox(width: 10.w),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: t.accentColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(12.r)),
                  ),
                  // AI fallback only after DB miss + needs confirmation
                  // inside FoodResultScreen (spec B.4).
                  onPressed: () {
                    ScaffoldMessenger.of(context)
                        .showSnackBar(
                      const SnackBar(
                          content: Text(
                              'Describe your food — AI fallback coming from camera scan for now.')),
                    );
                  },
                  child: const Text('Describe Food'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
