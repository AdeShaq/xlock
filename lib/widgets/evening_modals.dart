import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../data/app_repository.dart';
import '../models/next_day_todo.dart';
import '../models/custom_daily_log.dart';
import '../theme/app_theme.dart';

class EveningModals {
  static Future<void> showIfNeeded(BuildContext context, AppRepository repo) async {
    final now = DateTime.now();
    if (now.hour >= 20 && now.hour <= 22) {
      final tomorrow = DateTime.now().add(const Duration(days: 1));
      final tomorrowStr = '${tomorrow.year.toString().padLeft(4, '0')}-${tomorrow.month.toString().padLeft(2, '0')}-${tomorrow.day.toString().padLeft(2, '0')}';
      bool hasTodo = repo.nextDayTodos.any((dynamic l) {
        if (l is NextDayToDoList) return l.targetDateString == tomorrowStr;
        if (l is Map) return l['targetDateString'] == tomorrowStr;
        return false;
      });
      bool hasLog = repo.todayCustomDailyLogs.isNotEmpty;

      if (!hasTodo) {
        await showTodoModal(context, repo);
        if (!hasLog && context.mounted) {
          await showCustomLogModal(context, repo);
        }
      } else if (!hasLog) {
        await showCustomLogModal(context, repo);
      }
    }
  }

  static Future<void> showTodoModal(BuildContext context, AppRepository repo) async {
    final t1 = TextEditingController();
    final t2 = TextEditingController();
    final t3 = TextEditingController();

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (c) => AlertDialog(
        backgroundColor: AppColors.surfaceElevated,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFFF9500).withValues(alpha: 0.18),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.playlist_add_check, color: Color(0xFFFF9500), size: 20),
            ),
            const SizedBox(width: 10),
            Text('To-Dos for Tomorrow', style: AppTypography.title(size: 18)),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Plan your next day. What are your top 3 priorities?', style: AppTypography.body(size: 14, color: AppColors.textMuted)),
              const SizedBox(height: 16),
              TextField(
                controller: t1,
                style: AppTypography.body(size: 14),
                decoration: InputDecoration(
                  labelText: 'Priority Task 1',
                  filled: true,
                  fillColor: AppColors.surface,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: t2,
                style: AppTypography.body(size: 14),
                decoration: InputDecoration(
                  labelText: 'Priority Task 2',
                  filled: true,
                  fillColor: AppColors.surface,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: t3,
                style: AppTypography.body(size: 14),
                decoration: InputDecoration(
                  labelText: 'Task 3 (Optional)',
                  filled: true,
                  fillColor: AppColors.surface,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: Text('Skip', style: AppTypography.title(size: 14, color: AppColors.textMuted)),
          ),
          ElevatedButton(
            onPressed: () {
              if (t1.text.trim().isNotEmpty || t2.text.trim().isNotEmpty) {
                final tomorrow = DateTime.now().add(const Duration(days: 1));
                final tomorrowStr = '${tomorrow.year.toString().padLeft(4, '0')}-${tomorrow.month.toString().padLeft(2, '0')}-${tomorrow.day.toString().padLeft(2, '0')}';
                final list = NextDayToDoList(
                  targetDateString: tomorrowStr,
                  createdTimestamp: DateTime.now().toIso8601String(),
                  items: [
                    if (t1.text.trim().isNotEmpty) NextDayToDoItem(id: '1', text: t1.text.trim(), isCompleted: false),
                    if (t2.text.trim().isNotEmpty) NextDayToDoItem(id: '2', text: t2.text.trim(), isCompleted: false),
                    if (t3.text.trim().isNotEmpty) NextDayToDoItem(id: '3', text: t3.text.trim(), isCompleted: false),
                  ],
                );
                repo.saveNextDayTodo(list);
              }
              Navigator.pop(c);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFF9500),
              foregroundColor: Colors.black,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: Text('Save Plan', style: AppTypography.title(size: 14, color: Colors.black).copyWith(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  static Future<void> showCustomLogModal(BuildContext context, AppRepository repo) async {
    final t1 = TextEditingController();
    final t2 = TextEditingController();

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (c) => AlertDialog(
        backgroundColor: AppColors.surfaceElevated,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFF00E5FF).withValues(alpha: 0.18),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.history_edu, color: Color(0xFF00E5FF), size: 20),
            ),
            const SizedBox(width: 10),
            Text('Evening Custom Log', style: AppTypography.title(size: 18)),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Reflect on today\'s discipline and output.', style: AppTypography.body(size: 14, color: AppColors.textMuted)),
              const SizedBox(height: 16),
              TextField(
                controller: t1,
                maxLines: 3,
                style: AppTypography.body(size: 14),
                decoration: InputDecoration(
                  labelText: 'What did you actually accomplish today?',
                  filled: true,
                  fillColor: AppColors.surface,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: t2,
                maxLines: 2,
                style: AppTypography.body(size: 14),
                decoration: InputDecoration(
                  labelText: 'What is your mindset heading into tonight?',
                  filled: true,
                  fillColor: AppColors.surface,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: Text('Cancel', style: AppTypography.title(size: 14, color: AppColors.textMuted)),
          ),
          ElevatedButton(
            onPressed: () {
              if (t1.text.trim().isNotEmpty) {
                final log = CustomDailyLog(
                  id: DateTime.now().millisecondsSinceEpoch.toString(),
                  dateString: repo.todayString,
                  timeString: DateFormat('h:mm a').format(DateTime.now()),
                  actuallyDid: t1.text.trim(),
                  planNow: t2.text.trim(),
                );
                repo.saveCustomDailyLog(log);
              }
              Navigator.pop(c);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF00E5FF),
              foregroundColor: Colors.black,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: Text('Save Log', style: AppTypography.title(size: 14, color: Colors.black).copyWith(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}
