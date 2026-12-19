import '../data/app_repository.dart';

class AchievementBadge {
  final String id;
  final String title;
  final String description;
  final String icon; // Emoji or Icon key
  final bool isUnlocked;

  AchievementBadge({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.isUnlocked,
  });
}

class UserGamificationStats {
  final int totalXp;
  final int level;
  final String levelTitle;
  final double nextLevelProgress; // 0.0 to 1.0
  final List<AchievementBadge> badges;

  UserGamificationStats({
    required this.totalXp,
    required this.level,
    required this.levelTitle,
    required this.nextLevelProgress,
    required this.badges,
  });
}

class GamificationEngine {
  static UserGamificationStats calculateStats(AppRepository repo) {
    int xp = 0;

    // 1. Streak XP (50 XP per streak day)
    xp += repo.currentStreak * 50;

    // 2. Daily Log Activity XP
    for (final log in repo.dailyHistory) {
      if (log.morningRoutineLogged) xp += 40;
      if (log.mentalCheckIn) xp += 30;
      if (log.spiritualCheckIn) xp += 30;
      if (log.physicalCheckIn) xp += 30;
      if (log.workCheckIn) xp += 30;
      xp += (log.waterBottles + log.waterSachets) * 5;
      xp += log.pushupReps + log.handGripReps + log.dumbbellReps + log.squatReps + log.absReps;
      xp += log.meals.length * 10;
      xp += log.pomodoroLogs.length * 25;
    }

    // 3. Learning Skill XP (100 XP per +1% increment)
    for (final skill in repo.learningSkills) {
      xp += ((skill.progressPercent * 100) as num).toInt();
    }

    // 4. Job Applications XP (50 XP per app)
    xp += repo.jobApplications.length * 50;

    // Calculate Level (Every 500 XP = 1 Level)
    int level = (xp ~/ 500) + 1;
    int xpInCurrentLevel = xp % 500;
    double progress = xpInCurrentLevel / 500.0;

    String title;
    if (level < 3) title = 'Novice Lock-In';
    else if (level < 5) title = 'Consistent Builder';
    else if (level < 10) title = 'Locked-In Master';
    else if (level < 20) title = 'Arena Commander';
    else title = 'Unstoppable Titan';

    // Calculate Badges
    final badges = [
      AchievementBadge(
        id: 'first_streak',
        title: '3-Day Momentum',
        description: 'Maintain a 3-day active streak',
        icon: '🔥',
        isUnlocked: repo.currentStreak >= 3,
      ),
      AchievementBadge(
        id: 'week_streak',
        title: '7-Day Titan',
        description: 'Reach a 7-day uninterrupted streak',
        icon: '⚡',
        isUnlocked: repo.currentStreak >= 7,
      ),
      AchievementBadge(
        id: 'pushup_100',
        title: 'Century Club',
        description: 'Log 100+ pushups in a single day',
        icon: '💪',
        isUnlocked: repo.todayLog.pushupReps >= 100,
      ),
      AchievementBadge(
        id: 'skill_advanced',
        title: 'Skill Advanced',
        description: 'Reach 100%+ (ADVANCED) in any skill',
        icon: '🎓',
        isUnlocked: repo.learningSkills.any((s) => s.progressPercent >= 100),
      ),
      AchievementBadge(
        id: 'lockin_champion',
        title: 'Pillar Master',
        description: 'Complete all 5 daily pillars in a single day',
        icon: '👑',
        isUnlocked: repo.todayLog.completedPillarsCount == 5,
      ),
    ];

    return UserGamificationStats(
      totalXp: xp,
      level: level,
      levelTitle: title,
      nextLevelProgress: progress,
      badges: badges,
    );
  }
}

