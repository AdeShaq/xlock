class MilestoneBadge {
  final String id;
  final int dayRequired;
  final String assetPath;
  final String _maleName;
  final String _femaleName;
  final String _maleQuote;
  final String _femaleQuote;

  const MilestoneBadge({
    required this.id,
    required this.dayRequired,
    required this.assetPath,
    required String maleName,
    required String femaleName,
    required String maleQuote,
    required String femaleQuote,
  })  : _maleName = maleName,
        _femaleName = femaleName,
        _maleQuote = maleQuote,
        _femaleQuote = femaleQuote;

  String getName(String gender) => gender == 'Female' ? _femaleName : _maleName;

  String getQuote(String gender, String userName) {
    final quoteTemplate = gender == 'Female' ? _femaleQuote : _maleQuote;
    return quoteTemplate.replaceAll('{name}', userName);
  }

  bool isUnlocked(int currentStreak) => currentStreak >= dayRequired;
}

class MilestoneEngine {
  static List<MilestoneBadge> getAllMilestones() => [
        MilestoneBadge(
          id: 'day_1',
          dayRequired: 1,
          assetPath: 'assets/images/badges/badge_day1.jpg',
          maleName: 'The Awakening Spark',
          femaleName: 'The Awakening Spark',
          maleQuote: 'Every empire is built on the foundation of a single, undeniable choice. {name}, you have stepped out of the shadows and taken that first breath of discipline. The journey of a thousand miles begins with this solitary step.',
          femaleQuote: 'Every empire is built on the foundation of a single, undeniable choice. {name}, you have stepped out of the shadows and taken that first breath of discipline. The journey of a thousand miles begins with this solitary step.',
        ),
        MilestoneBadge(
          id: 'day_3',
          dayRequired: 3,
          assetPath: 'assets/images/badges/badge_day3.jpg',
          maleName: 'Momentum Architect',
          femaleName: 'Momentum Architect',
          maleQuote: 'Three days in, and the embers are catching fire. The initial resistance is fading, replaced by the rhythm of consistency. {name}, guard this flame fiercely; momentum is a fragile, yet unstoppable force.',
          femaleQuote: 'Three days in, and the embers are catching fire. The initial resistance is fading, replaced by the rhythm of consistency. {name}, guard this flame fiercely; momentum is a fragile, yet unstoppable force.',
        ),
        MilestoneBadge(
          id: 'day_7',
          dayRequired: 7,
          assetPath: 'assets/images/badges/badge_day7.jpg',
          maleName: 'The Iron Will',
          femaleName: 'The Radiant Warrior',
          maleQuote: 'A full week locked in. While the masses faltered, you held the line. {name}, you have proven that your words are bound in iron. This is the first true testament to your unwavering resolve.',
          femaleQuote: 'A full week locked in. While the masses faltered, you held the line. {name}, you have proven that your words are bound in iron. This is the first true testament to your unwavering resolve.',
        ),
        MilestoneBadge(
          id: 'day_14',
          dayRequired: 14,
          assetPath: 'assets/images/badges/badge_day14.jpg',
          maleName: 'Forged in the Crucible',
          femaleName: 'Diamond in the Making',
          maleQuote: 'Two weeks of relentless discipline. {name}, this is no longer the fleeting motivation of a beginner—this is the deliberate forging of character. You are melting away weakness day by day.',
          femaleQuote: 'Two weeks of relentless discipline. {name}, this is no longer the fleeting motivation of a beginner—this is the deliberate forging of character. You are melting away weakness day by day.',
        ),
        MilestoneBadge(
          id: 'day_21',
          dayRequired: 21,
          assetPath: 'assets/images/badges/badge_day21.jpg',
          maleName: 'The Habit Forger',
          femaleName: 'The Habit Architect',
          maleQuote: '21 days marks the death of the old self. Science dictates it, but your sweat proves it. {name}, you have successfully rewired your mind. The discipline is no longer a burden; it is your second nature.',
          femaleQuote: '21 days marks the death of the old self. Science dictates it, but your sweat proves it. {name}, you have successfully rewired your mind. The discipline is no longer a burden; it is your second nature.',
        ),
        MilestoneBadge(
          id: 'day_30',
          dayRequired: 30,
          assetPath: 'assets/images/badges/badge_day30.jpg',
          maleName: 'Phoenix Ascendant',
          femaleName: 'Phoenix Ascendant',
          maleQuote: 'One full month of absolute sovereignty over your impulses. {name}, you have risen from the ashes of your past limitations. You have proven that this isn\'t a temporary phase—it is your new permanent reality.',
          femaleQuote: 'One full month of absolute sovereignty over your impulses. {name}, you have risen from the ashes of your past limitations. You have proven that this isn\'t a temporary phase—it is your new permanent reality.',
        ),
        MilestoneBadge(
          id: 'day_45',
          dayRequired: 45,
          assetPath: 'assets/images/badges/badge_day45.jpg',
          maleName: 'The Lone Wolf',
          femaleName: 'The She-Wolf',
          maleQuote: '45 days of solitary, relentless execution. The crowds have thinned, the excuses have died. {name}, you now walk a path few have the courage to tread. The pack could not keep up with your stride.',
          femaleQuote: '45 days of solitary, relentless execution. The crowds have thinned, the excuses have died. {name}, you now walk a path few have the courage to tread. The pack could not keep up with your stride.',
        ),
        MilestoneBadge(
          id: 'day_60',
          dayRequired: 60,
          assetPath: 'assets/images/badges/badge_day60.jpg',
          maleName: 'Spartan Elite',
          femaleName: 'Athena\'s Shield',
          maleQuote: 'Two months. You have entered a tier of existence most people only whisper about in admiration. {name}, your mind and body are now synchronized weapons of unparalleled focus and endurance.',
          femaleQuote: 'Two months. You have entered a tier of existence most people only whisper about in admiration. {name}, your mind and body are now synchronized weapons of unparalleled focus and endurance.',
        ),
        MilestoneBadge(
          id: 'day_90',
          dayRequired: 90,
          assetPath: 'assets/images/badges/badge_day90.jpg',
          maleName: 'The Dragon Slayer',
          femaleName: 'The Storm Breaker',
          maleQuote: 'A quarter of a year unbroken. The internal demons of doubt and lethargy have been entirely vanquished. {name}, you are operating at a frequency that commands universal respect. You are the master of your domain.',
          femaleQuote: 'A quarter of a year unbroken. The internal demons of doubt and lethargy have been entirely vanquished. {name}, you are operating at a frequency that commands universal respect. You are the master of your domain.',
        ),
        MilestoneBadge(
          id: 'day_120',
          dayRequired: 120,
          assetPath: 'assets/images/badges/badge_day120.jpg',
          maleName: 'The Immortal Mind',
          femaleName: 'The Immortal Spirit',
          maleQuote: '120 days of unbroken resolve. At this altitude, motivation is obsolete. {name}, discipline is no longer an action you perform—it is the very essence of who you are. You have achieved mental immortality.',
          femaleQuote: '120 days of unbroken resolve. At this altitude, motivation is obsolete. {name}, discipline is no longer an action you perform—it is the very essence of who you are. You have achieved mental immortality.',
        ),
        MilestoneBadge(
          id: 'day_180',
          dayRequired: 180,
          assetPath: 'assets/images/badges/badge_day180.jpg',
          maleName: 'Sovereign King',
          femaleName: 'Sovereign Queen',
          maleQuote: 'Half a year locked in the vault of self-improvement. {name}, you have constructed a kingdom of unbreakable habits. You sit upon the throne of your own potential, ruling over your destiny with an iron fist and a clear vision.',
          femaleQuote: 'Half a year locked in the vault of self-improvement. {name}, you have constructed a kingdom of unbreakable habits. You sit upon the throne of your own potential, ruling over your destiny with an iron fist and a clear vision.',
        ),
        MilestoneBadge(
          id: 'day_200',
          dayRequired: 200,
          assetPath: 'assets/images/badges/badge_day200.jpg',
          maleName: 'Titan Conqueror',
          femaleName: 'Titan Conqueror',
          maleQuote: '200 days of relentless, awe-inspiring focus. {name}, your iron discipline stands tall like a monolith against the winds of mediocrity. You have transcended human limitations to walk among the titans.',
          femaleQuote: '200 days of relentless, awe-inspiring focus. {name}, your iron discipline stands tall like a monolith against the winds of mediocrity. You have transcended human limitations to walk among the titans.',
        ),
        MilestoneBadge(
          id: 'day_250',
          dayRequired: 250,
          assetPath: 'assets/images/badges/badge_day250.jpg',
          maleName: 'The Unstoppable Force',
          femaleName: 'The Unstoppable Force',
          maleQuote: '250 days. Momentum has solidified into an immovable, unbreakable pillar of sheer strength. {name}, you are a force of nature—a storm of progress that cannot be reasoned with, only witnessed in awe.',
          femaleQuote: '250 days. Momentum has solidified into an immovable, unbreakable pillar of sheer strength. {name}, you are a force of nature—a storm of progress that cannot be reasoned with, only witnessed in awe.',
        ),
        MilestoneBadge(
          id: 'day_300',
          dayRequired: 300,
          assetPath: 'assets/images/badges/badge_day300.jpg',
          maleName: 'Master of Destiny',
          femaleName: 'Master of Destiny',
          maleQuote: '300 days of total, uncompromising sovereignty. {name}, you stand on the precipice of an entire year of victory. You have taken the pen from the hands of fate and written your own glorious destiny.',
          femaleQuote: '300 days of total, uncompromising sovereignty. {name}, you stand on the precipice of an entire year of victory. You have taken the pen from the hands of fate and written your own glorious destiny.',
        ),
        MilestoneBadge(
          id: 'day_365',
          dayRequired: 365,
          assetPath: 'assets/images/badges/badge_day365.jpg',
          maleName: 'The Living Legend',
          femaleName: 'The Living Legend',
          maleQuote: 'One full year. 365 days of unyielding, unbreakable, unshakeable discipline. {name}, you are living proof that greatness is not born; it is chosen, every single day. You are no longer just participating—you are legendary.',
          femaleQuote: 'One full year. 365 days of unyielding, unbreakable, unshakeable discipline. {name}, you are living proof that greatness is not born; it is chosen, every single day. You are no longer just participating—you are legendary.',
        ),
      ];

  static List<MilestoneBadge> getUnlockedBadges(int streak) {
    return getAllMilestones().where((b) => b.isUnlocked(streak)).toList();
  }

  static List<MilestoneBadge> getLockedBadges(int streak) {
    return getAllMilestones().where((b) => !b.isUnlocked(streak)).toList();
  }

  static MilestoneBadge? getLatestUnlocked(int streak) {
    final unlocked = getUnlockedBadges(streak);
    if (unlocked.isEmpty) return null;
    return unlocked.last;
  }
}
