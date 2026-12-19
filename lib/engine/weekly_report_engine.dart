import '../data/app_repository.dart';
import '../models/weekly_report.dart';

class WeeklyReportEngine {
  static WeeklyReport generateReport(AppRepository repo, {DateTime? weekEndDate}) {
    final endDate = weekEndDate ?? DateTime.now();
    final startDate = endDate.subtract(const Duration(days: 7));
    
    final logs = repo.dailyHistory.where((log) {
      try {
        final logDate = DateTime.parse(log.dateString);
        return logDate.isAfter(startDate.subtract(const Duration(days: 1))) && 
               logDate.isBefore(endDate.add(const Duration(days: 1)));
      } catch (e) {
        return false;
      }
    }).toList();

    logs.sort((a, b) => a.dateString.compareTo(b.dateString));
    final weekLogs = logs.length > 7 ? logs.sublist(logs.length - 7) : logs;
    
    int totalMental = 0;
    int totalSpiritual = 0;
    int totalPhysical = 0;
    int totalWaterBottles = 0;
    int totalWorkouts = 0;
    int totalSpiritualLogs = 0;
    int totalCompletedPillars = 0;

    for (var log in weekLogs) {
      if (log.mentalCheckIn) totalMental++;
      if (log.spiritualCheckIn) {
        totalSpiritual++;
        totalSpiritualLogs++;
      }
      if (log.physicalCheckIn || log.pushupReps > 0 || log.handGripReps > 0) {
        totalPhysical++;
        if (log.pushupReps > 0 || log.handGripReps > 0) {
          totalWorkouts++;
        }
      }
      
      totalWaterBottles += log.waterCount;
      totalCompletedPillars += (log.mentalCheckIn ? 1 : 0) + (log.spiritualCheckIn ? 1 : 0) + (log.physicalCheckIn ? 1 : 0);
    }

    final int daysCount = weekLogs.isEmpty ? 1 : weekLogs.length;
    final double maxPossible = daysCount.toDouble();

    final Map<String, double> rates = {};
    double totalRateSum = 0;
    int ratedPillars = 0;

    if (repo.isPillarEnabled('focus')) {
      final rate = (totalMental / maxPossible).clamp(0.0, 1.0);
      rates['Focus'] = rate;
      totalRateSum += rate;
      ratedPillars++;
    }
    if (repo.isPillarEnabled('faith')) {
      final rate = (totalSpiritual / maxPossible).clamp(0.0, 1.0);
      rates['Faith'] = rate;
      totalRateSum += rate;
      ratedPillars++;
    }
    if (repo.isPillarEnabled('body')) {
      final rate = (totalPhysical / maxPossible).clamp(0.0, 1.0);
      rates['Body'] = rate;
      totalRateSum += rate;
      ratedPillars++;
    }
    if (repo.isPillarEnabled('recovery')) {
      final cleanDays = repo.recoveryHistory.take(7).where((r) => r.isCleanDay).length;
      final rate = (cleanDays / 7.0).clamp(0.0, 1.0);
      rates['Recovery'] = rate;
      totalRateSum += rate;
      ratedPillars++;
    }

    final double overallScore = ratedPillars > 0 ? (totalRateSum / ratedPillars) : 0.85;

    String grade;
    if (overallScore >= 0.88) {
      grade = 'A';
    } else if (overallScore >= 0.72) {
      grade = 'B';
    } else if (overallScore >= 0.55) {
      grade = 'C';
    } else if (overallScore >= 0.4) {
      grade = 'D';
    } else {
      grade = 'F';
    }

    final String name = repo.profile.firstName.isNotEmpty 
        ? repo.profile.firstName 
        : (repo.profile.name.isNotEmpty ? repo.profile.name : 'Warrior');

    String verdict;
    switch (grade) {
      case 'A':
        verdict = "$name, exceptional discipline this week. You executed across your active pillars with consistency. Keep this standard uncompromising.";
        break;
      case 'B':
        verdict = "Solid discipline, $name. You held your baseline well, but there are leaks to plug. Tighten up the lapses.";
        break;
      case 'C':
        verdict = "$name, this week was mediocre. You did just enough to stay afloat. Decide whether you want real transformation or comfortable excuses.";
        break;
      case 'D':
        verdict = "Below standard, $name. You let your routine slip across multiple active pillars. Reset your mindset today.";
        break;
      case 'F':
      default:
        verdict = "$name, zero excuses — this week collapsed. Recommit to your daily anchors starting right now.";
        break;
    }

    List<String> strengths = [];
    List<String> weaknesses = [];

    rates.forEach((key, rate) {
      if (rate >= 0.7) {
        strengths.add(key);
      } else if (rate < 0.5) {
        weaknesses.add(key);
      }
    });

    final double waterAvg = totalWaterBottles / daysCount;

    return WeeklyReport(
      weekStartDate: startDate.toIso8601String(),
      weekEndDate: endDate.toIso8601String(),
      generatedDate: DateTime.now().toIso8601String(),
      overallGrade: grade,
      overallScore: overallScore,
      pillarScores: rates,
      streakAtEnd: repo.currentStreak,
      streakDelta: 0, 
      avgWaterIntake: waterAvg,
      workoutCount: totalWorkouts,
      focusSessionCount: totalMental,
      spiritualLogCount: totalSpiritualLogs,
      coachVerdict: verdict,
      strengths: strengths,
      weaknesses: weaknesses,
    );
  }

  static bool shouldGenerateReport(AppRepository repo) {
    if (repo.weeklyReports.isEmpty) return true;
    try {
      final latest = repo.weeklyReports.first;
      final lastDate = DateTime.parse(latest.generatedDate);
      return DateTime.now().difference(lastDate).inDays >= 7;
    } catch (_) {
      return false;
    }
  }
}
