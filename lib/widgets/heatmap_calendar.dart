import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../theme/app_theme.dart';
import '../models/daily_log.dart';
import '../data/app_repository.dart';
import '../utils/date_utils.dart';

class ConsistencyCalendarCard extends StatelessWidget {
  final AppRepository repository;
  final VoidCallback? onTapCalendar;
  final void Function(DailyLog)? onTapDay;

  const ConsistencyCalendarCard({
    Key? key,
    required this.repository,
    this.onTapCalendar,
    this.onTapDay,
  }) : super(key: key);

  DailyLog _logForDate(DateTime date) {
    final dateStr = XLockDateUtils.formatDate(date);
    if (dateStr == repository.todayString) {
      return repository.todayLog;
    }
    try {
      return repository.dailyHistory.firstWhere((l) => l.dateString == dateStr);
    } catch (_) {
      return DailyLog(dateString: dateStr);
    }
  }

  bool _isRecoveryClean(String dateStr) {
    return repository.recoveryHistory.any((r) => r.dateString == dateStr && r.isCleanDay);
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final monday = XLockDateUtils.mondayOfWeek(now);
    final enabledPillars = repository.enabledPillars;
    final totalActive = repository.totalActivePillarsCount;

    // Current calendar week Mon → Sun (device local time)
    final weekLogs = List.generate(7, (i) => _logForDate(monday.add(Duration(days: i))));

    // Rolling 30-day heatmap ending today
    final last30Logs = List.generate(30, (i) {
      return _logForDate(now.subtract(Duration(days: 29 - i)));
    });

    const emberAccent = Color(0xFFFF7A00);

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.surfaceElevated, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'CONSISTENCY & ACTIVITY',
                    style: AppTypography.mono(size: 11, color: emberAccent).copyWith(
                      letterSpacing: 1.2,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Weekly Check-Off & Month Heatmap',
                    style: AppTypography.title(size: 16),
                  ),
                ],
              ),
              InkWell(
                onTap: onTapCalendar,
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: const BoxDecoration(
                    color: AppColors.surfaceElevated,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.calendar_month_outlined, color: AppColors.textPrimary, size: 18),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(7, (index) {
              final date = monday.add(Duration(days: index));
              final log = weekLogs[index];
              final isToday = XLockDateUtils.isSameDay(date, now);
              final isClean = _isRecoveryClean(log.dateString);
              final isCompleted = log.isPillarsCompleted(enabledPillars, recoveryClean: isClean);
              final completedCount = log.countCompletedPillars(enabledPillars, recoveryClean: isClean);
              final dayLetter = XLockDateUtils.letterForWeekday(date.weekday);

              return Column(
                children: [
                  Text(
                    dayLetter,
                    style: AppTypography.mono(
                      size: 12,
                      color: isToday ? emberAccent : AppColors.textMuted,
                    ).copyWith(fontWeight: isToday ? FontWeight.w700 : FontWeight.normal),
                  ),
                  const SizedBox(height: 8),
                  InkWell(
                    onTap: onTapDay != null ? () => onTapDay!(log) : null,
                    borderRadius: BorderRadius.circular(18),
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: isCompleted ? emberAccent : AppColors.surfaceElevated,
                        shape: BoxShape.circle,
                        border: isToday
                            ? Border.all(color: emberAccent, width: 2)
                            : null,
                        boxShadow: isCompleted
                            ? [
                                BoxShadow(
                                  color: emberAccent.withValues(alpha: 0.35),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ]
                            : [],
                      ),
                      child: Center(
                        child: isCompleted
                            ? const Icon(Icons.check, color: Colors.black, size: 20)
                            : Text(
                                completedCount > 0 ? '$completedCount/$totalActive' : '0',
                                style: AppTypography.mono(
                                  size: 11,
                                  color: completedCount > 0 ? emberAccent : AppColors.textMuted,
                                ).copyWith(fontWeight: FontWeight.bold),
                              ),
                      ),
                    ),
                  ),
                ],
              );
            }),
          ),
          const SizedBox(height: 24),
          Divider(color: AppColors.surfaceElevated.withValues(alpha: 0.8), height: 1),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '30-DAY HEATMAP (PILLAR INTENSITY)',
                style: AppTypography.mono(size: 10, color: AppColors.textMuted).copyWith(
                  letterSpacing: 1.0,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                '$totalActive PILLARS ACTIVE',
                style: AppTypography.mono(size: 9, color: emberAccent).copyWith(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              const columns = 10;
              return Wrap(
                spacing: (constraints.maxWidth - (columns * 22)) / (columns - 1),
                runSpacing: 10,
                children: List.generate(30, (index) {
                  final log = last30Logs[index];
                  final date = now.subtract(Duration(days: 29 - index));
                  final isToday = XLockDateUtils.isSameDay(date, now);
                  final isClean = _isRecoveryClean(log.dateString);
                  final isCompleted = log.isPillarsCompleted(enabledPillars, recoveryClean: isClean);
                  final completedCount = log.countCompletedPillars(enabledPillars, recoveryClean: isClean);
                  final ratio = totalActive > 0 ? (completedCount / totalActive) : 0.0;

                  Color dotColor;
                  if (isCompleted || ratio >= 1.0) {
                    dotColor = emberAccent;
                  } else if (ratio >= 0.66) {
                    dotColor = const Color(0xFFFF9500).withValues(alpha: 0.85);
                  } else if (ratio >= 0.33) {
                    dotColor = const Color(0xFFFF9500).withValues(alpha: 0.55);
                  } else if (ratio > 0.0) {
                    dotColor = const Color(0xFFFF9500).withValues(alpha: 0.28);
                  } else {
                    dotColor = AppColors.surfaceElevated.withValues(alpha: 0.6);
                  }

                  return InkWell(
                    onTap: onTapDay != null ? () => onTapDay!(log) : null,
                    borderRadius: BorderRadius.circular(6),
                    child: Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        color: dotColor,
                        borderRadius: BorderRadius.circular(6),
                        border: isToday
                            ? Border.all(color: emberAccent, width: 1.5)
                            : null,
                      ),
                    ),
                  );
                }),
              );
            },
          ),
        ],
      ),
    ).animate().fadeIn(duration: 450.ms).slideY(begin: 0.1, end: 0, curve: Curves.easeOutQuart);
  }
}
