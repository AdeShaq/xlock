import '../data/app_repository.dart';
import '../models/daily_log.dart';
import '../models/coach_evaluation.dart';

class CoachEngine {
  static CoachEvaluation evaluateLog(DailyLog log, {AppRepository? repository}) {
    final StringBuffer feedback = StringBuffer();
    final name = (repository != null && repository.profile.name.isNotEmpty) 
        ? repository.profile.name 
        : 'Champion';
    final headline = (repository != null && repository.profile.headline.isNotEmpty)
        ? repository.profile.headline
        : null;

    final pct = log.completionPercentage;
    if (log.isLockedInDay || pct >= 0.95) {
      feedback.write("🔥 FLAWLESS LOCK-IN, $name! You hit 100% execution across physical, spiritual, and mental pillars.");
    } else if (pct >= 0.8) {
      feedback.write("⚡ STRONG COMPOUND MOMENTUM (${(pct * 100).toInt()}% completed), $name. High discipline performance today.");
    } else if (pct >= 0.6) {
      feedback.write("👍 SOLID PROGRESS (${(pct * 100).toInt()}%), $name. Good effort, but eliminate remaining friction points.");
    } else if (pct >= 0.4) {
      feedback.write("⚠️ MID-LEVEL EXECUTION (${(pct * 100).toInt()}%). $name, re-align your schedule and eliminate distractions.");
    } else if (pct > 0) {
      feedback.write("🚨 BELOW PAR OUTPUT (${(pct * 100).toInt()}%). $name, re-focus on consecration and core focus blocks.");
    } else {
      feedback.write("🛑 ZERO LOGGED OUTPUT. Wake up tomorrow, $name, with absolute urgency.");
    }

    if (headline != null) {
      feedback.write("\n🎯 Target Focus: $headline");
    }

    // --- PILLAR-LEVEL BREAKDOWN (4 Pillars) ---
    feedback.write("\n\n📊 PILLAR EXECUTION BREAKDOWN:");
    feedback.write("\n${log.morningRoutineLogged ? '✅' : '❌'} Morning Routine");
    feedback.write("\n${log.mentalCheckIn ? '✅' : '❌'} Mental Focus");
    feedback.write("\n${log.spiritualCheckIn ? '✅' : '❌'} Spiritual Consecration");
    feedback.write("\n${log.physicalCheckIn ? '✅' : '❌'} Physical Discipline");

    // --- PHYSICAL ACTIVITY DATA ---
    final hasPhysicalData = log.pushupReps > 0 || log.handGripReps > 0 || log.dumbbellReps > 0 || log.squatReps > 0 || log.absReps > 0;
    if (hasPhysicalData) {
      feedback.write("\n\n💪 PHYSICAL ACTIVITY LOG:");
      if (log.pushupReps > 0) feedback.write("\n• Pushups: ${log.pushupReps} reps");
      if (log.handGripReps > 0) feedback.write("\n• Hand Grips: ${log.handGripReps} reps");
      if (log.dumbbellReps > 0) {
        feedback.write("\n• Dumbbells: ${log.dumbbellReps} total reps");
        if (log.dumbbellSets > 0) feedback.write(" (${log.dumbbellSets} sets × ${log.dumbbellRepsPerSet} reps/set)");
      }
      if (log.squatReps > 0) feedback.write("\n• Squats: ${log.squatReps} reps");
      if (log.absReps > 0) feedback.write("\n• Abs: ${log.absReps} reps");
    }

    // --- CUSTOM BODY METRICS ---
    if (log.customBodyMetrics != null && log.customBodyMetrics!.isNotEmpty) {
      final activeMetrics = <String>[];
      log.customBodyMetrics!.forEach((key, val) {
        if (val > 0) activeMetrics.add("$key: $val");
      });
      if (activeMetrics.isNotEmpty) {
        feedback.write("\n\n📐 CUSTOM TRACKING:");
        for (final m in activeMetrics) {
          feedback.write("\n• $m");
        }
      }
    }

    // --- HYDRATION ---
    if (log.waterBottles > 0 || log.waterSachets > 0) {
      feedback.write("\n\n💧 HYDRATION: ${log.waterBottles} bottles, ${log.waterSachets} sachets");
      if (log.waterBottles >= 8) {
        feedback.write(" — EXCELLENT hydration level!");
      } else if (log.waterBottles >= 4) {
        feedback.write(" — Good, but push for 8+ bottles.");
      } else {
        feedback.write(" — ⚠️ Increase water intake significantly.");
      }
    }

    // --- NUTRITION ---
    if (log.meals.isNotEmpty) {
      feedback.write("\n\n🍽️ NUTRITION: ${log.meals.length} meals logged");
    }

    // --- READING & KNOWLEDGE ---
    if (log.readingMinutes > 0 || log.readingPages > 0) {
      feedback.write("\n\n📚 READING: ${log.readingMinutes}min / ${log.readingPages} pages");
    }

    // --- FOCUS SESSIONS ---
    if (log.pomodoroLogs.isNotEmpty) {
      feedback.write("\n\n⏱️ DEEP FOCUS: ${log.pomodoroLogs.length} focus session(s) completed");
    }

    // --- WAKE/SLEEP TRACKING ---
    if (log.wokeUp && log.wakeTimestamp != null) {
      feedback.write("\n\n⏰ Woke up at ${log.wakeTimestamp}");
    }
    if (log.slept && log.sleepTimestamp != null) {
      feedback.write("\n🌙 Sleep logged at ${log.sleepTimestamp}");
    }

    // --- MOOD ---
    if (log.mood != null && log.mood!.isNotEmpty) {
      feedback.write("\n\n🧠 Mood: ${log.mood}");
    }

    if (repository != null) {
      feedback.write("\n\n📊 PERSONAL INTELLIGENCE INSIGHTS:");

      // Streaks with trend context
      if (repository.currentStreak > 0) {
        final streakMsg = repository.currentStreak >= 7 
            ? " 🔥 Incredible consistency!" 
            : repository.currentStreak >= 3 
                ? " Building momentum!"
                : "";
        feedback.write("\n• 🔥 Lock-In Streak: ${repository.currentStreak} consecutive days$streakMsg");
      }
      if (repository.pushupStreak > 0) {
        feedback.write("\n• Pushups Streak: ${repository.pushupStreak} consecutive active days");
      }
      if (repository.handGripStreak > 0) {
        feedback.write("\n• Hand Grips Streak: ${repository.handGripStreak} consecutive active days");
      }
      if (repository.spiritualStreak > 0) {
        feedback.write("\n• Spiritual Streak: ${repository.spiritualStreak} consecutive days");
      }
      if (repository.recoveryCleanStreak > 0) {
        feedback.write("\n• Recovery Clean Streak: ${repository.recoveryCleanStreak} days clean");
      }

      // Learning Commitments
      final skillsCount = repository.learningSkills.length;
      if (skillsCount > 0) {
        final topSkills = repository.learningSkills.take(3).map((s) => "${s.name} (${s.progressPercent}%)").join(', ');
        feedback.write("\n• Learning Commitments: $skillsCount tracked ($topSkills).");
      }

      // Spiritual & Reading
      final prayerCount = repository.prayerRequests.length;
      if (prayerCount > 0) {
        feedback.write("\n• Spiritual: $prayerCount active prayer targets.");
      }
      final readingSessions = repository.bookTracker.sessions.length;
      if (readingSessions > 0 || repository.bookTracker.title != null) {
        final bookTitle = repository.bookTracker.title ?? 'Reading List';
        feedback.write("\n• Knowledge: $readingSessions sessions logged for $bookTitle.");
        // Add reading progress insight
        if (repository.bookTracker.totalPages > 0) {
          final pagesProgress = (repository.bookTracker.pagesProgress * 100).toInt();
          feedback.write(" ($pagesProgress% complete)");
        }
      }

      // ToDo completion for the day
      final todoList = repository.todayToDoList;
      if (todoList != null && todoList.items.isNotEmpty) {
        final completed = todoList.items.where((i) => i.isCompleted).length;
        final total = todoList.items.length;
        feedback.write("\n• To-Do: $completed/$total items completed");
        if (completed == total) {
          feedback.write(" — 🎯 ALL DONE!");
        } else {
          feedback.write(" — ${total - completed} remaining.");
        }
      }

      // Custom Goal Checks
      if (repository.customGoalChecks.isNotEmpty) {
        final completedGoals = repository.customGoalChecks.where((g) => g.isCompletedToday).length;
        feedback.write("\n• Goal Checks: $completedGoals/${repository.customGoalChecks.length} completed today.");
      }

      // Gym Workouts
      if (repository.workoutHistory.isNotEmpty) {
        final completedGymSessions = repository.workoutHistory.where((w) => w.isCompleted).length;
        feedback.write("\n• 🏋️ Gym Overload: $completedGymSessions completed workout split session(s).");
      }

      // Custom Daily Logs
      if (repository.customDailyLogsHistory.isNotEmpty) {
        final todayCustomLogs = repository.todayCustomDailyLogs;
        feedback.write("\n• 📝 Custom Logs: ${todayCustomLogs.length} entry/entries logged today.");
      }

      // Daily Assessments
      if (repository.dailyAssessments.isNotEmpty) {
        feedback.write("\n• Total Daily Assessments Completed: ${repository.dailyAssessments.length}");
      }

      // --- PERSONALIZED COACHING TIPS ---
      feedback.write("\n\n💡 COACHING INSIGHTS:");
      
      // Correlate mood with activity for smarter coaching
      if (!log.physicalCheckIn && log.mood != null) {
        feedback.write("\n• Physical activity improves mood and energy. Try logging even a short session today.");
      }
      if (!log.spiritualCheckIn) {
        feedback.write("\n• Spiritual grounding reduces anxiety. Take a moment for prayer or reflection.");
      }
      if (log.waterBottles < 4) {
        feedback.write("\n• Your hydration is low — this directly impacts focus and energy. Drink more water now.");
      }
      if (!log.mentalCheckIn && log.pomodoroLogs.isEmpty) {
        feedback.write("\n• No focus sessions logged. Start with just a 5-minute sprint to build momentum.");
      }
      if (log.readingMinutes == 0 && repository.bookTracker.title != null) {
        feedback.write("\n• You haven't read today. Even 10 minutes of ${repository.bookTracker.title} compounds over time.");
      }
    }

    return CoachEvaluation(
      dateString: log.dateString,
      feedbackText: feedback.toString(),
      completionPercentage: log.completionPercentage,
    );
  }
}
