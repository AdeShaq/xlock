import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../theme/app_theme.dart';
import '../data/app_repository.dart';
import '../models/weekly_report.dart';
import '../engine/weekly_report_engine.dart';

class WeeklyReportsScreen extends StatefulWidget {
  final AppRepository repository;

  const WeeklyReportsScreen({Key? key, required this.repository}) : super(key: key);

  @override
  State<WeeklyReportsScreen> createState() => _WeeklyReportsScreenState();
}

class _WeeklyReportsScreenState extends State<WeeklyReportsScreen> {
  @override
  void initState() {
    super.initState();
    _deduplicateReports();
    widget.repository.markWeeklyReportsViewed();
    // Auto-generate report if needed (once per 7 days)
    if (WeeklyReportEngine.shouldGenerateReport(widget.repository)) {
      final report = WeeklyReportEngine.generateReport(widget.repository);
      widget.repository.addWeeklyReport(report);
    }
  }

  void _deduplicateReports() {
    final Map<String, WeeklyReport> uniqueMap = {};
    for (final report in widget.repository.weeklyReports) {
      final key = report.weekStartDate.length >= 10 
          ? report.weekStartDate.substring(0, 10) 
          : report.weekStartDate;
      uniqueMap.putIfAbsent(key, () => report);
    }
    if (uniqueMap.length != widget.repository.weeklyReports.length) {
      widget.repository.weeklyReports = uniqueMap.values.toList();
      widget.repository.saveAll();
    }
  }

  @override
  Widget build(BuildContext context) {
    final reports = List<WeeklyReport>.from(widget.repository.weeklyReports)
      ..sort((a, b) => b.generatedDate.compareTo(a.generatedDate));

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.analytics_outlined, color: Colors.white, size: 24),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('WEEKLY REPORTS', style: AppTypography.mono(size: 11, color: AppColors.ember).copyWith(letterSpacing: 1.5, fontWeight: FontWeight.w700)),
                          Text('Performance Analysis', style: AppTypography.displayBold(size: 22)),
                        ],
                      ),
                    ],
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, color: AppColors.textPrimary),
                    style: IconButton.styleFrom(backgroundColor: AppColors.surfaceElevated),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    final report = WeeklyReportEngine.generateReport(widget.repository);
                    widget.repository.addWeeklyReport(report);
                    widget.repository.markWeeklyReportsViewed();
                    setState(() {});
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Generated fresh weekly consistency report.')),
                    );
                  },
                  icon: const Icon(Icons.flash_on, color: Colors.black, size: 18),
                  label: Text('GENERATE THIS WEEK\'S REPORT NOW', style: AppTypography.title(size: 12, color: Colors.black)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Reports List
            Expanded(
              child: reports.isEmpty
                  ? _buildEmptyState()
                  : ListView.builder(
                      padding: EdgeInsets.symmetric(horizontal: 20),
                      itemCount: reports.length,
                      itemBuilder: (context, index) {
                        return _ReportCard(report: reports[index], index: index);
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.bar_chart, size: 64, color: AppColors.textMuted.withOpacity(0.3)),
            SizedBox(height: 16),
            Text('No Reports Yet', style: AppTypography.title(size: 18, color: AppColors.textMuted)),
            SizedBox(height: 8),
            Text(
              'Weekly reports are generated automatically after 7 days of activity. Keep logging your pillars!',
              style: AppTypography.body(size: 13, color: AppColors.textMuted),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _ReportCard extends StatefulWidget {
  final WeeklyReport report;
  final int index;

  const _ReportCard({required this.report, required this.index});

  @override
  State<_ReportCard> createState() => _ReportCardState();
}

class _ReportCardState extends State<_ReportCard> {
  bool _expanded = false;

  Color _gradeColor(String grade) {
    switch (grade) {
      case 'A': return const Color(0xFF00E676);
      case 'B': return AppColors.work;
      case 'C': return const Color(0xFFFFD600);
      case 'D': return const Color(0xFFFF9100);
      case 'F': return AppColors.recoveryRed;
      default: return AppColors.textMuted;
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.report;
    final gradeColor = _gradeColor(r.overallGrade);

    return Container(
      margin: EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: gradeColor.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          // Summary header
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Row(
                children: [
                  // Grade badge
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: gradeColor.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: gradeColor.withOpacity(0.4), width: 2),
                    ),
                    child: Center(
                      child: Text(
                        r.overallGrade,
                        style: TextStyle(
                          color: gradeColor,
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          fontFamily: 'monospace',
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Week of ${_formatDate(r.weekStartDate)}',
                          style: AppTypography.title(size: 14),
                        ),
                        SizedBox(height: 2),
                        Text(
                          '${_formatDate(r.weekStartDate)} → ${_formatDate(r.weekEndDate)}',
                          style: AppTypography.mono(size: 10, color: AppColors.textMuted),
                        ),
                        SizedBox(height: 4),
                        Row(
                          children: [
                            _MiniStat(icon: Icons.local_fire_department, value: '${r.streakAtEnd}', label: 'streak'),
                            SizedBox(width: 12),
                            _MiniStat(icon: Icons.fitness_center, value: '${r.workoutCount}', label: 'workouts'),
                            SizedBox(width: 12),
                            _MiniStat(icon: Icons.timer, value: '${r.focusSessionCount}', label: 'focus'),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    _expanded ? Icons.expand_less : Icons.expand_more,
                    color: AppColors.textMuted,
                  ),
                ],
              ),
            ),
          ),

          // Expanded detail
          if (_expanded) ...[
            const Divider(height: 1, color: AppColors.surfaceElevated),
            Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Pillar breakdown
                  Text('PILLAR BREAKDOWN', style: AppTypography.mono(size: 10, color: AppColors.textMuted).copyWith(fontWeight: FontWeight.w700, letterSpacing: 1.2)),
                  SizedBox(height: 10),
                  ...r.pillarScores.entries.map((e) => _PillarBar(
                    name: _pillarDisplayName(e.key),
                    score: e.value,
                    color: _pillarColor(e.key),
                  )),

                  SizedBox(height: 16),

                  // Stats row
                  Row(
                    children: [
                      _StatChip(label: 'Avg Water', value: '${r.avgWaterIntake.toStringAsFixed(1)} btl/day', color: AppColors.physical),
                      SizedBox(width: 8),
                      _StatChip(label: 'Spiritual Logs', value: '${r.spiritualLogCount}/7', color: AppColors.spiritual),
                      SizedBox(width: 8),
                      _StatChip(label: 'Streak Δ', value: r.streakDelta >= 0 ? '+${r.streakDelta}' : '${r.streakDelta}', color: r.streakDelta >= 0 ? const Color(0xFF00E676) : AppColors.recoveryRed),
                    ],
                  ),

                  SizedBox(height: 16),

                  // Strengths
                  if (r.strengths.isNotEmpty) ...[
                    Text('💪 STRENGTHS', style: AppTypography.mono(size: 10, color: const Color(0xFF00E676)).copyWith(fontWeight: FontWeight.w700)),
                    SizedBox(height: 4),
                    ...r.strengths.map((s) => Padding(
                      padding: EdgeInsets.only(bottom: 2),
                      child: Row(
                        children: [
                          Icon(Icons.check_circle, size: 14, color: Color(0xFF00E676)),
                          SizedBox(width: 6),
                          Expanded(child: Text(s, style: AppTypography.body(size: 12))),
                        ],
                      ),
                    )),
                    SizedBox(height: 12),
                  ],

                  // Weaknesses
                  if (r.weaknesses.isNotEmpty) ...[
                    Text('⚠️ AREAS TO IMPROVE', style: AppTypography.mono(size: 10, color: AppColors.recoveryRed).copyWith(fontWeight: FontWeight.w700)),
                    SizedBox(height: 4),
                    ...r.weaknesses.map((w) => Padding(
                      padding: EdgeInsets.only(bottom: 2),
                      child: Row(
                        children: [
                          Icon(Icons.warning, size: 14, color: AppColors.recoveryRed),
                          SizedBox(width: 6),
                          Expanded(child: Text(w, style: AppTypography.body(size: 12))),
                        ],
                      ),
                    )),
                    SizedBox(height: 12),
                  ],

                  // Coach Verdict
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: gradeColor.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: gradeColor.withOpacity(0.25)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('🧠 COACH VERDICT', style: AppTypography.mono(size: 10, color: gradeColor).copyWith(fontWeight: FontWeight.w700, letterSpacing: 1.2)),
                        SizedBox(height: 6),
                        Text(r.coachVerdict, style: AppTypography.body(size: 13)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    ).animate().fadeIn(duration: 300.ms, delay: (widget.index * 80).ms).slideX(begin: 0.05);
  }

  String _formatDate(String isoDate) {
    try {
      final d = DateTime.parse(isoDate);
      final months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
      return '${months[d.month - 1]} ${d.day}';
    } catch (_) {
      return isoDate;
    }
  }

  String _pillarDisplayName(String key) {
    switch (key) {
      case 'mental': return 'Mental Focus';
      case 'spiritual': return 'Spiritual';
      case 'physical': return 'Physical';
      case 'work': return 'Work & Ideas';
      case 'morningRoutine': return 'Morning Routine';
      default: return key;
    }
  }

  Color _pillarColor(String key) {
    switch (key) {
      case 'mental': return AppColors.mental;
      case 'spiritual': return AppColors.spiritual;
      case 'physical': return AppColors.physical;
      case 'work': return AppColors.work;
      case 'morningRoutine': return const Color(0xFFFF9100);
      default: return AppColors.textMuted;
    }
  }
}

class _PillarBar extends StatelessWidget {
  final String name;
  final double score;
  final Color color;

  const _PillarBar({required this.name, required this.score, required this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          SizedBox(
            width: 100,
            child: Text(name, style: AppTypography.body(size: 11, color: AppColors.textMuted)),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: score.clamp(0.0, 1.0),
                backgroundColor: AppColors.surfaceElevated,
                valueColor: AlwaysStoppedAnimation(color),
                minHeight: 8,
              ),
            ),
          ),
          SizedBox(width: 8),
          Text('${(score * 100).toInt()}%', style: AppTypography.mono(size: 11, color: color).copyWith(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;

  const _MiniStat({required this.icon, required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: AppColors.textMuted),
        SizedBox(width: 3),
        Text('$value $label', style: AppTypography.mono(size: 9, color: AppColors.textMuted)),
      ],
    );
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _StatChip({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          children: [
            Text(value, style: AppTypography.mono(size: 11, color: color).copyWith(fontWeight: FontWeight.bold)),
            Text(label, style: AppTypography.body(size: 9, color: AppColors.textMuted)),
          ],
        ),
      ),
    );
  }
}
