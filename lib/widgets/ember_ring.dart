import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../theme/app_theme.dart';

class EmberRingPainter extends CustomPainter {
  final double progress; // 0.0 to 1.0
  final double strokeWidth;
  final Color? accentColor;

  EmberRingPainter({
    required this.progress,
    this.strokeWidth = 14.0,
    this.accentColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;

    // Background track circle
    final trackPaint = Paint()
      ..color = AppColors.surfaceElevated
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, trackPaint);

    if (progress <= 0.0) return;

    final startAngle = -math.pi / 2;
    final sweepAngle = 2 * math.pi * progress.clamp(0.0, 1.0);

    final activeColor = accentColor ?? (progress >= 1.0 ? const Color(0xFFFF7A00) : AppColors.calmRed);

    // Gradient progress arc
    final rect = Rect.fromCircle(center: center, radius: radius);
    final sweepGradient = SweepGradient(
      startAngle: 0.0,
      endAngle: 2 * math.pi,
      colors: [activeColor, activeColor, activeColor],
      stops: const [0.0, 0.5, 1.0],
      transform: const GradientRotation(-math.pi / 2),
    );

    final progressPaint = Paint()
      ..shader = sweepGradient.createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(rect, startAngle, sweepAngle, false, progressPaint);

    // Glowing flame/leading edge dot
    final currentAngle = startAngle + sweepAngle;
    final dotCenter = Offset(
      center.dx + radius * math.cos(currentAngle),
      center.dy + radius * math.sin(currentAngle),
    );

    final glowPaint = Paint()
      ..color = activeColor.withOpacity(0.6)
      ..style = PaintingStyle.fill
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    canvas.drawCircle(dotCenter, strokeWidth * 0.9, glowPaint);

    final dotPaint = Paint()
      ..color = AppColors.textPrimary
      ..style = PaintingStyle.fill;
    canvas.drawCircle(dotCenter, strokeWidth * 0.38, dotPaint);
  }

  @override
  bool shouldRepaint(covariant EmberRingPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.strokeWidth != strokeWidth;
  }
}

class EmberRingCard extends StatelessWidget {
  final int streakCount;
  final double completionRate; // e.g. 0.86 (4 of 5 pillars)
  final int completedPillars;
  final int totalPillars;
  final bool isCompleted;
  final VoidCallback? onTapToDoHistory;
  final VoidCallback? onTapCustomLogs;
  final VoidCallback? onTapRing;
  final VoidCallback? onTapPillarsBadge;
  final Color? accentColor;

  const EmberRingCard({
    Key? key,
    required this.streakCount,
    required this.completionRate,
    required this.completedPillars,
    this.totalPillars = 4,
    this.isCompleted = false,
    this.onTapToDoHistory,
    this.onTapCustomLogs,
    this.onTapRing,
    this.onTapPillarsBadge,
    this.accentColor,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final bool doneToday = isCompleted || completionRate >= 1.0;
    final effectiveAccent = accentColor ?? (doneToday ? const Color(0xFFFF7A00) : AppColors.calmRed);

    return Container(
        padding: const EdgeInsets.all(24),
        decoration: AppTheme.cardDecoration3D.copyWith(
          borderRadius: BorderRadius.circular(AppRadius.hero),
        ),
        child: Stack(
          children: [
            Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'DAY COUNTER',
                          style: AppTypography.mono(size: 11, color: effectiveAccent).copyWith(
                            letterSpacing: 1.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Composite Streak',
                          style: AppTypography.title(size: 18),
                        ),
                      ],
                    ),
                    InkWell(
                      onTap: onTapPillarsBadge,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceElevated,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                          border: doneToday ? Border.all(color: const Color(0xFFFF7A00).withOpacity(0.4), width: 1) : null,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.local_fire_department, color: effectiveAccent, size: 16),
                            const SizedBox(width: 4),
                            Text(
                              '$completedPillars/$totalPillars Pillars',
                              style: AppTypography.mono(size: 12, color: AppColors.textPrimary),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: 220,
                  height: 220,
                  child: GestureDetector(
                    onTap: onTapRing,
                    behavior: HitTestBehavior.opaque,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                      TweenAnimationBuilder<double>(
                        tween: Tween<double>(begin: 0.0, end: completionRate),
                        duration: const Duration(milliseconds: 1400),
                        curve: Curves.easeOutCubic,
                        builder: (context, val, child) {
                          return CustomPaint(
                            size: const Size(220, 220),
                            painter: EmberRingPainter(progress: val, strokeWidth: 16.0, accentColor: effectiveAccent),
                          );
                        },
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.local_fire_department,
                            color: effectiveAccent,
                            size: 32,
                          ).animate(onPlay: (c) => c.repeat(reverse: true)).scaleXY(
                            begin: 0.95, end: doneToday ? 1.25 : 1.1, duration: 1200.ms, curve: Curves.easeInOut,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '$streakCount',
                            style: AppTypography.displayBlack(size: 56, color: AppColors.textPrimary),
                          ),
                          Text(
                            'DAYS LOCKED IN',
                            style: AppTypography.mono(size: 11, color: AppColors.textMuted).copyWith(
                              letterSpacing: 1.2,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: effectiveAccent.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: effectiveAccent.withOpacity(0.35), width: 1),
                            ),
                            child: Text(
                              doneToday
                                  ? '100% Locked In · +1 Tomorrow'
                                  : '${(completionRate * 100).toInt()}% Done Today',
                              style: AppTypography.mono(size: 10, color: effectiveAccent).copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 36),
              ],
            ),
            // Bottom Right Corner To-Do History Button
            if (onTapToDoHistory != null)
              Positioned(
                bottom: 0,
                right: 0,
                child: InkWell(
                  onTap: onTapToDoHistory,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.white, width: 1),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.playlist_add_check, color: Colors.black, size: 14),
                        const SizedBox(width: 5),
                        Text(
                          'To-Do History',
                          style: AppTypography.mono(size: 11, color: Colors.black).copyWith(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            // Bottom Left Corner Custom Logs History Button
            if (onTapCustomLogs != null)
              Positioned(
                bottom: 0,
                left: 0,
                child: InkWell(
                  onTap: onTapCustomLogs,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.white, width: 1),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.history_edu, color: Colors.black, size: 14),
                        const SizedBox(width: 5),
                        Text(
                          'Custom Logs',
                          style: AppTypography.mono(size: 11, color: Colors.black).copyWith(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
    ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.08, end: 0, curve: Curves.easeOutQuart);
  }
}
