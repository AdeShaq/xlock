class ReadingSession {
  final String dateString;
  final int minutes;
  final int pages;
  final String? bookTitle;
  final String? reflection;

  ReadingSession({
    required this.dateString,
    required this.minutes,
    required this.pages,
    this.bookTitle,
    this.reflection,
  });

  Map<String, dynamic> toJson() => {
        'dateString': dateString,
        'minutes': minutes,
        'pages': pages,
        'bookTitle': bookTitle,
        'reflection': reflection,
      };

  factory ReadingSession.fromJson(Map<String, dynamic> json) => ReadingSession(
        dateString: json['dateString'] ?? '',
        minutes: json['minutes'] ?? 0,
        pages: json['pages'] ?? 0,
        bookTitle: json['bookTitle'],
        reflection: json['reflection'],
      );
}

class BookTracker {
  String? title;
  int totalPages;
  int totalPagesRead;
  int currentTargetMinutes;
  int todayMinutesRead;
  int todayPagesRead;
  bool isCompletedToday;
  String? lastReadDate;
  int consecutiveDaysCompleted;
  List<ReadingSession> sessions;

  BookTracker({
    this.title,
    this.totalPages = 0,
    this.totalPagesRead = 0,
    this.currentTargetMinutes = 30,
    this.todayMinutesRead = 0,
    this.todayPagesRead = 0,
    this.isCompletedToday = false,
    this.lastReadDate,
    this.consecutiveDaysCompleted = 0,
    List<ReadingSession>? sessions,
  }) : sessions = sessions ?? [];

  Map<String, dynamic> toJson() => {
        'title': title,
        'totalPages': totalPages,
        'totalPagesRead': totalPagesRead,
        'currentTargetMinutes': currentTargetMinutes,
        'todayMinutesRead': todayMinutesRead,
        'todayPagesRead': todayPagesRead,
        'isCompletedToday': isCompletedToday,
        'lastReadDate': lastReadDate,
        'consecutiveDaysCompleted': consecutiveDaysCompleted,
        'sessions': sessions.map((s) => s.toJson()).toList(),
      };

  factory BookTracker.fromJson(Map<String, dynamic> json) {
    return BookTracker(
      title: json['title'],
      totalPages: json['totalPages'] ?? 0,
      totalPagesRead: json['totalPagesRead'] ?? 0,
      currentTargetMinutes: json['currentTargetMinutes'] ?? 30,
      todayMinutesRead: json['todayMinutesRead'] ?? 0,
      todayPagesRead: json['todayPagesRead'] ?? 0,
      isCompletedToday: json['isCompletedToday'] ?? false,
      lastReadDate: json['lastReadDate'],
      consecutiveDaysCompleted: json['consecutiveDaysCompleted'] ?? 0,
      sessions: json['sessions'] != null
          ? (json['sessions'] as List).map((e) => ReadingSession.fromJson(Map<String, dynamic>.from(e))).toList()
          : [],
    );
  }

  void progressTarget() {
    if (currentTargetMinutes < 60) {
      currentTargetMinutes += 5;
      if (currentTargetMinutes > 60) currentTargetMinutes = 60;
    }
  }

  void resetForNewDay() {
    todayMinutesRead = 0;
    todayPagesRead = 0;
    isCompletedToday = false;
  }

  double get pagesProgress =>
      totalPages > 0 ? (totalPagesRead / totalPages).clamp(0.0, 1.0) : 0.0;

  String get suggestion {
    if (title == null || title!.isEmpty) {
      return 'Set your current book title and total pages to start tracking.';
    }
    if (isCompletedToday) {
      if (currentTargetMinutes < 60) {
        return 'Great session! Your daily target will increase by 5 mins once you hit $currentTargetMinutes consistently.';
      }
      return 'Elite reader — 60 min daily target maintained. Keep stacking pages.';
    }
    final remaining = currentTargetMinutes - todayMinutesRead;
    if (remaining <= 10) {
      return 'Almost there — $remaining minutes left to hit today\'s ${currentTargetMinutes}min goal.';
    }
    if (totalPages > 0) {
      final pagesLeft = totalPages - totalPagesRead;
      return '$pagesLeft pages left in "$title". Aim for ${(pagesLeft / 7).ceil()} pages today.';
    }
    return 'Read for at least $currentTargetMinutes minutes today. Learning compounds daily.';
  }
}

class CompletedBook {
  final String title;
  final String dateCompleted;
  final int totalPagesRead;
  final int targetMinutes;
  final List<ReadingSession> sessions;

  CompletedBook({
    required this.title,
    required this.dateCompleted,
    required this.totalPagesRead,
    required this.targetMinutes,
    List<ReadingSession>? sessions,
  }) : sessions = sessions ?? [];

  Map<String, dynamic> toJson() => {
        'title': title,
        'dateCompleted': dateCompleted,
        'totalPagesRead': totalPagesRead,
        'targetMinutes': targetMinutes,
        'sessions': sessions.map((s) => s.toJson()).toList(),
      };

  factory CompletedBook.fromJson(Map<String, dynamic> json) => CompletedBook(
        title: json['title'] ?? '',
        dateCompleted: json['dateCompleted'] ?? '',
        totalPagesRead: json['totalPagesRead'] ?? 0,
        targetMinutes: json['targetMinutes'] ?? 30,
        sessions: json['sessions'] != null
            ? (json['sessions'] as List)
                .map((e) => ReadingSession.fromJson(Map<String, dynamic>.from(e)))
                .toList()
            : [],
      );
}
