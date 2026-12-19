class MorningRoutineItem {
  final String id;
  String title;
  String subtitle;
  bool isCompleted;
  final bool hasRepCounter;
  int currentReps;
  int targetReps;
  String? selectedOptions;

  MorningRoutineItem({
    required this.id,
    required this.title,
    required this.subtitle,
    this.isCompleted = false,
    this.hasRepCounter = false,
    this.currentReps = 0,
    this.targetReps = 0,
    this.selectedOptions,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'subtitle': subtitle,
    'isCompleted': isCompleted,
    'hasRepCounter': hasRepCounter,
    'currentReps': currentReps,
    'targetReps': targetReps,
    'selectedOptions': selectedOptions,
  };

  factory MorningRoutineItem.fromJson(Map<String, dynamic> json) {
    return MorningRoutineItem(
      id: json['id'] ?? '',
      title: json['title'] ?? '',
      subtitle: json['subtitle'] ?? '',
      isCompleted: json['isCompleted'] ?? false,
      hasRepCounter: json['hasRepCounter'] ?? false,
      currentReps: json['currentReps'] ?? 0,
      targetReps: json['targetReps'] ?? 0,
      selectedOptions: json['selectedOptions'],
    );
  }

  static List<MorningRoutineItem> defaultItems() {
    return [
      MorningRoutineItem(
        id: 'wake',
        title: 'Wake up by 7AM',
        subtitle: 'Start the day intentional',
        isCompleted: false,
      ),
      MorningRoutineItem(
        id: 'wash_face',
        title: 'Wash Face/Pee',
        subtitle: 'Physical reset',
        isCompleted: false,
      ),
      MorningRoutineItem(
        id: 'thank_god',
        title: 'Thank God for waking up',
        subtitle: 'First words of gratitude',
        isCompleted: false,
      ),
      MorningRoutineItem(
        id: 'speak_pray',
        title: 'Speak into the day & Pray',
        subtitle: 'Set the spiritual tone',
        isCompleted: false,
      ),
      MorningRoutineItem(
        id: 'read_open_heavens',
        title: 'Read Open Heavens',
        subtitle: 'Daily devotional reading',
        isCompleted: false,
      ),
      MorningRoutineItem(
        id: 'clean_room',
        title: 'CLEAN room',
        subtitle: 'Immediate order',
        isCompleted: false,
      ),
      MorningRoutineItem(
        id: 'pushups',
        title: 'Do Pushups',
        subtitle: '40 -> scale to 100',
        hasRepCounter: true,
        currentReps: 0,
        targetReps: 100,
        isCompleted: false,
      ),
      MorningRoutineItem(
        id: 'hand_grips',
        title: 'Hand Grips',
        subtitle: '60 -> 100 reps',
        hasRepCounter: true,
        currentReps: 0,
        targetReps: 100,
        isCompleted: false,
      ),
      MorningRoutineItem(
        id: 'workout_options',
        title: 'Daily Workout',
        subtitle: 'Dumbbells / Squats / Abs',
        isCompleted: false,
      ),
      MorningRoutineItem(
        id: 'water',
        title: 'Drink 1 cup of salt water',
        subtitle: 'Morning hydration & minerals',
        isCompleted: false,
      ),
      MorningRoutineItem(
        id: 'meditate',
        title: 'Meditate on Verse of the Day',
        subtitle: 'Absorb wisdom',
        isCompleted: false,
      ),
      MorningRoutineItem(
        id: 'eat',
        title: 'Eat',
        subtitle: 'Fuel for the lock in',
        isCompleted: false,
      ),
      MorningRoutineItem(
        id: 'clean_house',
        title: 'CLEAN house',
        subtitle: 'Maintain pristine environment',
        isCompleted: false,
      ),
      MorningRoutineItem(
        id: 'listen_learn',
        title: 'Listen to Podcast / Music',
        subtitle: 'Learn something new today',
        isCompleted: false,
      ),
      MorningRoutineItem(
        id: 'rest_bath',
        title: 'Rest/Bath',
        subtitle: 'Reset before Lock In begins',
        isCompleted: false,
      ),
    ];
  }
}
