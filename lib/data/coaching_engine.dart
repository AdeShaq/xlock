import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'app_repository.dart';
import 'dart:math';

class CoachingEngine {
  final AppRepository repository;

  CoachingEngine(this.repository);

  String getInsightTitle() {
    return 'Analysis: Dynamic Progress & Focus';
  }

  /// Evaluates consistency across pillars and sends encouraging notifications to the device notification tray.
  Future<void> checkAndSendCoachingDeviceNotifications(FlutterLocalNotificationsPlugin plugin) async {
    final todayLog = repository.todayLog;
    final history = repository.dailyHistory;
    final profile = repository.profile;

    int last7DaysTotalPillars = 0;
    int last7DaysCompletedPillars = 0;
    int daysToLook = min(7, history.length);
    for (int i = 0; i < daysToLook; i++) {
      last7DaysTotalPillars += 4;
      last7DaysCompletedPillars += history[history.length - 1 - i].completedPillarsCount;
    }

    double completionRate = last7DaysTotalPillars == 0 ? 0 : last7DaysCompletedPillars / last7DaysTotalPillars;
    List<Map<String, String>> alertMessages = [];

    if (completionRate > 0 && completionRate < 0.6) {
      alertMessages.add({
        'title': '⚡ COACHING ALERT: Consistency Slipping',
        'body': '${profile.name}, your 7-day pillar completion is at ${(completionRate * 100).toStringAsFixed(0)}%. Step back into your focus routine now!',
      });
    }

    if (!todayLog.spiritualCheckIn && DateTime.now().hour >= 18) {
      alertMessages.add({
        'title': '🙏 COACHING ALERT: Quiet Time Pending',
        'body': 'You haven\'t logged your spiritual check-in today. Disconnect for 5 minutes and pray.',
      });
    }

    final pomodoros = todayLog.pomodoroLogs.length;
    if (pomodoros == 0 && DateTime.now().hour >= 14) {
      alertMessages.add({
        'title': '🎯 COACHING ALERT: 0 Focus Sessions',
        'body': 'It is past 2 PM with 0 deep work sessions logged. Initiate a 25-minute Pomodoro now.',
      });
    }

    const androidDetails = AndroidNotificationDetails(
      'coaching_notifications',
      'Coaching Notifications',
      channelDescription: 'Dynamic coaching insights and consistency alerts',
      importance: Importance.max,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
      playSound: true,
      enableVibration: true,
    );
    const details = NotificationDetails(android: androidDetails);

    final hours = [12, 16, 20];
    for (int i = 0; i < alertMessages.length && i < hours.length; i++) {
      final msg = alertMessages[i];
      final now = DateTime.now();
      var dt = DateTime(now.year, now.month, now.day, hours[i], 15);
      if (dt.isBefore(now)) {
        dt = dt.add(const Duration(days: 1));
      }

      try {
        await plugin.zonedSchedule(
          900 + i,
          msg['title']!,
          msg['body']!,
          tz.TZDateTime.from(dt, tz.local),
          details,
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: DateTimeComponents.time,
        );
      } catch (_) {}
    }
  }

  String generateInsight() {
    final todayLog = repository.todayLog;
    final history = repository.dailyHistory;
    final profile = repository.profile;
    
    // Calculate 7-day completion rate
    int last7DaysTotalPillars = 0;
    int last7DaysCompletedPillars = 0;
    
    int daysToLook = min(7, history.length);
    for (int i = 0; i < daysToLook; i++) {
      last7DaysTotalPillars += 4;
      last7DaysCompletedPillars += history[history.length - 1 - i].completedPillarsCount;
    }

    double completionRate = last7DaysTotalPillars == 0 
        ? 0 
        : last7DaysCompletedPillars / last7DaysTotalPillars;

    List<String> insights = [];

    // Rule 1: High completion rate
    if (completionRate >= 0.8) {
      insights.add('${profile.name}, you are maintaining an elite ${(completionRate * 100).toStringAsFixed(0)}% completion rate this week. Keep protecting your focus hours.');
    } else if (completionRate > 0 && completionRate < 0.5) {
      insights.add('Your recent consistency is slipping (${(completionRate * 100).toStringAsFixed(0)}%). Re-anchor to your morning routine to build momentum for the day.');
    }

    // Rule 2: Spiritual Streak
    if (repository.spiritualStreak >= 3) {
      insights.add('Your spiritual streak is at ${repository.spiritualStreak} days. Your consecration is foundational.');
    } else if (todayLog.spiritualCheckIn == false && DateTime.now().hour > 18) {
      insights.add('Evening check: You have not logged your spiritual growth today. Take 5 minutes to disconnect and pray.');
    } else if (todayLog.spiritualCheckIn == false && DateTime.now().hour < 10) {
      insights.add('Morning Check: Prioritize your quiet time before the noise of the day begins.');
    }

    // Rule 3: Morning Routine
    final morningCompleted = repository.morningRoutine.where((i) => i.isCompleted).length;
    if (morningCompleted < 5 && DateTime.now().hour > 10) {
      insights.add('Morning momentum was slow ($morningCompleted/${repository.morningRoutine.length} items). Redirect your physical energy immediately to reset the day.');
    } else if (morningCompleted >= 8) {
      insights.add('Strong morning execution ($morningCompleted/${repository.morningRoutine.length}). Carry this focus directly into your next focus session.');
    }

    // Rule 4: Recovery / Clean Streak
    if (repository.recoveryCleanStreak > 0 && repository.recoveryCleanStreak % 7 == 0) {
      insights.add('Milestone: ${repository.recoveryCleanStreak} days clean. The system is working. Do not get complacent.');
    }

    // Rule 5: Pomodoro Tracker
    final int pomodoros = todayLog.pomodoroLogs.length;
    if (pomodoros >= 4) {
      insights.add('Outstanding deep work session today! $pomodoros Pomodoros completed. Rest is just as important as the lock-in.');
    } else if (pomodoros == 0 && DateTime.now().hour > 14) {
      insights.add('It is past 2 PM and you have 0 deep work sessions logged. Initiate a Pomodoro now.');
    } else if (pomodoros > 0 && pomodoros < 4 && DateTime.now().hour > 18) {
      insights.add('You only logged $pomodoros focus sessions today. Analyze what distracted you and eliminate it tomorrow.');
    }

    // Rule 6: Water Tracking
    final int bottles = todayLog.customBodyMetrics['water_bottle'] ?? 0;
    final int sachets = todayLog.customBodyMetrics['water_sachet'] ?? 0;
    final totalWater = bottles + sachets;
    if (totalWater < 3 && DateTime.now().hour > 14) {
      insights.add('Dehydration alert. You have only logged $totalWater units of water today. Drink immediately.');
    } else if (totalWater == 0 && DateTime.now().hour > 10) {
      insights.add('Hydration deficit detected. You have not logged any water yet today.');
    }

    // Rule 7: To-Dos
    final todos = repository.todayToDoList?.items ?? [];
    if (todos.isNotEmpty) {
      final doneCount = todos.where((t) => t.isCompleted).length;
      final perc = doneCount / todos.length;
      if (perc < 0.5 && DateTime.now().hour > 12 && DateTime.now().hour < 18) {
        insights.add('Half the day is gone and less than 50% of your To-Dos are done. Accelerate.');
      } else if (perc < 0.8 && DateTime.now().hour >= 18) {
        insights.add('Evening check: You have unfinished critical tasks. Push through and complete them before resting.');
      } else if (perc == 1.0) {
        insights.add('To-Do list cleared. Excellent task execution today.');
      }
    }

    // Rule 8: Reading Tracker
    final bookTitle = repository.bookTracker.title;
    final readingMinutes = todayLog.readingMinutes;
    if (bookTitle != null && readingMinutes == 0 && DateTime.now().hour >= 20) {
      insights.add('Evening reminder: You have not read today. Even 10 minutes of "$bookTitle" compounds over time.');
    } else if (readingMinutes > 0 && readingMinutes >= (repository.bookTracker.currentTargetMinutes)) {
      insights.add('Reading target hit! ${readingMinutes}min logged today. Knowledge is your compound advantage.');
    }

    // Default if no specific insights triggered
    if (insights.isEmpty) {
      insights.add('${profile.name}, today is a blank slate. Focus on ${profile.skills.isNotEmpty ? profile.skills.first : "your craft"}. Treat urges like waves: rise, peak, and pass.');
    }

    // Always pick up to 3 distinct insights to make it dense and very active
    insights.shuffle();
    return insights.take(3).join(' ');
  }
}
