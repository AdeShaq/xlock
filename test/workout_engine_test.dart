import 'package:flutter_test/flutter_test.dart';
import 'package:xlock/engine/workout_engine.dart';
import 'package:xlock/models/workout_models.dart';

ExerciseLog exerciseWithSets(List<SetLog> sets) => ExerciseLog(
      exerciseId: 'bench',
      name: 'Bench Press',
      category: 'chest',
      sets: sets,
      targetMinReps: 8,
      targetMaxReps: 10,
      incrementWeight: 2.5,
      imagePath: 'assets/gifs/barbell-bench-press.gif',
    );

void main() {
  test('recommends a first-session baseline when no set is logged', () {
    final advice = ProgressiveOverloadEngine.exerciseRecommendation(
      history: [],
      splitName: 'Push',
      exercise: exerciseWithSets([]),
    );

    expect(advice, contains('Baseline needed'));
  });

  test('recommends the configured increment after hitting the top range', () {
    final exercise = exerciseWithSets([
      SetLog(weight: 60, reps: 10),
      SetLog(weight: 60, reps: 10),
    ]);
    final history = [
      WorkoutSession(
        dateString: '2026-07-20',
        splitName: 'Push',
        exercises: [exercise],
      ),
    ];

    final advice = ProgressiveOverloadEngine.exerciseRecommendation(
      history: history,
      splitName: 'Push',
      exercise: exercise,
    );

    expect(advice, contains('62.5kg'));
  });
}
