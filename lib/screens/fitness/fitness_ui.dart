// lib/screens/fitness/fitness_ui.dart
// Shared lightweight visual tokens & reusable cards for HIW Fitness (F1–F4).
// Zero animated GPU blurs — stays buttery smooth on 3–4 GB RAM Android phones.
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../core/fitness/fitness_store.dart';

class FitnessPalette {
  static const bgTop = Color(0xFF061216);
  static const bgBottom = Color(0xFF040A0D);
  static const card = Color(0xFF0B1C22);
  static const cardAlt = Color(0xFF10262E);
  static const border = Color(0x3338E8FF);
  static const lime = Color(0xFF7CFF2F);
  static const cyan = Color(0xFF00D8FF);
  static const mint = Color(0xFF2BFFB3);
  static const sleep = Color(0xFF8B5CF6);
  static const amber = Color(0xFFFBBF24);
  static const coral = Color(0xFFF87171);
  static const text = Color(0xFFF1F5F9);
  static const muted = Color(0xFF94A3B8);

  static IconData iconFor(FitnessActivityType type) {
    switch (type) {
      case FitnessActivityType.walking:
        return Icons.directions_walk_rounded;
      case FitnessActivityType.running:
        return Icons.directions_run_rounded;
      case FitnessActivityType.cycling:
        return Icons.directions_bike_rounded;
      case FitnessActivityType.strength:
        return Icons.fitness_center_rounded;
      case FitnessActivityType.yoga:
        return Icons.self_improvement_rounded;
      case FitnessActivityType.swimming:
        return Icons.pool_rounded;
      case FitnessActivityType.sports:
        return Icons.sports_tennis_rounded;
      case FitnessActivityType.custom:
        return Icons.bolt_rounded;
    }
  }

  static Color colorFor(FitnessActivityType type) {
    switch (type) {
      case FitnessActivityType.walking:
        return mint;
      case FitnessActivityType.running:
        return lime;
      case FitnessActivityType.cycling:
        return cyan;
      case FitnessActivityType.strength:
        return amber;
      case FitnessActivityType.yoga:
        return sleep;
      case FitnessActivityType.swimming:
        return const Color(0xFF38BDF8);
      case FitnessActivityType.sports:
        return const Color(0xFFFB7185);
      case FitnessActivityType.custom:
        return const Color(0xFFA3E635);
    }
  }
}

class FitnessCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final Color? borderColor;
  final VoidCallback? onTap;
  final double radius;

  const FitnessCard({
    super.key,
    required this.child,
    this.padding,
    this.borderColor,
    this.onTap,
    this.radius = 20,
  });

  @override
  Widget build(BuildContext context) {
    final content = RepaintBoundary(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: FitnessPalette.card,
          borderRadius: BorderRadius.circular(radius.r),
          border: Border.all(
            color: borderColor ?? FitnessPalette.border,
            width: 1,
          ),
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(radius.r),
          child: onTap != null
              ? InkWell(
                  borderRadius: BorderRadius.circular(radius.r),
                  onTap: onTap,
                  child: Padding(
                    padding: padding ?? EdgeInsets.all(14.r),
                    child: child,
                  ),
                )
              : Padding(
                  padding: padding ?? EdgeInsets.all(14.r),
                  child: child,
                ),
        ),
      ),
    );
    return content;
  }
}

class SourcePill extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;

  const SourcePill({
    super.key,
    required this.label,
    this.icon = Icons.offline_pin_rounded,
    this.color = FitnessPalette.mint,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(99.r),
        border: Border.all(color: color.withValues(alpha: 0.35), width: 0.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12.r, color: color),
          SizedBox(width: 4.w),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 10.sp,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}

String fmtShortDate(DateTime dt) {
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  return '${months[dt.month - 1]} ${dt.day}';
}

String fmtClock(DateTime dt) {
  final h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
  final m = dt.minute.toString().padLeft(2, '0');
  final ap = dt.hour >= 12 ? 'PM' : 'AM';
  return '$h:$m $ap';
}

String fmtElapsed(int totalSec) {
  final h = totalSec ~/ 3600;
  final m = (totalSec % 3600) ~/ 60;
  final s = totalSec % 60;
  if (h > 0) {
    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }
  return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
}
