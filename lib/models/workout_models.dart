class SetLog {
  int reps;
  double weight;

  SetLog({required this.reps, required this.weight});

  Map<String, dynamic> toJson() => {'reps': reps, 'weight': weight};

  factory SetLog.fromJson(Map<String, dynamic> json) => SetLog(
        reps: json['reps'] ?? 0,
        weight: (json['weight'] ?? 0.0).toDouble(),
      );
}

class ExerciseLog {
  String exerciseId;
  String name;
  String category;
  List<SetLog> sets;
  int targetMinReps;
  int targetMaxReps;
  int targetSets;
  double incrementWeight;
  String imagePath;
  bool isCompletedForSession;
  int selectedTricepVariationIndex;

  ExerciseLog({
    required this.exerciseId,
    required this.name,
    required this.category,
    required this.sets,
    this.targetMinReps = 8,
    this.targetMaxReps = 12,
    this.targetSets = 3,
    this.incrementWeight = 2.5,
    this.imagePath = '',
    this.isCompletedForSession = false,
    this.selectedTricepVariationIndex = 0,
  });

  Map<String, dynamic> toJson() => {
        'exerciseId': exerciseId,
        'name': name,
        'category': category,
        'sets': sets.map((e) => e.toJson()).toList(),
        'targetMinReps': targetMinReps,
        'targetMaxReps': targetMaxReps,
        'targetSets': targetSets,
        'incrementWeight': incrementWeight,
        'imagePath': imagePath,
        'isCompletedForSession': isCompletedForSession,
        'selectedTricepVariationIndex': selectedTricepVariationIndex,
      };

  factory ExerciseLog.fromJson(Map<String, dynamic> json) {
    return ExerciseLog(
      exerciseId: json['exerciseId'] ?? '',
      name: json['name'] ?? '',
      category: json['category'] ?? '',
      sets: json['sets'] != null ? (json['sets'] as List).map((e) => SetLog.fromJson(Map<String, dynamic>.from(e))).toList() : [],
      targetMinReps: json['targetMinReps'] ?? 8,
      targetMaxReps: json['targetMaxReps'] ?? 12,
      targetSets: json['targetSets'] ?? 3,
      incrementWeight: (json['incrementWeight'] ?? 2.5).toDouble(),
      imagePath: json['imagePath'] ?? '',
      isCompletedForSession: json['isCompletedForSession'] ?? false,
      selectedTricepVariationIndex: json['selectedTricepVariationIndex'] ?? 0,
    );
  }
}

class WorkoutSession {
  String id;
  String dateString;
  String splitName;
  List<ExerciseLog> exercises;

  WorkoutSession({
    String? id,
    required this.dateString,
    required this.splitName,
    required this.exercises,
  }) : id = (id != null && id.isNotEmpty)
            ? id
            : '${dateString}_${splitName}_${DateTime.now().millisecondsSinceEpoch}';

  bool get isCompleted => exercises.any((e) => e.isCompletedForSession || e.sets.isNotEmpty);

  Map<String, dynamic> toJson() => {
        'id': id,
        'dateString': dateString,
        'splitName': splitName,
        'exercises': exercises.map((e) => e.toJson()).toList(),
      };

  factory WorkoutSession.fromJson(Map<String, dynamic> json) {
    final date = json['dateString'] ?? '';
    final split = json['splitName'] ?? 'Push';
    return WorkoutSession(
      id: json['id']?.toString() ?? '${date}_${split}',
      dateString: date,
      splitName: split,
      exercises: json['exercises'] != null
          ? (json['exercises'] as List).map((e) => ExerciseLog.fromJson(Map<String, dynamic>.from(e))).toList()
          : [],
    );
  }
}
