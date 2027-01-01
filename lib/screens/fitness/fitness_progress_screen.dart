// lib/screens/fitness/fitness_progress_screen.dart
// F4 · Progress — Weight chart (raw + labeled 7-day average), workout frequency,
// 7/30/90-day selector, data gaps & sample count, and drill-down tiles (PRD §2).
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../core/fitness/fitness_store.dart';
import 'fitness_sheets.dart';
import 'fitness_ui.dart';

class FitnessProgressScreen extends StatefulWidget {
  const FitnessProgressScreen({super.key});

  @override
  State<FitnessProgressScreen> createState() => _FitnessProgressScreenState();
}

class _FitnessProgressScreenState extends State<FitnessProgressScreen> {
  int _days = 30;

  @override
  Widget build(BuildContext context) {
    final store = FitnessStore();
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final weights = store.weightsInLastDays(_days);
        final avgMap = store.sevenDayAverage(weights);
        final sessions = store.sessionsInLastDays(_days);
        final sleeps = store.sleepInLastDays(_days).where((s) => !s.isNap).toList();

        final totalMins = sessions.fold<int>(0, (s, e) => s + e.durationMin);
        final totalDist =
            sessions.fold<double>(0.0, (s, e) => s + (e.distanceKm ?? 0.0));
        final totalVolume =
            sessions.fold<double>(0.0, (s, e) => s + e.totalVolumeKg);
        final avgSleepH = sleeps.isEmpty
            ? null
            : (sleeps.fold<int>(0, (s, e) => s + e.durationMinutes) /
                    sleeps.length) /
                60.0;

        // Workout frequency buckets (7 buckets across window)
        final bucketCount = _days == 7 ? 7 : 6;
        final bucketSize = _days / bucketCount;
        final now = DateTime.now();
        final freq = List<int>.filled(bucketCount, 0);
        for (final s in sessions) {
          final daysAgo = now.difference(s.startedAt).inDays;
          final idx = (bucketCount - 1 - (daysAgo / bucketSize).floor())
              .clamp(0, bucketCount - 1);
          freq[idx]++;
        }

        return ListView(
          padding: EdgeInsets.fromLTRB(14.w, 4.h, 14.w, 24.h),
          children: [
            // 7 / 30 / 90 day selector
            Row(
              children: [
                for (final d in const [7, 30, 90])
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 3.w),
                      child: GestureDetector(
                        onTap: () => setState(() => _days = d),
                        child: Container(
                          padding: EdgeInsets.symmetric(vertical: 8.h),
                          decoration: BoxDecoration(
                            color: _days == d
                                ? FitnessPalette.cyan
                                : FitnessPalette.card,
                            borderRadius: BorderRadius.circular(12.r),
                            border: Border.all(
                              color: _days == d
                                  ? FitnessPalette.cyan
                                  : FitnessPalette.border,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            '$d Days',
                            style: TextStyle(
                              color: _days == d
                                  ? const Color(0xFF041418)
                                  : FitnessPalette.text,
                              fontWeight: FontWeight.w800,
                              fontSize: 12.sp,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            SizedBox(height: 12.h),

            // Weight Chart (Raw + 7-day average)
            FitnessCard(
              borderColor: FitnessPalette.cyan.withValues(alpha: 0.35),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'WEIGHT TREND',
                            style: TextStyle(
                              color: FitnessPalette.cyan,
                              fontSize: 10.sp,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.8,
                            ),
                          ),
                          Text(
                            weights.isEmpty
                                ? 'No entry yet'
                                : '${weights.last.weightKg.toStringAsFixed(1)} kg (${weights.length} samples)',
                            style: TextStyle(
                              color: FitnessPalette.text,
                              fontSize: 15.sp,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: FitnessPalette.cyan,
                          foregroundColor: const Color(0xFF041418),
                          padding: EdgeInsets.symmetric(
                              horizontal: 10.w, vertical: 6.h),
                          minimumSize: Size.zero,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10.r),
                          ),
                        ),
                        icon: const Icon(Icons.add, size: 15),
                        label: const Text('Log',
                            style: TextStyle(
                                fontWeight: FontWeight.w800, fontSize: 12)),
                        onPressed: () => showLogWeightSheet(context),
                      ),
                    ],
                  ),
                  SizedBox(height: 8.h),
                  if (weights.length < 2)
                    Padding(
                      padding: EdgeInsets.symmetric(vertical: 20.h),
                      child: Center(
                        child: Text(
                          weights.isEmpty
                              ? 'Log at least 2 weights to plot raw points & 7-day average.'
                              : '1 entry recorded (${weights.first.weightKg} kg on ${fmtShortDate(weights.first.loggedAt)}). Log one more to view trend.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: FitnessPalette.muted,
                            fontSize: 11.5.sp,
                          ),
                        ),
                      ),
                    )
                  else ...[
                    Row(
                      children: [
                        _legendDot(FitnessPalette.cyan, 'Raw'),
                        SizedBox(width: 12.w),
                        _legendDot(FitnessPalette.lime, '7-day avg'),
                        const Spacer(),
                        Text(
                          '${(_days - weights.length).clamp(0, _days)} gap days',
                          style: TextStyle(
                              color: FitnessPalette.muted, fontSize: 9.5.sp),
                        ),
                      ],
                    ),
                    SizedBox(height: 10.h),
                    SizedBox(
                      height: 165.h,
                      child: _buildWeightChart(weights, avgMap),
                    ),
                  ],
                ],
              ),
            ),
            SizedBox(height: 12.h),

            // Workout Frequency Chart
            FitnessCard(
              borderColor: FitnessPalette.lime.withValues(alpha: 0.35),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'WORKOUT FREQUENCY',
                        style: TextStyle(
                          color: FitnessPalette.lime,
                          fontSize: 10.sp,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${sessions.length} sessions in $_days d',
                        style: TextStyle(
                          color: FitnessPalette.muted,
                          fontSize: 10.sp,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 12.h),
                  SizedBox(
                    height: 120.h,
                    child: BarChart(
                      BarChartData(
                        gridData: const FlGridData(show: false),
                        borderData: FlBorderData(show: false),
                        titlesData: FlTitlesData(
                          topTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false)),
                          rightTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false)),
                          leftTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false)),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              getTitlesWidget: (val, _) {
                                final i = val.toInt();
                                if (_days == 7) {
                                  const d = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
                                  final dt = now
                                      .subtract(Duration(days: 6 - i.clamp(0, 6)));
                                  return Text(d[dt.weekday - 1],
                                      style: TextStyle(
                                          color: FitnessPalette.muted,
                                          fontSize: 9.sp));
                                }
                                return Text('P${i + 1}',
                                    style: TextStyle(
                                        color: FitnessPalette.muted,
                                        fontSize: 9.sp));
                              },
                            ),
                          ),
                        ),
                        barGroups: List.generate(
                          bucketCount,
                          (i) => BarChartGroupData(
                            x: i,
                            barRods: [
                              BarChartRodData(
                                toY: freq[i].toDouble(),
                                width: 16.w,
                                borderRadius: BorderRadius.circular(5.r),
                                color: freq[i] > 0
                                    ? FitnessPalette.lime
                                    : Colors.white12,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 12.h),

            // Drill-down metric tiles
            Text(
              'SUMMARY ($_days DAYS)',
              style: TextStyle(
                color: FitnessPalette.muted,
                fontSize: 10.sp,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.9,
              ),
            ),
            SizedBox(height: 8.h),
            Row(
              children: [
                Expanded(
                  child: _summaryTile(
                    icon: Icons.timer_rounded,
                    color: FitnessPalette.lime,
                    label: 'Active Minutes',
                    value: sessions.isEmpty ? 'No entry' : '$totalMins min',
                  ),
                ),
                SizedBox(width: 8.w),
                Expanded(
                  child: _summaryTile(
                    icon: Icons.route_rounded,
                    color: FitnessPalette.cyan,
                    label: 'Distance',
                    value: totalDist > 0
                        ? '${totalDist.toStringAsFixed(1)} km'
                        : 'No entry',
                  ),
                ),
              ],
            ),
            SizedBox(height: 8.h),
            Row(
              children: [
                Expanded(
                  child: _summaryTile(
                    icon: Icons.fitness_center_rounded,
                    color: FitnessPalette.amber,
                    label: 'Strength Volume',
                    value: totalVolume > 0
                        ? '${totalVolume.round()} kg'
                        : 'No entry',
                  ),
                ),
                SizedBox(width: 8.w),
                Expanded(
                  child: _summaryTile(
                    icon: Icons.bedtime_rounded,
                    color: FitnessPalette.sleep,
                    label: 'Avg Sleep',
                    value: avgSleepH != null
                        ? '${avgSleepH.toStringAsFixed(1)} h (${sleeps.length}n)'
                        : 'No entry',
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _buildWeightChart(
      List<WeightEntry> weights, Map<String, double> avgMap) {
    final start = weights.first.loggedAt;
    final rawSpots = weights
        .map((w) => FlSpot(
              w.loggedAt.difference(start).inDays.toDouble(),
              w.weightKg,
            ))
        .toList();
    final avgSpots = weights
        .where((w) => avgMap.containsKey(w.localDate))
        .map((w) => FlSpot(
              w.loggedAt.difference(start).inDays.toDouble(),
              avgMap[w.localDate]!,
            ))
        .toList();

    final ys = weights.map((w) => w.weightKg).toList();
    final minY = (ys.reduce((a, b) => a < b ? a : b) - 1.5).floorToDouble();
    final maxY = (ys.reduce((a, b) => a > b ? a : b) + 1.5).ceilToDouble();

    return LineChart(
      LineChartData(
        minY: minY,
        maxY: maxY,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (_) =>
              const FlLine(color: Colors.white12, strokeWidth: 0.7),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 36.w,
              getTitlesWidget: (v, _) => Text(
                v.toStringAsFixed(0),
                style: TextStyle(color: FitnessPalette.muted, fontSize: 9.sp),
              ),
            ),
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: rawSpots,
            isCurved: false,
            color: FitnessPalette.cyan,
            barWidth: 2,
            dotData: const FlDotData(show: true),
          ),
          LineChartBarData(
            spots: avgSpots,
            isCurved: true,
            color: FitnessPalette.lime,
            barWidth: 2.5,
            dashArray: [5, 4],
            dotData: const FlDotData(show: false),
          ),
        ],
      ),
    );
  }

  Widget _legendDot(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8.r,
          height: 8.r,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        SizedBox(width: 4.w),
        Text(label,
            style: TextStyle(color: FitnessPalette.muted, fontSize: 10.sp)),
      ],
    );
  }

  Widget _summaryTile({
    required IconData icon,
    required Color color,
    required String label,
    required String value,
  }) {
    final empty = value == 'No entry';
    return FitnessCard(
      padding: EdgeInsets.all(12.r),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 18.r),
          SizedBox(height: 6.h),
          Text(
            label,
            style: TextStyle(
              color: FitnessPalette.muted,
              fontSize: 10.sp,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 2.h),
          Text(
            value,
            style: TextStyle(
              color: empty ? FitnessPalette.muted : FitnessPalette.text,
              fontSize: 14.sp,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}
