import '../models/workout_models.dart';

class ProgressiveOverloadEngine {
  static double calculateNextSetLoad({
    required double currentWeight,
    required int repsAchieved,
    required int targetMin,
    required int targetMax,
    required double increment,
  }) {
    if (repsAchieved >= targetMax) {
      return currentWeight + increment;
    }
    if (repsAchieved < targetMin) {
      return (currentWeight - increment).clamp(0, double.infinity);
    }
    return currentWeight;
  }

  static String analyzePerformance(ExerciseLog log) {
    if (log.sets.isEmpty) {
      return 'Log your first set to establish a baseline weight.';
    }

    int setsHitTarget = 0;
    int setsFailedMinimum = 0;

    for (var set in log.sets) {
      if (set.reps >= log.targetMaxReps) {
        setsHitTarget++;
      } else if (set.reps < log.targetMinReps) {
        setsFailedMinimum++;
      }
    }

    final lastSet = log.sets.last;
    final nextWeight = calculateNextSetLoad(
      currentWeight: lastSet.weight,
      repsAchieved: lastSet.reps,
      targetMin: log.targetMinReps,
      targetMax: log.targetMaxReps,
      increment: log.incrementWeight,
    );

    if (log.sets.length >= 2 && setsHitTarget >= (log.sets.length / 2).ceil()) {
      return 'Ready! Increase to ${nextWeight.toStringAsFixed(1)}kg next session (+${log.incrementWeight}kg).';
    }
    if (setsFailedMinimum >= 2) {
      return 'Not ready — drop to ${nextWeight.toStringAsFixed(1)}kg. Keep building in the ${log.targetMinReps}-${log.targetMaxReps} rep range.';
    }
    return 'Keep building! Target ${log.targetMaxReps} reps. Next set: ${nextWeight.toStringAsFixed(1)}kg.';
  }

  /// Gives the lifter a recommendation based on the most recent *logged*
  /// session for this exact exercise. This deliberately ignores empty
  /// sessions, so simply opening Gym Mode never overwrites a useful baseline.
  static String exerciseRecommendation({
    required List<WorkoutSession> history,
    required String splitName,
    required ExerciseLog exercise,
  }) {
    final matchingSessions = history
        .where((session) => session.splitName == splitName)
        .map((session) {
          ExerciseLog? matchingExercise;
          for (final candidate in session.exercises) {
            if (candidate.name == exercise.name && candidate.sets.isNotEmpty) {
              matchingExercise = candidate;
              break;
            }
          }
          return (session: session, exercise: matchingExercise);
        })
        .where((entry) => entry.exercise != null)
        .toList()
      ..sort((a, b) => a.session.dateString.compareTo(b.session.dateString));

    if (matchingSessions.isEmpty) {
      return 'Baseline needed: log your first working set. Stay in the '
          '${exercise.targetMinReps}-${exercise.targetMaxReps} rep range.';
    }

    final latest = matchingSessions.last.exercise!;
    final completedSets = latest.sets;
    final topSet = completedSets.reduce(
      (best, set) => set.weight > best.weight ? set : best,
    );
    final setsAtTopOfRange = completedSets
        .where((set) => set.reps >= exercise.targetMaxReps)
        .length;
    final setsBelowRange = completedSets
        .where((set) => set.reps < exercise.targetMinReps)
        .length;
    final nextLoad = calculateNextSetLoad(
      currentWeight: topSet.weight,
      repsAchieved: topSet.reps,
      targetMin: exercise.targetMinReps,
      targetMax: exercise.targetMaxReps,
      increment: exercise.incrementWeight,
    );

    if (setsAtTopOfRange == completedSets.length) {
      return 'Progression unlocked: last session hit the top of the range. '
          'Use ${nextLoad.toStringAsFixed(1)}kg next time (+${exercise.incrementWeight}kg).';
    }
    if (setsBelowRange >= 2) {
      return 'Recovery signal: $setsBelowRange sets fell below the target. '
          'Use ${nextLoad.toStringAsFixed(1)}kg next time and rebuild clean reps.';
    }
    return 'Hold ${topSet.weight.toStringAsFixed(1)}kg and add reps until every '
        'working set reaches ${exercise.targetMaxReps}.';
  }

  static String weeklySplitReview(List<WorkoutSession> history, String splitName) {
    final now = DateTime.now();
    final weekStart = now.subtract(Duration(days: now.weekday - 1));
    final weekStartStr =
        '${weekStart.year.toString().padLeft(4, '0')}-${weekStart.month.toString().padLeft(2, '0')}-${weekStart.day.toString().padLeft(2, '0')}';

    final thisWeek = history.where((s) {
      return s.splitName == splitName && s.dateString.compareTo(weekStartStr) >= 0;
    }).toList();

    if (thisWeek.isEmpty) {
      return 'No $splitName sessions logged this week. Pick your split and log sets to start progressive overload tracking.';
    }

    int readyCount = 0;
    int buildingCount = 0;
    for (final session in thisWeek) {
      for (final ex in session.exercises) {
        if (ex.sets.isEmpty) continue;
        final advice = analyzePerformance(ex);
        if (advice.startsWith('Ready!')) {
          readyCount++;
        } else if (advice.startsWith('Not ready')) {
          buildingCount++;
        }
      }
    }

    if (readyCount > buildingCount && readyCount > 0) {
      return '$splitName week review: $readyCount exercises ready to overload. Increase weight on those lifts next session.';
    }
    if (buildingCount > 0) {
      return '$splitName week review: Keep building — $buildingCount exercises need more reps before adding weight.';
    }
    return '$splitName week review: Solid volume logged. Push toward the top of your rep ranges.';
  }

  static double calculate1RM(SetLog bestSet) {
    if (bestSet.reps == 1) return bestSet.weight;
    return bestSet.weight * (1 + (bestSet.reps / 30.0));
  }
}
