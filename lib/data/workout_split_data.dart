import '../models/workout_models.dart';

class TricepVariation {
  final String title;
  final String assetPath;

  const TricepVariation({required this.title, required this.assetPath});
}

class ExerciseCategoryInfo {
  final String name;
  final String iconName;
  final List<String> muscleGroups;
  final List<Map<String, String>> exercises;

  const ExerciseCategoryInfo({
    required this.name,
    required this.iconName,
    required this.muscleGroups,
    required this.exercises,
  });
}

/// Gym programme powered by offline animated GIFs across all muscle groups.
class WorkoutSplitData {
  static const maleSplits = [
    'Push', 'Pull', 'Legs', 'Core', 'Forearms',
    'Belly Fat Burn & Core Melt',
    'Progressive Strength & Hypertrophy',
    'Full Body Shred',
  ];
  static const femaleSplits = [
    'Glutes & Legs', 'Upper Body & Tone', 'Core Sculpt', 'HIIT & Cardio',
    'Belly Fat Burn & Core Melt',
    'Progressive Strength & Hypertrophy',
    'Full Body Shred',
  ];

  static const List<TricepVariation> tricepVariations = [
    TricepVariation(
      title: 'Cable Standing Neutral Grip Overhead',
      assetPath: 'assets/gifs/Cable Standing Neutral Grip Overhead Triceps Extension.gif',
    ),
    TricepVariation(
      title: 'Dumbbell Seated Alternate Overhead',
      assetPath: 'assets/gifs/Dumbbell Seated Alternate Overhead Triceps Extension.gif',
    ),
    TricepVariation(
      title: 'Triceps Bench Dips',
      assetPath: 'assets/gifs/Bench-Dips.gif',
    ),
  ];

  static List<ExerciseLog> exercisesForSplit(String split, {String gender = 'Male', String goal = 'Build Muscle'}) {
    switch (split) {
      case 'Belly Fat Burn & Core Melt': return _bellyFatCoreMelt();
      case 'Progressive Strength & Hypertrophy': return _progressiveStrength();
      case 'Full Body Shred': return _fullBodyShred();
    }

    if (gender == 'Female') {
      switch (split) {
        case 'Glutes & Legs': return _femaleGlutesLegs();
        case 'Upper Body & Tone': return _femaleUpperTone();
        case 'Core Sculpt': return _femaleCoreSculpt();
        case 'HIIT & Cardio': return _femaleHiitCardio();
        default: return _femaleGlutesLegs();
      }
    }

    switch (split) {
      case 'Push': return _pushDay();
      case 'Pull': return _pullDay();
      case 'Legs': return _legsDay();
      case 'Core': return _coreDay();
      case 'Forearms': return _forearmsDay();
      default: return _pushDay();
    }
  }

  static List<ExerciseLog> _bellyFatCoreMelt() => [
    _ex('bf1', 'Ab Wheel Rollout', 'Core & Fat Burn', 12, 20, 'assets/gifs/ab-wheel-rollout.gif', sets: 4),
    _ex('bf2', 'Body Saw Plank', 'Core & Fat Burn', 30, 60, 'assets/gifs/body-saw-plank.gif', sets: 4),
    _ex('bf3', 'Bicycle Crunch', 'Core & Fat Burn', 20, 30, 'assets/gifs/bicycle-crunch.gif', sets: 4),
    _ex('bf4', 'Burpee Long Jump', 'Core & Fat Burn', 10, 15, 'assets/gifs/Burpee-Long-Jump.gif', sets: 4),
    _ex('bf5', 'Normal Hand Plank', 'Core & Fat Burn', 45, 60, 'assets/gifs/normal hand plank.gif', sets: 3),
  ];

  static List<ExerciseLog> _progressiveStrength() => [
    _ex('ps1', 'Bench Press', 'Strength & Hypertrophy', 5, 8, 'assets/gifs/barbell-bench-press.gif', sets: 5),
    _ex('ps2', 'Dumbbell Goblet Squat', 'Strength & Hypertrophy', 6, 10, 'assets/gifs/Dumbbell-Goblet-Squat.gif', sets: 4),
    _ex('ps3', 'Barbell Bent Over Row', 'Strength & Hypertrophy', 6, 10, 'assets/gifs/barbell-bent-over-row.gif', sets: 4),
    _ex('ps4', 'Dumbbell Shoulder Press', 'Strength & Hypertrophy', 8, 12, 'assets/gifs/dumbbell-shoulder-press.gif', sets: 4),
    _ex('ps5', 'Barbell Romanian Deadlift', 'Strength & Hypertrophy', 8, 12, 'assets/gifs/barbell-romanian-deadlift.gif', sets: 4),
  ];

  static List<ExerciseLog> _fullBodyShred() => [
    _ex('fb1', 'Dumbbell Goblet Squat', 'Full Body Shred', 10, 15, 'assets/gifs/Dumbbell-Goblet-Squat.gif', sets: 4),
    _ex('fb2', 'Bench Press', 'Full Body Shred', 8, 12, 'assets/gifs/barbell-bench-press.gif', sets: 4),
    _ex('fb3', 'Lat Pulldown', 'Full Body Shred', 10, 15, 'assets/gifs/lat-pulldown.gif', sets: 4),
    _ex('fb4', 'Pendulum Lunge', 'Full Body Shred', 12, 16, 'assets/gifs/pendulum-lunge.gif', sets: 3),
    _ex('fb5', 'Bicycle Crunch', 'Full Body Shred', 20, 30, 'assets/gifs/bicycle-crunch.gif', sets: 3),
  ];

  static const List<ExerciseCategoryInfo> exerciseLibrary = [
    ExerciseCategoryInfo(
      name: 'Arms (Biceps)',
      iconName: 'fitness_center',
      muscleGroups: ['Short Head', 'Long Head', 'Brachialis'],
      exercises: [
        {'name': 'Barbell Curl', 'asset': 'assets/gifs/barbell-curl.gif'},
        {'name': 'Double Arm Dumbbell Curl', 'asset': 'assets/gifs/Double-Arm-Dumbbell-Curl.gif'},
        {'name': 'Dumbbell Curl', 'asset': 'assets/gifs/Dumbbell-Curl.gif'},
        {'name': 'Hammer Curl', 'asset': 'assets/gifs/hammer-curl.gif'},
        {'name': 'Concentration Curl', 'asset': 'assets/gifs/concentration-curl.gif'},
        {'name': 'Barbell Preacher Curl', 'asset': 'assets/gifs/barbell-preacher-curl.gif'},
        {'name': 'Dumbbell Preacher Curl', 'asset': 'assets/gifs/Dumbbell-Preacher-Curl.gif'},
        {'name': 'Single Dumbbell Preacher Curl', 'asset': 'assets/gifs/single Dumbbell-Preacher-Curl.gif'},
        {'name': 'EZ Bar Preacher Curl', 'asset': 'assets/gifs/EZ-Bar-Preacher-Curl.gif'},
        {'name': 'Z Bar Preacher Curl', 'asset': 'assets/gifs/Z-Bar-Preacher-Curl.gif'},
        {'name': 'Machine Preacher Curl', 'asset': 'assets/gifs/machine preacher curl.gif'},
        {'name': 'Barbell Spider Curl', 'asset': 'assets/gifs/barbell-spider-curl.gif'},
        {'name': 'Cable Curl', 'asset': 'assets/gifs/cable-curl.gif'},
        {'name': 'Cable Single Arm Hammer Curl', 'asset': 'assets/gifs/cable-single-arm-hammer-curl.gif'},
        {'name': 'Incline Dumbbell Curl', 'asset': 'assets/gifs/incline-dumbbell-curl.gif'},
        {'name': 'EZ Bar Curl', 'asset': 'assets/gifs/ez_bar_curl.gif'},
        {'name': 'Seated Zottman Curl', 'asset': 'assets/gifs/Seated-Zottman-Curl.gif'},
        {'name': 'Standing Barbell Concentration Curl', 'asset': 'assets/gifs/Standing-Barbell-Concentration-Curl.gif'},
        {'name': 'Waiter Curl', 'asset': 'assets/gifs/waiter-curl.gif'},
      ],
    ),
    ExerciseCategoryInfo(
      name: 'Triceps',
      iconName: 'fitness_center',
      muscleGroups: ['Lateral Head', 'Long Head', 'Medial Head'],
      exercises: [
        {'name': 'Triceps Pushdown', 'asset': 'assets/gifs/pushdown.gif'},
        {'name': 'Rope Pushdown', 'asset': 'assets/gifs/rope-pushdown.gif'},
        {'name': 'One Arm Triceps Pushdown', 'asset': 'assets/gifs/One-arm-triceps-pushdown.gif'},
        {'name': 'One Arm Reverse Pushdown', 'asset': 'assets/gifs/One-Arm-Reverse-Push-Down.gif'},
        {'name': 'Tricep Kickback', 'asset': 'assets/gifs/tricep-kickback.gif'},
        {'name': 'Dumbbell Kickback', 'asset': 'assets/gifs/Dumbbell-Kickback.gif'},
        {'name': 'Triceps Bench Dips', 'asset': 'assets/gifs/Triceps-Dips.gif'},
        {'name': 'Bench Dips', 'asset': 'assets/gifs/Bench-Dips.gif'},
        {'name': 'One Arm Single Leg Bench Dips', 'asset': 'assets/gifs/One-arm-Single-leg-Bench-Dips.gif'},
        {'name': 'Skull Crusher', 'asset': 'assets/gifs/skull-crusher.gif'},
        {'name': 'EZ Barbell Lying Tricep Extension', 'asset': 'assets/gifs/EZ barbell lying tricep extension.gif'},
        {'name': 'One Arm Lying Triceps Extension', 'asset': 'assets/gifs/One-Arm-Lying-Triceps-Extension.gif'},
        {'name': 'Close Grip Bench Press', 'asset': 'assets/gifs/close-grip-bench-press.gif'},
        {'name': 'Barbell JM Press', 'asset': 'assets/gifs/Barbell-JM-Press.gif'},
        {'name': 'Cable Rope Overhead Triceps Extension', 'asset': 'assets/gifs/Cable-Rope-Overhead-Triceps-Extension.gif'},
        {'name': 'Cable Standing Neutral Grip Overhead Triceps Extension', 'asset': 'assets/gifs/Cable Standing Neutral Grip Overhead Triceps Extension.gif'},
        {'name': 'Cable Standing Single Arm Horizontal Triceps Extension', 'asset': 'assets/gifs/Cable Standing Single Arm Horizontal Triceps Extension.gif'},
        {'name': 'Dumbbell Seated Alternate Overhead Triceps Extension', 'asset': 'assets/gifs/Dumbbell Seated Alternate Overhead Triceps Extension.gif'},
        {'name': 'Dumbbell Tricep Extension', 'asset': 'assets/gifs/dumbbell-tricep-extension.gif'},
      ],
    ),
    ExerciseCategoryInfo(
      name: 'Forearms & Wrists',
      iconName: 'pan_tool',
      muscleGroups: ['Flexors', 'Extensors', 'Grip Strength'],
      exercises: [
        {'name': 'Dumbbell Wrist Curl', 'asset': 'assets/gifs/Dumbbell-Wrist-Curl.gif'},
        {'name': 'Wrist Curl', 'asset': 'assets/gifs/wrist-curl.gif'},
        {'name': 'Barbell Reverse Wrist Curl', 'asset': 'assets/gifs/Barbell-Reverse-Wrist-Curl.gif'},
        {'name': 'Reverse Wrist Curl', 'asset': 'assets/gifs/reverse-wrist-curl.gif'},
        {'name': 'Barbell Reverse Curl', 'asset': 'assets/gifs/Barbell-Reverse-Curl.gif'},
        {'name': 'Dumbbell Seated Neutral Wrist Curl', 'asset': 'assets/gifs/Dumbbell-Seated-Neutral-Wrist-Curl.gif'},
        {'name': 'Seated Barbell Finger Curl', 'asset': 'assets/gifs/seated-barbell-finger-curl.gif'},
        {'name': 'Wrist Roller', 'asset': 'assets/gifs/wrist-roller.gif'},
        {'name': 'Wrist Rotations', 'asset': 'assets/gifs/wrist-rotations.gif'},
        {'name': 'Wrist Circles Stretch', 'asset': 'assets/gifs/Wrist-Circles-Stretch.gif'},
        {'name': 'Farmers Walk', 'asset': 'assets/gifs/farmers-walk.gif'},
        {'name': 'Dead Hang', 'asset': 'assets/gifs/dead-hang.gif'},
      ],
    ),
    ExerciseCategoryInfo(
      name: 'Chest & Dips',
      iconName: 'sports_gymnastics',
      muscleGroups: ['Upper Chest', 'Mid Chest', 'Lower Chest', 'Inner Pecs'],
      exercises: [
        {'name': 'Barbell Bench Press', 'asset': 'assets/gifs/barbell-bench-press.gif'},
        {'name': 'Bench Press', 'asset': 'assets/gifs/barbell-bench-press.gif'},
        {'name': 'Incline Barbell Bench Press', 'asset': 'assets/gifs/Incline-Barbell-Bench-Press.gif'},
        {'name': 'Incline Dumbbell Press', 'asset': 'assets/gifs/incline-dumbbell-press.gif'},
        {'name': 'Dumbbell Fly', 'asset': 'assets/gifs/Dumbbell-Fly.gif'},
        {'name': 'Incline Dumbbell Fly', 'asset': 'assets/gifs/incline-dumbbell-fly.gif'},
        {'name': 'Incline Chest Fly Machine', 'asset': 'assets/gifs/Incline-Chest-Fly-Machine.gif'},
        {'name': 'Pec Deck Fly', 'asset': 'assets/gifs/pec-deck-fly.gif'},
        {'name': 'Pec Deck', 'asset': 'assets/gifs/pec-deck.gif'},
        {'name': 'Chest Dip', 'asset': 'assets/gifs/chest-dip.gif'},
        {'name': 'Push Up', 'asset': 'assets/gifs/push-up.gif'},
        {'name': 'Decline Pushup', 'asset': 'assets/gifs/decline-push-up.gif'},
        {'name': 'Diamond Pushup', 'asset': 'assets/gifs/diamond-push-up.gif'},
        {'name': 'Burpee with Pushup', 'asset': 'assets/gifs/Burpee-with-Push-Up.gif'},
        {'name': 'Cable Crossover', 'asset': 'assets/gifs/cable-crossover.gif'},
        {'name': 'High Cable Crossover', 'asset': 'assets/gifs/High-Cable-Crossover.gif'},
        {'name': 'Low Cable Crossover', 'asset': 'assets/gifs/Low-Cable-Crossover.gif'},
        {'name': 'Cable Upper Chest Crossovers', 'asset': 'assets/gifs/Cable-Upper-Chest-Crossovers.gif'},
        {'name': 'Dumbbell Pullover', 'asset': 'assets/gifs/Dumbbell-Pullover.gif'},
      ],
    ),
    ExerciseCategoryInfo(
      name: 'Back & Traps',
      iconName: 'accessibility_new',
      muscleGroups: ['Lats', 'Rhomboids', 'Lower Back', 'Upper Traps'],
      exercises: [
        {'name': 'Barbell Bent Over Row', 'asset': 'assets/gifs/barbell-bent-over-row.gif'},
        {'name': 'Bent Over Dumbbell Row', 'asset': 'assets/gifs/Bent-Over-Dumbbell-Row.gif'},
        {'name': 'Dumbbell Row', 'asset': 'assets/gifs/dumbbell-row.gif'},
        {'name': '45-Degree Incline Row', 'asset': 'assets/gifs/45-Degree-Incline-Row.gif'},
        {'name': 'Lat Pulldown', 'asset': 'assets/gifs/lat-pulldown.gif'},
        {'name': 'Pull Up', 'asset': 'assets/gifs/pull-up.gif'},
        {'name': 'Seated Cable Row', 'asset': 'assets/gifs/seated-cable-row.gif'},
        {'name': 'T-Bar Row', 'asset': 'assets/gifs/t-bar-row.gif'},
        {'name': 'Seated Back Extension', 'asset': 'assets/gifs/seated-back-extension.gif'},
        {'name': 'Unilateral Lat Stretch on the Wall', 'asset': 'assets/gifs/Unilateral-Lat-Stretch-on-the-Wall.gif'},
        {'name': 'Barbell Shrug', 'asset': 'assets/gifs/barbell-shrug.gif'},
        {'name': 'Dumbbell Shrug', 'asset': 'assets/gifs/Dumbbell-Shrug.gif'},
        {'name': 'Dumbbell Decline Shrug', 'asset': 'assets/gifs/Dumbbell-Decline-Shrug.gif'},
        {'name': 'Dumbbell Incline Shrug', 'asset': 'assets/gifs/Dumbbell-Incline-Shrug.gif'},
        {'name': 'Dumbbell Seated Gittleson Shrug', 'asset': 'assets/gifs/Dumbbell-Seated-Gittleson-Shrug.gif'},
        {'name': 'Behind The Back Barbell Shrug', 'asset': 'assets/gifs/Behind-The-Back-Barbell-Shrug-Reverse-Barbell-Shrug.gif'},
        {'name': 'Cable Shrug', 'asset': 'assets/gifs/Cable-Shrug.gif'},
        {'name': 'Lever Shrug', 'asset': 'assets/gifs/Lever-Shrug.gif'},
        {'name': 'Overhead Shrug', 'asset': 'assets/gifs/overhead-shrug.gif'},
      ],
    ),
    ExerciseCategoryInfo(
      name: 'Shoulders (Delts)',
      iconName: 'record_voice_over',
      muscleGroups: ['Anterior Delt', 'Lateral Delt', 'Rear Delt'],
      exercises: [
        {'name': 'Dumbbell Shoulder Press', 'asset': 'assets/gifs/dumbbell-shoulder-press.gif'},
        {'name': 'Arnold Press', 'asset': 'assets/gifs/arnold-press.gif'},
        {'name': 'Dumbbell Lateral Raise', 'asset': 'assets/gifs/dumbbell-lateral-raise.gif'},
        {'name': 'Barbell Upright Row', 'asset': 'assets/gifs/barbell-upright-row.gif'},
        {'name': 'Face Pull', 'asset': 'assets/gifs/face-pull.gif'},
        {'name': 'Rear Delt Fly', 'asset': 'assets/gifs/rear-delt-fly.gif'},
        {'name': 'Reverse One Arm Cable Flye', 'asset': 'assets/gifs/reverse one arm cable flye.gif'},
        {'name': 'Arm Scissors', 'asset': 'assets/gifs/Arm-Scissors.gif'},
      ],
    ),
    ExerciseCategoryInfo(
      name: 'Abs & Core',
      iconName: 'space_dashboard',
      muscleGroups: ['Rectus Abdominis', 'Obliques', 'Deep Core'],
      exercises: [
        {'name': 'Ab Wheel Rollout', 'asset': 'assets/gifs/ab-wheel-rollout.gif'},
        {'name': 'Bicycle Crunch', 'asset': 'assets/gifs/bicycle-crunch.gif'},
        {'name': 'Body Saw Plank', 'asset': 'assets/gifs/body-saw-plank.gif'},
        {'name': 'Hanging Leg Raises', 'asset': 'assets/gifs/hanging-leg-raise.gif'},
        {'name': 'Normal Hand Plank', 'asset': 'assets/gifs/normal hand plank.gif'},
        {'name': 'Side to Side Plank', 'asset': 'assets/gifs/side to side plank.gif'},
        {'name': 'Side Plank Hip Adduction', 'asset': 'assets/gifs/Side-Plank-Hip-Adduction-Copenhagen-adduction.gif'},
        {'name': 'Full Planche', 'asset': 'assets/gifs/Full-Planche.gif'},
        {'name': 'Bear Crawl', 'asset': 'assets/gifs/Bear-Crawl.gif'},
        {'name': 'Step Behind Rotational Med Ball Throw', 'asset': 'assets/gifs/Step-Behind-Rotational-Med-Ball-Throw.gif'},
      ],
    ),
    ExerciseCategoryInfo(
      name: 'Legs, Glutes & Calves',
      iconName: 'directions_run',
      muscleGroups: ['Quads', 'Hamstrings', 'Glutes', 'Calves'],
      exercises: [
        {'name': 'Barbell Squat', 'asset': 'assets/gifs/barbell-squat.gif'},
        {'name': 'Barbell Zercher Squats', 'asset': 'assets/gifs/barbell zercher squats.gif'},
        {'name': 'Smith Machine Squat', 'asset': 'assets/gifs/smith-machine-squat.gif'},
        {'name': 'Bodyweight Plie Squat', 'asset': 'assets/gifs/Bodyweight-Plie-Squat.gif'},
        {'name': 'Dumbbell Goblet Squat', 'asset': 'assets/gifs/Dumbbell-Goblet-Squat.gif'},
        {'name': 'Heel Elevated Goblet Squat', 'asset': 'assets/gifs/Heel-Elevated-Goblet-Squat.gif'},
        {'name': 'Dumbbell Cossack Squat', 'asset': 'assets/gifs/dumbbell-cossack-squat.gif'},
        {'name': 'Leg Extension', 'asset': 'assets/gifs/leg-extension.gif'},
        {'name': 'Leg Press', 'asset': 'assets/gifs/leg-press.gif'},
        {'name': 'Barbell Romanian Deadlift', 'asset': 'assets/gifs/barbell-romanian-deadlift.gif'},
        {'name': 'Dumbbell Deadlifts', 'asset': 'assets/gifs/dumbbell-deadlifts.gif'},
        {'name': 'Dumbbell Sumo Deadlift', 'asset': 'assets/gifs/dumbbell-sumo-deadlift.gif'},
        {'name': 'Dumbbell Good Morning', 'asset': 'assets/gifs/Dumbbell-Good-Morning.gif'},
        {'name': 'Dumbbell Jefferson Curl', 'asset': 'assets/gifs/Dumbbell-jefferson-curl.gif'},
        {'name': 'Leg Curl', 'asset': 'assets/gifs/leg-curl.gif'},
        {'name': 'Pendulum Lunge', 'asset': 'assets/gifs/pendulum-lunge.gif'},
        {'name': 'Curtsy Lunge', 'asset': 'assets/gifs/curtsy-lunge.gif'},
        {'name': 'Dumbbell Split Squat', 'asset': 'assets/gifs/dumbbell-split-squat.gif'},
        {'name': 'Hip Abduction Workout', 'asset': 'assets/gifs/hip abduction workout.gif'},
        {'name': 'Standing Calf Raise', 'asset': 'assets/gifs/standing-calf-raise.gif'},
        {'name': 'Seated Calf Raise', 'asset': 'assets/gifs/seated-calf-raise.gif'},
      ],
    ),
    ExerciseCategoryInfo(
      name: 'Neck & Mobility',
      iconName: 'self_improvement',
      muscleGroups: ['Flexion', 'Extension', 'Lateral Flexion', 'Stretches'],
      exercises: [
        {'name': 'Weighted Lying Neck Extension', 'asset': 'assets/gifs/Weighted-Lying-Neck-Extension.gif'},
        {'name': 'Weighted Lying Neck Flexion', 'asset': 'assets/gifs/Weighted-Lying-Neck-Flexion.gif'},
        {'name': 'Lying Weighted Lateral Neck Flexion', 'asset': 'assets/gifs/Lying-Weighted-Lateral-Neck-Flexion.gif'},
        {'name': 'Rotating Neck Stretch', 'asset': 'assets/gifs/Rotating-Neck-Stretch.gif'},
        {'name': 'Side Neck Stretch', 'asset': 'assets/gifs/Side-Neck-Stretch.gif'},
        {'name': 'Side Push Neck Stretch', 'asset': 'assets/gifs/Side-Push-Neck-Stretch.gif'},
        {'name': 'Forward Bend', 'asset': 'assets/gifs/forward-bend.gif'},
        {'name': 'Pvc Hip Hinge', 'asset': 'assets/gifs/Pvc-Hip-Hinge.gif'},
        {'name': 'Leg Swings Front to Back', 'asset': 'assets/gifs/Leg-Swings-Front-to-Back.gif'},
      ],
    ),
    ExerciseCategoryInfo(
      name: 'Cardio, HIIT & Functional',
      iconName: 'directions_run',
      muscleGroups: ['Cardiovascular', 'Explosive Power', 'Agility'],
      exercises: [
        {'name': '5-Dot Drills Agility Exercise', 'asset': 'assets/gifs/5-Dot-drills-agility-exercise.gif'},
        {'name': 'Burpee Long Jump', 'asset': 'assets/gifs/Burpee-Long-Jump.gif'},
        {'name': 'Navy Seal Burpee', 'asset': 'assets/gifs/Navy-Seal-Burpee.gif'},
        {'name': 'Depth Jump to Hurdle Hop', 'asset': 'assets/gifs/Depth-Jump-to-Hurdle-Hop.gif'},
        {'name': 'Clean and Jerk', 'asset': 'assets/gifs/clean-and-jerk.gif'},
        {'name': 'Plate Push', 'asset': 'assets/gifs/plate-push.gif'},
        {'name': 'Power Lunge', 'asset': 'assets/gifs/power-lunge.gif'},
        {'name': 'Shadow Boxing Workout', 'asset': 'assets/gifs/shadow-boxing-workout.gif'},
        {'name': 'Briskly Walking', 'asset': 'assets/gifs/Briskly-Walking.gif'},
        {'name': 'Walking', 'asset': 'assets/gifs/Walking.gif'},
        {'name': 'Riding Outdoor Bicycle', 'asset': 'assets/gifs/Riding-Outdoor-Bicycle.gif'},
      ],
    ),
  ];

  static String? assetForExerciseName(String name) {
    final clean = name.trim().toLowerCase();
    // Exact match first
    for (var cat in exerciseLibrary) {
      for (var ex in cat.exercises) {
        if (ex['name']!.toLowerCase() == clean) {
          return ex['asset'];
        }
      }
    }
    // Partial match fallback
    for (var cat in exerciseLibrary) {
      for (var ex in cat.exercises) {
        if (clean.contains(ex['name']!.toLowerCase())) {
          return ex['asset'];
        }
      }
    }
    return 'assets/gifs/push-up.gif';
  }

  /// Push Day (Chest, Shoulder & Triceps)
  static List<ExerciseLog> _pushDay() => [
    _ex('p1', 'Bench Press', 'Push', 8, 10, 'assets/gifs/barbell-bench-press.gif', sets: 3),
    _ex('p2', 'Incline Barbell Bench Press', 'Push', 8, 12, 'assets/gifs/Incline-Barbell-Bench-Press.gif', sets: 3),
    _ex('p3', 'Pec Deck Fly', 'Push', 12, 15, 'assets/gifs/pec-deck-fly.gif', sets: 3),
    _ex('p4', 'Dumbbell Shoulder Press', 'Push', 8, 10, 'assets/gifs/dumbbell-shoulder-press.gif', sets: 3),
    _ex('p5', 'Dumbbell Lateral Raise', 'Push', 10, 15, 'assets/gifs/dumbbell-lateral-raise.gif', sets: 3),
    _ex('p6', 'Triceps Pushdown', 'Push', 10, 15, 'assets/gifs/pushdown.gif', sets: 3),
  ];

  /// Pull Day (Back, Biceps & Rear Delts)
  static List<ExerciseLog> _pullDay() => [
    _ex('pu1', 'Barbell Bent Over Row', 'Pull', 8, 10, 'assets/gifs/barbell-bent-over-row.gif', sets: 3),
    _ex('pu2', 'Seated Cable Row', 'Pull', 10, 15, 'assets/gifs/seated-cable-row.gif', sets: 3),
    _ex('pu3', 'Lat Pulldown', 'Pull', 10, 15, 'assets/gifs/lat-pulldown.gif', sets: 3),
    _ex('pu4', 'Barbell Shrug', 'Pull', 12, 18, 'assets/gifs/barbell-shrug.gif', sets: 3),
    _ex('pu5', 'Barbell Curl', 'Pull', 8, 12, 'assets/gifs/barbell-curl.gif', sets: 3),
    _ex('pu6', 'Concentration Curl', 'Pull', 10, 15, 'assets/gifs/concentration-curl.gif', sets: 3),
  ];

  /// Leg Day (Quadriceps, Hamstrings, Glutes & Calves)
  static List<ExerciseLog> _legsDay() => [
    _ex('l1', 'Dumbbell Goblet Squat', 'Legs', 8, 12, 'assets/gifs/Dumbbell-Goblet-Squat.gif', sets: 3),
    _ex('l2', 'Dumbbell Deadlift', 'Legs', 8, 12, 'assets/gifs/dumbbell-deadlifts.gif', sets: 3),
    _ex('l3', 'Pendulum Lunge', 'Legs', 10, 15, 'assets/gifs/pendulum-lunge.gif', sets: 3),
    _ex('l4', 'Barbell Romanian Deadlift', 'Legs', 8, 12, 'assets/gifs/barbell-romanian-deadlift.gif', sets: 3),
    _ex('l5', 'Standing Calf Raise', 'Legs', 15, 20, 'assets/gifs/standing-calf-raise.gif', sets: 4),
  ];

  /// Core Day
  static List<ExerciseLog> _coreDay() => [
    _ex('c1', 'Ab Wheel Rollout', 'Core', 10, 15, 'assets/gifs/ab-wheel-rollout.gif', sets: 3),
    _ex('c2', 'Body Saw Plank', 'Core', 30, 60, 'assets/gifs/body-saw-plank.gif', sets: 3),
    _ex('c3', 'Normal Hand Plank', 'Core', 30, 60, 'assets/gifs/normal hand plank.gif', sets: 3),
    _ex('c4', 'Bicycle Crunch', 'Core', 20, 30, 'assets/gifs/bicycle-crunch.gif', sets: 3),
  ];

  /// Forearms Section
  static List<ExerciseLog> _forearmsDay() => [
    _ex('f1', 'Dumbbell Wrist Curl', 'Forearms', 12, 20, 'assets/gifs/Dumbbell-Wrist-Curl.gif', sets: 3),
    _ex('f2', 'Barbell Reverse Wrist Curl', 'Forearms', 12, 20, 'assets/gifs/Barbell-Reverse-Wrist-Curl.gif', sets: 3),
    _ex('f3', 'Wrist Roller', 'Forearms', 30, 60, 'assets/gifs/wrist-roller.gif', sets: 3),
  ];

  /// Female Splits (Glutes, Hips, Tone, Core & Cardio)
  static List<ExerciseLog> _femaleGlutesLegs() => [
    _ex('fg1', 'Barbell Romanian Deadlift', 'Glutes & Legs', 10, 15, 'assets/gifs/barbell-romanian-deadlift.gif', sets: 4),
    _ex('fg2', 'Bodyweight Plie Squat', 'Glutes & Legs', 12, 18, 'assets/gifs/Bodyweight-Plie-Squat.gif', sets: 3),
    _ex('fg3', 'Dumbbell Goblet Squat', 'Glutes & Legs', 10, 15, 'assets/gifs/Dumbbell-Goblet-Squat.gif', sets: 3),
    _ex('fg4', 'Curtsy Lunge', 'Glutes & Legs', 12, 16, 'assets/gifs/curtsy-lunge.gif', sets: 3),
    _ex('fg5', 'Single Leg Calf Raise', 'Glutes & Legs', 15, 20, 'assets/gifs/Single-Leg-Calf-Raises.gif', sets: 3),
  ];

  static List<ExerciseLog> _femaleUpperTone() => [
    _ex('fu1', 'Lat Pulldown', 'Upper Body & Tone', 10, 15, 'assets/gifs/lat-pulldown.gif', sets: 3),
    _ex('fu2', 'Standing Dumbbell Shoulder Press', 'Upper Body & Tone', 10, 14, 'assets/gifs/dumbbell-shoulder-press.gif', sets: 3),
    _ex('fu3', 'Dumbbell Fly', 'Upper Body & Tone', 12, 16, 'assets/gifs/Dumbbell-Fly.gif', sets: 3),
  ];

  static List<ExerciseLog> _femaleCoreSculpt() => [
    _ex('fc1', 'Normal Hand Plank', 'Core Sculpt', 30, 60, 'assets/gifs/normal hand plank.gif', sets: 3),
    _ex('fc2', 'Side Plank Hip Adduction', 'Core Sculpt', 30, 45, 'assets/gifs/Side-Plank-Hip-Adduction-Copenhagen-adduction.gif', sets: 3),
    _ex('fc3', 'Bear Crawl', 'Core Sculpt', 30, 45, 'assets/gifs/Bear-Crawl.gif', sets: 3),
  ];

  static List<ExerciseLog> _femaleHiitCardio() => [
    _ex('fh1', 'Burpee Long Jump', 'HIIT & Cardio', 10, 15, 'assets/gifs/Burpee-Long-Jump.gif', sets: 4),
    _ex('fh2', 'Power Lunge', 'HIIT & Cardio', 15, 20, 'assets/gifs/power-lunge.gif', sets: 4),
    _ex('fh3', 'Shadow Boxing', 'HIIT & Cardio', 30, 60, 'assets/gifs/shadow-boxing-workout.gif', sets: 4),
  ];

  static ExerciseLog _ex(String id, String name, String category, int min, int max, String assetPath, {int sets = 3}) => ExerciseLog(
    exerciseId: id, name: name, category: category, sets: [],
    targetMinReps: min, targetMaxReps: max, incrementWeight: 2.5,
    imagePath: assetPath,
    targetSets: sets,
  );
}
