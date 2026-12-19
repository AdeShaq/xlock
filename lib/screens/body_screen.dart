import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:fl_chart/fl_chart.dart';
import '../theme/app_theme.dart';
import '../data/app_repository.dart';
import '../models/daily_log.dart';
import '../utils/date_utils.dart';
import 'workout_screen.dart';


class BodyScreen extends StatefulWidget {
  final AppRepository repository;

  const BodyScreen({Key? key, required this.repository}) : super(key: key);

  @override
  State<BodyScreen> createState() => _BodyScreenState();
}

class _BodyScreenState extends State<BodyScreen> {
  final TextEditingController _mealController = TextEditingController();

  void refreshUI() {
    if (mounted) setState(() {});
  }

  bool _showQuickSuggestions = true;
  bool get _isEatingExpanded => !widget.repository.isSectionCollapsed('eating_logs', defaultVal: false);
  bool get _isDailyRepsExpanded => !widget.repository.isSectionCollapsed('daily_reps', defaultVal: false);
  bool get _isCustomMetricsExpanded => !widget.repository.isSectionCollapsed('custom_metrics', defaultVal: false);

  void _toggleEatingExpanded() {
    widget.repository.setSectionCollapsed('eating_logs', _isEatingExpanded);
    setState(() {});
  }

  void _toggleDailyRepsExpanded() {
    widget.repository.setSectionCollapsed('daily_reps', _isDailyRepsExpanded);
    setState(() {});
  }

  void _toggleCustomMetricsExpanded() {
    widget.repository.setSectionCollapsed('custom_metrics', _isCustomMetricsExpanded);
    setState(() {});
  }

  @override
  void dispose() {
    _mealController.dispose();
    super.dispose();
  }

  void _showEditMetricDialog(String currentName) {
    final controller = TextEditingController(text: currentName);
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: AppColors.surfaceElevated,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('EDIT CUSTOM METRIC', style: AppTypography.mono(size: 12, color: AppColors.physical).copyWith(fontWeight: FontWeight.w700)),
        content: TextField(
          controller: controller,
          style: AppTypography.body(size: 14),
          decoration: InputDecoration(
            hintText: 'Metric name',
            filled: true,
            fillColor: AppColors.surface,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
          ),
          autofocus: true,
        ),
        actions: [
          IconButton(
            onPressed: () {
              widget.repository.deleteCustomBodyMetric(currentName);
              Navigator.pop(c);
              setState(() {});
            },
            icon: Icon(Icons.delete, color: AppColors.calmRed),
          ),
          TextButton(onPressed: () => Navigator.pop(c), child: Text('Cancel', style: AppTypography.title(size: 14, color: AppColors.textMuted))),
          ElevatedButton(
            onPressed: () {
              if (controller.text.trim().isNotEmpty) {
                widget.repository.renameCustomBodyMetric(currentName, controller.text.trim());
                Navigator.pop(c);
                setState(() {});
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.physical),
            child: Text('Save', style: AppTypography.title(size: 14, color: AppColors.bg)),
          ),
        ],
      ),
    );
  }

  void _addMeal() {
    if (_mealController.text.trim().isEmpty) return;
    widget.repository.logFood(_mealController.text.trim());
    _mealController.clear();
    setState(() {});
  }

  void _showFoodHistory() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceElevated,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) {
        final history = widget.repository.foodHistory;
        // Group by date
        final grouped = <String, List<Map<String, dynamic>>>{};
        for (final entry in history) {
          final date = entry['date'] ?? 'Unknown';
          grouped.putIfAbsent(date, () => []);
          grouped[date]!.add(entry);
        }
        final dates = grouped.keys.toList()..sort((a, b) => b.compareTo(a));
        
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.7,
          maxChildSize: 0.9,
          minChildSize: 0.4,
          builder: (context, scrollController) {
            return Padding(
              padding: EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(width: 40, height: 4, decoration: BoxDecoration(color: AppColors.textMuted, borderRadius: BorderRadius.circular(2))),
                  ),
                  SizedBox(height: 16),
                  Row(
                    children: [
                      Icon(Icons.history, color: AppColors.calmOrange, size: 20),
                      SizedBox(width: 8),
                      Text('FOOD HISTORY', style: AppTypography.mono(size: 12, color: AppColors.calmOrange).copyWith(fontWeight: FontWeight.w700)),
                    ],
                  ),
                  SizedBox(height: 16),
                  Expanded(
                    child: history.isEmpty
                        ? Center(child: Text('No food logged yet', style: AppTypography.body(size: 14, color: AppColors.textMuted)))
                        : ListView.builder(
                            controller: scrollController,
                            itemCount: dates.length,
                            itemBuilder: (context, index) {
                              final date = dates[index];
                              final items = grouped[date]!;
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Padding(
                                    padding: EdgeInsets.only(top: 12, bottom: 8),
                                    child: Text(date, style: AppTypography.mono(size: 12, color: AppColors.calmOrange)),
                                  ),
                                  ...items.map((item) => Padding(
                                    padding: EdgeInsets.only(bottom: 6),
                                    child: Row(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(item['time'] ?? '', style: AppTypography.mono(size: 11, color: AppColors.textMuted)),
                                        SizedBox(width: 12),
                                        Expanded(child: Text(item['desc'] ?? '', style: AppTypography.body(size: 14))),
                                      ],
                                    ),
                                  )),
                                  Divider(color: AppColors.surfaceElevated.withOpacity(0.4)),
                                ],
                              );
                            },
                          ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.repository,
      builder: (context, child) {
        final todayLog = widget.repository.todayLog;

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: PageView(
          scrollDirection: Axis.vertical,
          physics: const BouncingScrollPhysics(),
          children: [
            // Page 1: Header & Gym Mode Entry
            Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.only(left: 20, right: 20, top: 16, bottom: 120),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Header
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: AppColors.physical.withOpacity(0.18),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(Icons.fitness_center, color: AppColors.physical, size: 24),
                              ),
                              SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'PILLAR III · ${widget.repository.getPillarTitle('physical').toUpperCase()}',
                                      style: AppTypography.mono(size: 11, color: AppColors.physical).copyWith(
                                        letterSpacing: 1.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                      Text(
                                        'Physical Training & Reps', 
                                        style: AppTypography.displayBold(size: 22),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 24),

                    // Workout Mode Entry Buttons




                    if (widget.repository.gymModeEnabled)
                        // GYM MODE
                        GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => WorkoutScreen(repository: widget.repository),
                              ),
                            );
                          },
                          child: Container(
                            width: double.infinity,
                            padding: EdgeInsets.symmetric(vertical: 24, horizontal: 20),
                            decoration: BoxDecoration(
                              color: AppColors.physical.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(AppRadius.card),
                              border: Border.all(color: AppColors.physical, width: 2),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.physical.withOpacity(0.2),
                                  blurRadius: 20,
                                  spreadRadius: -5,
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: AppColors.physical,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(Icons.fitness_center, color: Colors.black, size: 28),
                                ),
                                SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'GYM MODE',
                                        style: AppTypography.displayBold(size: 18, color: AppColors.physical),
                                      ),
                                      SizedBox(height: 4),
                                      Text(
                                        'Progressive Overload Tracking',
                                        style: AppTypography.body(size: 13, color: AppColors.textMuted),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(Icons.arrow_forward_ios, color: AppColors.physical, size: 18),
                              ],
                            ),
                          ),
                        ),
                    
                    SizedBox(height: 48),
                    Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('Swipe for More', style: AppTypography.mono(size: 10, color: AppColors.textMuted)),
                          SizedBox(height: 4),
                          Icon(Icons.keyboard_arrow_down, color: AppColors.physical, size: 24),
                        ],
                      ).animate(onPlay: (controller) => controller.repeat(reverse: true)).moveY(begin: -5, end: 5, duration: 800.ms),
                    ),
                    SizedBox(height: 16),
                  ],
                ),
              ),
            ),

            // Page 2: Enhanced Hydration Tracker
            Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.only(left: 20, right: 20, top: 16, bottom: 120),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildEnhancedHydrationCard(todayLog),
                    SizedBox(height: 48),
                    _buildSwipePointer(AppColors.physical),
                  ],
                ),
              ),
            ),

            // Page 3: Rep Progress Chart (when enabled)
            if (widget.repository.profile.trackPushups || widget.repository.profile.trackHandGrips)
              Center(
                child: SingleChildScrollView(
                  padding: EdgeInsets.only(left: 20, right: 20, top: 16, bottom: 120),
                  child: Container(
                    padding: EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppRadius.card),
                      border: Border.all(color: AppColors.surfaceElevated, width: 1.2),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('7-DAY PROGRESSIVE REP VOLUME', style: AppTypography.mono(size: 11, color: AppColors.physical).copyWith(fontWeight: FontWeight.w700)),
                                SizedBox(height: 4),
                                Text('Pushups & Hand Grips Volume', style: AppTypography.title(size: 16)),
                              ],
                            ),
                            OutlinedButton.icon(
                              onPressed: _show30DayWorkoutAndCustomReviewModal,
                              icon: Icon(Icons.analytics, color: AppColors.physical, size: 16),
                              label: Text('30-Day Review', style: AppTypography.mono(size: 11, color: AppColors.physical).copyWith(fontWeight: FontWeight.bold)),
                              style: OutlinedButton.styleFrom(
                                padding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                side: BorderSide(color: AppColors.physical.withOpacity(0.4)),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            if (widget.repository.profile.trackPushups)
                            Container(
                              padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: AppColors.physical.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: AppColors.physical.withValues(alpha: 0.3)),
                              ),
                              child: Text('🔥 ${widget.repository.pushupStreak} Days Pushups', style: AppTypography.mono(size: 11, color: AppColors.physical).copyWith(fontWeight: FontWeight.w700)),
                            ),
                            if (widget.repository.profile.trackHandGrips)
                            Container(
                              padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: AppColors.calmOrange.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: AppColors.calmOrange.withValues(alpha: 0.3)),
                              ),
                              child: Text('⚡ ${widget.repository.handGripStreak} Days Grips', style: AppTypography.mono(size: 11, color: AppColors.calmOrange).copyWith(fontWeight: FontWeight.w700)),
                            ),
                          ],
                        ),
                        SizedBox(height: 20),
                        Builder(
                          builder: (context) {
                            double maxRepsInWeek = 100.0;
                            for (int i = 0; i < 7; i++) {
                              final dt = DateTime.now().subtract(Duration(days: 6 - i));
                              final dateStr = XLockDateUtils.formatDate(dt);
                              DailyLog? log;
                              if (dateStr == widget.repository.todayString) {
                                log = widget.repository.todayLog;
                              } else {
                                try {
                                  log = widget.repository.dailyHistory.firstWhere((l) => l.dateString == dateStr);
                                } catch (_) {
                                  log = null;
                                }
                              }
                              final pushups = widget.repository.profile.trackPushups ? (log?.pushupReps.toDouble() ?? 0.0) : 0.0;
                              final handGrips = widget.repository.profile.trackHandGrips ? (log?.handGripReps.toDouble() ?? 0.0) : 0.0;
                              final total = pushups + handGrips;
                              if (total > maxRepsInWeek) maxRepsInWeek = total;
                            }
                            final computedMaxY = (maxRepsInWeek * 1.2).clamp(100.0, 10000.0);

                            return ConstrainedBox(
                              constraints: const BoxConstraints(maxHeight: 190),
                              child: AspectRatio(
                                aspectRatio: 1.7,
                                child: BarChart(
                                  BarChartData(
                                    alignment: BarChartAlignment.spaceAround,
                                    maxY: computedMaxY,
                                    barTouchData: BarTouchData(enabled: true),
                                    titlesData: FlTitlesData(
                                      leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                      bottomTitles: AxisTitles(
                                        sideTitles: SideTitles(
                                          showTitles: true,
                                          getTitlesWidget: (val, meta) {
                                            final idx = val.toInt();
                                            if (idx < 0 || idx > 6) return SizedBox();
                                            final dt = DateTime.now().subtract(Duration(days: 6 - idx));
                                            final letter = XLockDateUtils.letterForWeekday(dt.weekday);
                                            return Padding(
                                              padding: EdgeInsets.only(top: 6),
                                              child: Text(
                                                letter,
                                                style: AppTypography.mono(
                                                  size: 11,
                                                  color: idx == 6 ? AppColors.physical : AppColors.textMuted,
                                                ).copyWith(fontWeight: idx == 6 ? FontWeight.bold : FontWeight.normal),
                                              ),
                                            );
                                          },
                                        ),
                                      ),
                                    ),
                                    gridData: const FlGridData(show: false),
                                    borderData: FlBorderData(show: false),
                                    barGroups: List.generate(7, (index) {
                                      final dt = DateTime.now().subtract(Duration(days: 6 - index));
                                      final dateStr = XLockDateUtils.formatDate(dt);
                                      DailyLog? log;
                                      if (dateStr == widget.repository.todayString) {
                                        log = widget.repository.todayLog;
                                      } else {
                                        try {
                                          log = widget.repository.dailyHistory.firstWhere((l) => l.dateString == dateStr);
                                        } catch (_) {
                                          log = null;
                                        }
                                      }

                                      final pushups = widget.repository.profile.trackPushups ? (log?.pushupReps.toDouble() ?? 0.0) : 0.0;
                                      final handGrips = widget.repository.profile.trackHandGrips ? (log?.handGripReps.toDouble() ?? 0.0) : 0.0;
                                      final total = pushups + handGrips;

                                      return BarChartGroupData(
                                        x: index,
                                        barRods: [
                                          BarChartRodData(
                                            toY: total == 0 ? 0.5 : total,
                                            color: total == 0 ? AppColors.surfaceElevated : AppColors.physical,
                                            rodStackItems: total == 0 ? [] : [
                                              BarChartRodStackItem(0, pushups, AppColors.physical),
                                              BarChartRodStackItem(pushups, total, AppColors.calmOrange),
                                            ],
                                            width: 14,
                                            borderRadius: BorderRadius.circular(4),
                                          ),
                                        ],
                                      );
                                    }),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                        SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (widget.repository.profile.trackPushups) _buildLegendItem(AppColors.physical, 'Pushups'),
                            if (widget.repository.profile.trackPushups && widget.repository.profile.trackHandGrips) SizedBox(width: 24),
                            if (widget.repository.profile.trackHandGrips) _buildLegendItem(AppColors.calmOrange, 'Hand Grips'),
                          ],
                        ),
                        SizedBox(height: 32),
                        _buildSwipePointer(AppColors.physical),
                      ],
                    ),
                  ),
                ),
              ),

            // Page 4: Pushups Logger (when enabled)
            if (widget.repository.profile.trackPushups)
              Center(
                child: SingleChildScrollView(
                  padding: EdgeInsets.only(left: 20, right: 20, top: 16, bottom: 120),
                  child: Container(
                    padding: EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppRadius.card),
                      border: Border.all(color: AppColors.physical.withOpacity(0.3), width: 1.2),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.fitness_center, color: AppColors.physical, size: 20),
                                SizedBox(width: 8),
                                Text('DAILY PUSHUPS LOG & HISTORY', style: AppTypography.mono(size: 11, color: AppColors.physical).copyWith(fontWeight: FontWeight.w700)),
                              ],
                            ),
                            GestureDetector(
                              onTap: _showPushupsHistoryModal,
                              child: Container(
                                padding: EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color: AppColors.physical.withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.history, color: AppColors.physical, size: 14),
                                    SizedBox(width: 4),
                                    Text('History', style: AppTypography.mono(size: 10, color: AppColors.physical).copyWith(fontWeight: FontWeight.w700)),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 12),
                        Row(
                          children: [
                            Text('${widget.repository.todayLog.pushupReps}', style: AppTypography.displayBlack(size: 36, color: AppColors.physical)),
                            SizedBox(width: 8),
                            Text('REPS TODAY', style: AppTypography.mono(size: 11, color: AppColors.textMuted)),
                          ],
                        ),
                        SizedBox(height: 16),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            ActionChip(
                              backgroundColor: AppColors.physical.withOpacity(0.15),
                              label: Text('+10 Pushups', style: AppTypography.mono(size: 11, color: AppColors.physical).copyWith(fontWeight: FontWeight.bold)),
                              onPressed: () {
                                setState(() => widget.repository.todayLog.pushupReps += 10);
                                widget.repository.saveAll();
                              },
                            ),
                            ActionChip(
                              backgroundColor: AppColors.physical.withOpacity(0.15),
                              label: Text('+25 Pushups', style: AppTypography.mono(size: 11, color: AppColors.physical).copyWith(fontWeight: FontWeight.bold)),
                              onPressed: () {
                                setState(() => widget.repository.todayLog.pushupReps += 25);
                                widget.repository.saveAll();
                              },
                            ),
                            ActionChip(
                              backgroundColor: AppColors.physical.withOpacity(0.15),
                              label: Text('+50 Pushups', style: AppTypography.mono(size: 11, color: AppColors.physical).copyWith(fontWeight: FontWeight.bold)),
                              onPressed: () {
                                setState(() => widget.repository.todayLog.pushupReps += 50);
                                widget.repository.saveAll();
                              },
                            ),
                            ActionChip(
                              backgroundColor: AppColors.surfaceElevated,
                              label: Text('Custom Reps', style: AppTypography.mono(size: 11, color: AppColors.textPrimary)),
                              onPressed: _showCustomPushupsDialog,
                            ),
                          ],
                        ),
                        SizedBox(height: 32),
                        _buildSwipePointer(AppColors.physical),
                      ],
                    ),
                  ),
                ),
              ),

            // Page 5: Hand Grips Logger (when enabled)
            if (widget.repository.profile.trackHandGrips)
              Center(
                child: SingleChildScrollView(
                  padding: EdgeInsets.only(left: 20, right: 20, top: 16, bottom: 120),
                  child: Container(
                    padding: EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppRadius.card),
                      border: Border.all(color: AppColors.calmOrange.withOpacity(0.3), width: 1.2),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.back_hand, color: AppColors.calmOrange, size: 20),
                                SizedBox(width: 8),
                                Text('DAILY HAND GRIPS LOG & HISTORY', style: AppTypography.mono(size: 11, color: AppColors.calmOrange).copyWith(fontWeight: FontWeight.w700)),
                              ],
                            ),
                            GestureDetector(
                              onTap: _showHandGripsHistoryModal,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color: AppColors.calmOrange.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.history, color: AppColors.calmOrange, size: 14),
                                    const SizedBox(width: 4),
                                    Text('History', style: AppTypography.mono(size: 10, color: AppColors.calmOrange)),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 12),
                        Row(
                          children: [
                            Text('${widget.repository.todayLog.handGripReps}', style: AppTypography.displayBlack(size: 36, color: AppColors.calmOrange)),
                            SizedBox(width: 8),
                            Text('REPS TODAY', style: AppTypography.mono(size: 11, color: AppColors.textMuted)),
                          ],
                        ),
                        SizedBox(height: 16),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            ActionChip(
                              backgroundColor: AppColors.calmOrange.withOpacity(0.15),
                              label: Text('+10 Grips', style: AppTypography.mono(size: 11, color: AppColors.calmOrange).copyWith(fontWeight: FontWeight.bold)),
                              onPressed: () {
                                widget.repository.incrementHandGrips(10);
                                refreshUI();
                              },
                            ),
                            ActionChip(
                              backgroundColor: AppColors.calmOrange.withOpacity(0.15),
                              label: Text('+25 Grips', style: AppTypography.mono(size: 11, color: AppColors.calmOrange).copyWith(fontWeight: FontWeight.bold)),
                              onPressed: () {
                                widget.repository.incrementHandGrips(25);
                                refreshUI();
                              },
                            ),
                            ActionChip(
                              backgroundColor: AppColors.calmOrange.withOpacity(0.15),
                              label: Text('+50 Grips', style: AppTypography.mono(size: 11, color: AppColors.calmOrange).copyWith(fontWeight: FontWeight.bold)),
                              onPressed: () {
                                widget.repository.incrementHandGrips(50);
                                refreshUI();
                              },
                            ),
                            ActionChip(
                              backgroundColor: AppColors.surfaceElevated,
                              label: Text('Custom Reps', style: AppTypography.mono(size: 11, color: AppColors.textPrimary)),
                              onPressed: _showCustomHandGripsDialog,
                            ),
                          ],
                        ),
                        SizedBox(height: 32),
                        _buildSwipePointer(AppColors.calmOrange),
                      ],
                    ),
                  ),
                ),
              ),

            // Page 6: Eating Logs Section
            Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.only(left: 20, right: 20, top: 16, bottom: 120),
                child: Container(
                  padding: EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppRadius.card),
                    border: Border.all(color: AppColors.calmOrange.withOpacity(0.3), width: 1.2),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.restaurant, color: AppColors.calmOrange, size: 20),
                          SizedBox(width: 8),
                          Text('EATING LOGS', style: AppTypography.mono(size: 11, color: AppColors.calmOrange).copyWith(fontWeight: FontWeight.w700)),
                          const Spacer(),
                          GestureDetector(
                            onTap: _showFoodHistory,
                            child: Container(
                              padding: EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: AppColors.calmOrange.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.history, color: AppColors.calmOrange, size: 14),
                                  SizedBox(width: 4),
                                  Text('History', style: AppTypography.mono(size: 10, color: AppColors.calmOrange)),
                                ],
                              ),
                            ),
                          ),
                          SizedBox(width: 8),
                          IconButton(
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            icon: Icon(_isEatingExpanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down, color: AppColors.calmOrange),
                            onPressed: _toggleEatingExpanded,
                          ),
                        ],
                      ),
                      if (_isEatingExpanded) ...[
                        SizedBox(height: 16),
                        if (todayLog.meals.isNotEmpty) ...[
                          ...todayLog.meals.map((m) => Padding(
                            padding: EdgeInsets.only(bottom: 8.0),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(m['time'], style: AppTypography.mono(size: 11, color: AppColors.textMuted)),
                                SizedBox(width: 12),
                                Expanded(child: Text(m['desc'], style: AppTypography.body(size: 14))),
                              ],
                            ),
                          )).toList(),
                          SizedBox(height: 16),
                        ],
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _mealController,
                                style: AppTypography.body(size: 13),
                                decoration: InputDecoration(
                                  hintText: 'What exactly did you eat?',
                                  hintStyle: AppTypography.body(size: 13, color: AppColors.textMuted),
                                  filled: true,
                                  fillColor: AppColors.bg,
                                  contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                                ),
                                onSubmitted: (_) => _addMeal(),
                              ),
                            ),
                            SizedBox(width: 12),
                            IconButton(
                              onPressed: _addMeal,
                              icon: Icon(Icons.add_circle, color: AppColors.calmOrange, size: 32),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                            ),
                          ],
                        ),
                        SizedBox(height: 32),
                        _buildSwipePointer(AppColors.calmOrange),
                      ],
                    ],
                  ),
                ),
              ),
            ),

            // Page 7: Daily Workout Reps Section (when enabled)
            if (widget.repository.profile.trackDailyReps)
              Center(
                child: SingleChildScrollView(
                  padding: EdgeInsets.only(left: 20, right: 20, top: 16, bottom: 120),
                  child: Container(
                    padding: EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppRadius.card),
                      border: Border.all(color: AppColors.physical.withOpacity(0.3), width: 1.2),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.fitness_center, color: AppColors.physical, size: 20),
                            SizedBox(width: 8),
                            Text('DAILY WORKOUT REPS', style: AppTypography.mono(size: 11, color: AppColors.physical).copyWith(fontWeight: FontWeight.w700)),
                            const Spacer(),
                            GestureDetector(
                              onTap: _showDailyRepsHistoryModal,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color: AppColors.physical.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.history, color: AppColors.physical, size: 14),
                                    const SizedBox(width: 4),
                                    Text('History', style: AppTypography.mono(size: 10, color: AppColors.physical)),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            IconButton(
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                              icon: Icon(_isDailyRepsExpanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down, color: AppColors.physical),
                              onPressed: _toggleDailyRepsExpanded,
                            ),
                          ],
                        ),
                        if (_isDailyRepsExpanded)
                          Column(
                            children: [
                              SizedBox(height: 16),
                              _buildWorkoutRepRow('Dumbbell Reps', todayLog.dumbbellReps, (delta) {
                                widget.repository.incrementDumbbellReps(delta);
                                setState(() {});
                              }),
                              SizedBox(height: 12),
                              _buildWorkoutRepRow('Squat Reps', todayLog.squatReps, (delta) {
                                widget.repository.incrementSquatReps(delta);
                                setState(() {});
                              }),
                              SizedBox(height: 12),
                              _buildWorkoutRepRow('Ab Reps', todayLog.absReps, (delta) {
                                widget.repository.incrementAbsReps(delta);
                                setState(() {});
                              }),
                            ],
                          ),
                        SizedBox(height: 32),
                        _buildSwipePointer(AppColors.physical),
                      ],
                    ),
                  ),
                ),
              ),

            // Page 9: Extra Features & Custom Metrics
            Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.only(left: 20, right: 20, top: 16, bottom: 120),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildExtraFeaturesSection(),
                    SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('CUSTOM TRACKING', style: AppTypography.mono(size: 11, color: AppColors.textMuted).copyWith(fontWeight: FontWeight.w700)),
                        IconButton(
                          icon: Icon(_isCustomMetricsExpanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down, color: AppColors.textMuted),
                          onPressed: _toggleCustomMetricsExpanded,
                        ),
                      ],
                    ),
                    SizedBox(height: 8),
                    if (_isCustomMetricsExpanded) ...[
                      if (todayLog.customBodyMetrics != null && todayLog.customBodyMetrics!.isNotEmpty)
                        ...todayLog.customBodyMetrics!.entries.map((e) => Container(
                          margin: EdgeInsets.only(bottom: 12),
                          padding: EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Row(
                                  children: [
                                    Flexible(child: Text(e.key.toUpperCase(), style: AppTypography.mono(size: 13), overflow: TextOverflow.ellipsis)),
                                    SizedBox(width: 6),
                                    GestureDetector(
                                      onTap: () => _showEditMetricDialog(e.key),
                                      child: Icon(Icons.edit, size: 16, color: AppColors.textMuted),
                                    ),
                                  ],
                                ),
                              ),
                              _buildRepBtn('-1', () {
                                widget.repository.incrementCustomBodyMetric(e.key, -1);
                                setState(() {});
                              }),
                              SizedBox(width: 8),
                              GestureDetector(
                                onTap: () => _showCustomMetricInputDialog(e.key, e.value),
                                child: Container(
                                  padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: AppColors.physical.withOpacity(0.12),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: AppColors.physical.withOpacity(0.3)),
                                  ),
                                  child: Text('${e.value}', style: AppTypography.displayBold(size: 22, color: AppColors.physical)),
                                ),
                              ),
                              SizedBox(width: 8),
                              _buildRepBtn('+1', () {
                                widget.repository.incrementCustomBodyMetric(e.key, 1);
                                setState(() {});
                              }),
                            ],
                          ),
                        )).toList(),
                      
                      InkWell(
                        onTap: _showAddMetricDialog,
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          width: double.infinity,
                          padding: EdgeInsets.symmetric(vertical: 16),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceElevated,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.textMuted.withOpacity(0.3), style: BorderStyle.solid),
                          ),
                          child: const Center(
                            child: Icon(Icons.add, color: AppColors.physical, size: 24),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  },
);
}
  void _showEditWaterTargetDialog() {
    final ctrl = TextEditingController(text: widget.repository.schedule.waterTargetBottles.toString());
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceElevated,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Custom Hydration Target', style: AppTypography.title(size: 16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Set your personal daily water goal (Bottles):', style: AppTypography.body(size: 13, color: AppColors.textMuted)),
            SizedBox(height: 12),
            TextField(
              controller: ctrl,
              keyboardType: TextInputType.number,
              style: AppTypography.body(size: 16),
              decoration: InputDecoration(
                hintText: 'e.g. 4 or 6',
                filled: true,
                fillColor: AppColors.bg,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              final val = int.tryParse(ctrl.text.trim());
              if (val != null && val > 0) {
                widget.repository.schedule.waterTargetBottles = val;
                widget.repository.saveAll();
                Navigator.pop(ctx);
                setState(() {});
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF3DA9FC)),
            child: Text('Save Target'),
          ),
        ],
      ),
    );
  }

  void _showRepInputDialog(String itemId, int currentReps, int targetReps) {
    final TextEditingController _controller = TextEditingController(text: currentReps.toString());
    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          backgroundColor: AppColors.surfaceElevated,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.card)),
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('MANUAL REP INPUT', style: AppTypography.mono(size: 12, color: AppColors.physical).copyWith(fontWeight: FontWeight.w700)),
                SizedBox(height: 8),
                Text('Enter total reps completed today (Target: $targetReps)', style: AppTypography.body(size: 14, color: AppColors.textMuted)),
                SizedBox(height: 20),
                TextField(
                  controller: _controller,
                  keyboardType: TextInputType.number,
                  style: AppTypography.displayBold(size: 24, color: AppColors.textPrimary),
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: AppColors.surface,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  autofocus: true,
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text('Cancel', style: AppTypography.title(size: 14, color: AppColors.textMuted)),
                    ),
                    SizedBox(width: 12),
                    ElevatedButton(
                      onPressed: () {
                        final val = int.tryParse(_controller.text) ?? currentReps;
                        if (itemId == 'pushups') {
                           widget.repository.incrementPushups(val - currentReps);
                        } else if (itemId == 'hand_grips') {
                           widget.repository.incrementHandGrips(val - currentReps);
                        }
                        setState(() {});
                        Navigator.pop(context);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.physical,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      child: Text('Save', style: AppTypography.title(size: 14, color: AppColors.bg)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildWaterBtn(String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Color(0xFF3DA9FC).withOpacity(0.18),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Color(0xFF3DA9FC).withOpacity(0.5)),
        ),
        child: Text(label, style: AppTypography.mono(size: 12, color: const Color(0xFF3DA9FC)).copyWith(fontWeight: FontWeight.w700)),
      ),
    );
  }

  Widget _buildRepBtn(String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.physical.withOpacity(0.2),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(label, style: AppTypography.mono(size: 12, color: AppColors.physical).copyWith(fontWeight: FontWeight.w700)),
      ),
    );
  }

  Widget _buildLegendItem(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 12, height: 12, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        SizedBox(width: 8),
        Text(label, style: AppTypography.mono(size: 11, color: AppColors.textMuted)),
      ],
    );
  }

  void _showCustomMetricInputDialog(String metricName, int currentValue) {
    final ctrl = TextEditingController(text: currentValue.toString());
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceElevated,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('LOG ${metricName.toUpperCase()}', style: AppTypography.mono(size: 12, color: AppColors.physical).copyWith(fontWeight: FontWeight.w700)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Enter new count / value for today:', style: AppTypography.body(size: 13, color: AppColors.textMuted)),
            SizedBox(height: 16),
            TextField(
              controller: ctrl,
              keyboardType: TextInputType.number,
              style: AppTypography.displayBold(size: 24),
              textAlign: TextAlign.center,
              autofocus: true,
              decoration: InputDecoration(
                filled: true,
                fillColor: AppColors.surface,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              final newCount = int.tryParse(ctrl.text.trim()) ?? currentValue;
              final delta = newCount - currentValue;
              widget.repository.incrementCustomBodyMetric(metricName, delta);
              Navigator.pop(ctx);
              setState(() {});
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.physical),
            child: Text('Save Count', style: TextStyle(color: Colors.black)),
          ),
        ],
      ),
    );
  }

  void _showAddMetricDialog() {
    final TextEditingController _controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          backgroundColor: AppColors.surfaceElevated,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.card)),
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('NEW CUSTOM METRIC', style: AppTypography.mono(size: 12, color: AppColors.physical).copyWith(fontWeight: FontWeight.w700)),
                SizedBox(height: 8),
                Text('What do you want to track today? (e.g. Pullups, Weight, Reps)', style: AppTypography.body(size: 14, color: AppColors.textMuted)),
                SizedBox(height: 20),
                TextField(
                  controller: _controller,
                  style: AppTypography.title(size: 18, color: AppColors.textPrimary),
                  decoration: InputDecoration(
                    hintText: 'Metric Name',
                    hintStyle: AppTypography.body(color: AppColors.textMuted),
                    filled: true,
                    fillColor: AppColors.surface,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  autofocus: true,
                ),
                SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text('Cancel', style: AppTypography.title(size: 14, color: AppColors.textMuted)),
                    ),
                    SizedBox(width: 12),
                    ElevatedButton(
                      onPressed: () {
                        final val = _controller.text.trim();
                        if (val.isNotEmpty) {
                           widget.repository.addCustomBodyMetric(val);
                           setState(() {});
                           Navigator.pop(context);
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.physical,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      child: Text('Add', style: AppTypography.title(size: 14, color: AppColors.bg)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildWorkoutRepRow(String label, int reps, Function(int) onDelta) {
    final isDumbbell = label.toLowerCase().contains('dumbbell');
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label.toUpperCase(), style: AppTypography.mono(size: 13, color: AppColors.physical).copyWith(fontWeight: FontWeight.w700)),
                if (isDumbbell && widget.repository.todayLog.dumbbellSets > 0)
                  Text(
                    '${widget.repository.todayLog.dumbbellSets} sets × ${widget.repository.todayLog.dumbbellRepsPerSet} reps',
                    style: AppTypography.mono(size: 10, color: AppColors.textMuted),
                  ),
              ],
            ),
          ),
          Row(
            children: [
              _buildRepBtn('-', () => onDelta(-1)),
              SizedBox(width: 12),
              Text('$reps', style: AppTypography.displayBold(size: 24, color: AppColors.physical)),
              SizedBox(width: 12),
              _buildRepBtn('+', () => onDelta(1)),
              SizedBox(width: 8),
              if (isDumbbell)
                _buildRepBtn('Sets/Reps', _showDumbbellSetsAndRepsDialog)
              else
                _buildRepBtn('Input', () => _showRepInputDialogForWorkout(label, reps, onDelta)),
            ],
          ),
        ],
      ),
    );
  }

  void _showDumbbellSetsAndRepsDialog() {
    final setsCtrl = TextEditingController(text: (widget.repository.todayLog.dumbbellSets > 0 ? widget.repository.todayLog.dumbbellSets : 3).toString());
    final repsCtrl = TextEditingController(text: (widget.repository.todayLog.dumbbellRepsPerSet > 0 ? widget.repository.todayLog.dumbbellRepsPerSet : 12).toString());

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceElevated,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Dumbbell Sets & Reps Details', style: AppTypography.title(size: 16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Specify number of sets and reps per set:', style: AppTypography.body(size: 13, color: AppColors.textMuted)),
            SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('NUMBER OF SETS', style: AppTypography.mono(size: 10, color: AppColors.physical).copyWith(fontWeight: FontWeight.bold)),
                      SizedBox(height: 6),
                      TextField(
                        controller: setsCtrl,
                        keyboardType: TextInputType.number,
                        style: AppTypography.displayBold(size: 20),
                        textAlign: TextAlign.center,
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: AppColors.surface,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('REPS PER SET', style: AppTypography.mono(size: 10, color: AppColors.physical).copyWith(fontWeight: FontWeight.bold)),
                      SizedBox(height: 6),
                      TextField(
                        controller: repsCtrl,
                        keyboardType: TextInputType.number,
                        style: AppTypography.displayBold(size: 20),
                        textAlign: TextAlign.center,
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: AppColors.surface,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              final sets = int.tryParse(setsCtrl.text.trim()) ?? 0;
              final reps = int.tryParse(repsCtrl.text.trim()) ?? 0;
              widget.repository.updateDumbbellSetsAndReps(sets, reps);
              Navigator.pop(ctx);
              refreshUI();
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.physical),
            child: Text('Save Details', style: TextStyle(color: Colors.black)),
          ),
        ],
      ),
    );
  }

  void _showRepInputDialogForWorkout(String label, int currentReps, Function(int) onDelta) {
    final controller = TextEditingController(text: currentReps.toString());
    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          backgroundColor: AppColors.surfaceElevated,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.card)),
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('INPUT $label REPS', style: AppTypography.mono(size: 12, color: AppColors.physical).copyWith(fontWeight: FontWeight.w700)),
                SizedBox(height: 20),
                TextField(
                  controller: controller,
                  keyboardType: TextInputType.number,
                  style: AppTypography.displayBold(size: 24, color: AppColors.textPrimary),
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: AppColors.surface,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  ),
                  autofocus: true,
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text('Cancel', style: AppTypography.title(size: 14, color: AppColors.textMuted)),
                    ),
                    SizedBox(width: 12),
                    ElevatedButton(
                      onPressed: () {
                        final val = int.tryParse(controller.text) ?? currentReps;
                        onDelta(val - currentReps);
                        Navigator.pop(context);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.physical,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      child: Text('Save', style: AppTypography.title(size: 14, color: AppColors.bg)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

// ─── Enhanced Hydration Card ─────────────────────────────────────────────────
  static const Color _waterBlue = Color(0xFF3DA9FC);

  Widget _buildEnhancedHydrationCard(DailyLog todayLog) {
    final target = widget.repository.schedule.waterTargetBottles.toDouble();
    final totalBottleEquiv = todayLog.waterBottles +
        (todayLog.waterSachets * 0.5) +
        ((todayLog.customBodyMetrics?['water_glasses'] ?? 0) * 0.25) +
        ((todayLog.customBodyMetrics?['water_ml'] ?? 0) / 750.0);
    final percent = (totalBottleEquiv / (target > 0 ? target : 4)).clamp(0.0, 1.0);

    return Container(
      padding: EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: _waterBlue.withValues(alpha: 0.3), width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          Row(
            children: [
              Icon(Icons.water_drop, color: _waterBlue, size: 20),
              SizedBox(width: 8),
              Text('HYDRATION TRACKER', style: AppTypography.mono(size: 11, color: _waterBlue).copyWith(fontWeight: FontWeight.w700)),
              const Spacer(),
              GestureDetector(
                onTap: _showEditWaterTargetDialog,
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: _waterBlue.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('Goal: ${widget.repository.schedule.waterTargetBottles}B', style: AppTypography.mono(size: 10, color: _waterBlue).copyWith(fontWeight: FontWeight.w700)),
                      SizedBox(width: 4),
                      Icon(Icons.edit, color: _waterBlue, size: 11),
                    ],
                  ),
                ),
              ),
              SizedBox(width: 8),
              GestureDetector(
                onTap: _showHydrationHistory,
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: _waterBlue.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.history, color: _waterBlue, size: 12),
                      SizedBox(width: 4),
                      Text('History', style: AppTypography.mono(size: 10, color: _waterBlue)),
                    ],
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 18),

          // Progress Bar with milestone markers
          Stack(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: percent,
                  backgroundColor: AppColors.surfaceElevated,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    percent >= 1.0 ? const Color(0xFF00E676) : _waterBlue,
                  ),
                  minHeight: 12,
                ),
              ),
              // Milestone marks at 25%, 50%, 75%
              ...([0.25, 0.5, 0.75]).map((m) => Positioned(
                left: MediaQuery.of(context).size.width * 0.72 * m - 24,
                top: 0,
                bottom: 0,
                child: Container(width: 1.5, color: AppColors.bg.withValues(alpha: 0.5)),
              )),
            ],
          ),
          SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('${(percent * 100).toInt()}% hydrated', style: AppTypography.mono(size: 10, color: percent >= 1.0 ? const Color(0xFF00E676) : _waterBlue)),
              Text(percent >= 1.0 ? '🎯 Goal Reached!' : '${(totalBottleEquiv).toStringAsFixed(1)} / ${widget.repository.schedule.waterTargetBottles} bottles', style: AppTypography.mono(size: 10, color: AppColors.textMuted)),
            ],
          ),
          SizedBox(height: 18),

          // Three-column tracker grid
          Row(
            children: [
              Expanded(child: _buildHydrationUnit('Bottles', '🍼', todayLog.waterBottles,
                onMinus: () { widget.repository.addWaterBottle(-1); refreshUI(); },
                onPlus: () { widget.repository.addWaterBottle(1); refreshUI(); },
              )),
              SizedBox(width: 10),
              Expanded(child: _buildHydrationUnit('Sachets', '💧', todayLog.waterSachets,
                onMinus: () { widget.repository.addWaterSachet(-1); refreshUI(); },
                onPlus: () { widget.repository.addWaterSachet(1); refreshUI(); },
              )),
              SizedBox(width: 10),
              Expanded(child: _buildHydrationUnit('Glasses', '🥛', todayLog.customBodyMetrics?['water_glasses'] ?? 0,
                onMinus: () {
                  final cur = todayLog.customBodyMetrics?['water_glasses'] ?? 0;
                  if (cur > 0) widget.repository.incrementCustomBodyMetric('water_glasses', -1);
                  refreshUI();
                },
                onPlus: () {
                  widget.repository.addCustomBodyMetric('water_glasses');
                  widget.repository.incrementCustomBodyMetric('water_glasses', 1);
                  refreshUI();
                },
              )),
            ],
          ),
          const SizedBox(height: 12),

          // Quick Action Row for fast hydration logging
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ActionChip(
                  backgroundColor: AppColors.surfaceElevated,
                  side: BorderSide(color: _waterBlue.withOpacity(0.3)),
                  label: Text('+1 Bottle', style: AppTypography.mono(size: 11, color: _waterBlue).copyWith(fontWeight: FontWeight.w600)),
                  onPressed: () {
                    widget.repository.addWaterBottle(1);
                    refreshUI();
                  },
                ),
                const SizedBox(width: 8),
                ActionChip(
                  backgroundColor: AppColors.surfaceElevated,
                  side: BorderSide(color: _waterBlue.withOpacity(0.3)),
                  label: Text('+1 Sachet', style: AppTypography.mono(size: 11, color: _waterBlue).copyWith(fontWeight: FontWeight.w600)),
                  onPressed: () {
                    widget.repository.addWaterSachet(1);
                    refreshUI();
                  },
                ),
                const SizedBox(width: 8),
                ActionChip(
                  backgroundColor: AppColors.surfaceElevated,
                  side: BorderSide(color: _waterBlue.withOpacity(0.3)),
                  label: Text('+250ml Glass', style: AppTypography.mono(size: 11, color: _waterBlue).copyWith(fontWeight: FontWeight.w600)),
                  onPressed: () {
                    widget.repository.addCustomBodyMetric('water_glasses');
                    widget.repository.incrementCustomBodyMetric('water_glasses', 1);
                    refreshUI();
                  },
                ),
                const SizedBox(width: 8),
                ActionChip(
                  backgroundColor: AppColors.surfaceElevated,
                  side: BorderSide(color: _waterBlue.withOpacity(0.3)),
                  label: Text('+500ml', style: AppTypography.mono(size: 11, color: _waterBlue).copyWith(fontWeight: FontWeight.w600)),
                  onPressed: () {
                    widget.repository.addCustomBodyMetric('water_ml');
                    widget.repository.incrementCustomBodyMetric('water_ml', 500);
                    refreshUI();
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Custom ml entry
          GestureDetector(
            onTap: _showCustomMlDialog,
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: _waterBlue.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _waterBlue.withValues(alpha: 0.25)),
              ),
              child: Row(
                children: [
                  Icon(Icons.science_outlined, color: _waterBlue, size: 18),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Log custom amount in ml or oz',
                      style: AppTypography.body(size: 13, color: AppColors.textMuted),
                    ),
                  ),
                  Text(
                    todayLog.customBodyMetrics?['water_ml'] != null && (todayLog.customBodyMetrics!['water_ml'] ?? 0) > 0
                        ? '${todayLog.customBodyMetrics!['water_ml']} ml logged'
                        : 'Tap to add',
                    style: AppTypography.mono(size: 11, color: _waterBlue),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 450.ms).slideY(begin: 0.1, end: 0);
  }

  Widget _buildHydrationUnit(String label, String emoji, int count, {required VoidCallback onMinus, required VoidCallback onPlus}) {
    const _waterBlue = Color(0xFF3DA9FC);
    return Container(
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(emoji, style: TextStyle(fontSize: 20)),
          SizedBox(height: 4),
          Text('$count', style: AppTypography.displayBold(size: 22, color: _waterBlue)),
          Text(label, style: AppTypography.body(size: 11, color: AppColors.textMuted)),
          SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildWaterBtn('-', onMinus),
              SizedBox(width: 6),
              _buildWaterBtn('+', onPlus),
            ],
          ),
        ],
      ),
    );
  }

  void _showCustomMlDialog() {
    final ctrl = TextEditingController();
    bool isMl = true;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          backgroundColor: AppColors.surfaceElevated,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text('LOG CUSTOM AMOUNT', style: AppTypography.mono(size: 12, color: const Color(0xFF3DA9FC)).copyWith(fontWeight: FontWeight.w700)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  ChoiceChip(label: Text('ml'), selected: isMl, onSelected: (_) => setD(() => isMl = true)),
                  SizedBox(width: 8),
                  ChoiceChip(label: Text('oz'), selected: !isMl, onSelected: (_) => setD(() => isMl = false)),
                ],
              ),
              SizedBox(height: 12),
              TextField(
                controller: ctrl,
                keyboardType: TextInputType.number,
                style: AppTypography.displayBold(size: 22),
                decoration: InputDecoration(
                  hintText: isMl ? 'e.g. 500' : 'e.g. 16',
                  suffixText: isMl ? 'ml' : 'oz',
                  filled: true,
                  fillColor: AppColors.surface,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                ),
                autofocus: true,
                textAlign: TextAlign.center,
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text('Cancel', style: AppTypography.title(size: 14, color: AppColors.textMuted))),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF3DA9FC)),
              onPressed: () {
                final v = int.tryParse(ctrl.text.trim()) ?? 0;
                final ml = isMl ? v : (v * 29.5).round();
                if (ml > 0) {
                  widget.repository.addCustomBodyMetric('water_ml');
                  final cur = widget.repository.todayLog.customBodyMetrics?['water_ml'] ?? 0;
                  widget.repository.incrementCustomBodyMetric('water_ml', ml - cur + ml);
                  refreshUI();
                }
                Navigator.pop(ctx);
              },
              child: Text('Add', style: AppTypography.title(size: 14, color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  void _showHydrationHistory() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceElevated,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final Map<String, DailyLog> map = {};
            for (final l in widget.repository.dailyHistory) {
              map[l.dateString] = l;
            }
            map[widget.repository.todayLog.dateString] = widget.repository.todayLog;
            final allLogs = map.values.toList()..sort((a, b) => b.dateString.compareTo(a.dateString));
            final targetBottles = widget.repository.schedule.waterTargetBottles > 0
                ? widget.repository.schedule.waterTargetBottles
                : 4;

            return DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.65,
              maxChildSize: 0.9,
              minChildSize: 0.35,
              builder: (ctx, sc) => Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: AppColors.textMuted, borderRadius: BorderRadius.circular(2)))),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.local_drink, color: Color(0xFF3DA9FC), size: 18),
                            const SizedBox(width: 8),
                            Text('HYDRATION HISTORY', style: AppTypography.mono(size: 12, color: const Color(0xFF3DA9FC)).copyWith(fontWeight: FontWeight.w700)),
                          ],
                        ),
                        IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Expanded(
                      child: ListView.builder(
                        controller: sc,
                        itemCount: allLogs.length,
                        itemBuilder: (ctx, i) {
                          final log = allLogs[i];
                          final glasses = (log.customBodyMetrics['water_glasses'] as num? ?? 0).toInt();
                          final ml = (log.customBodyMetrics['water_ml'] as num? ?? 0).toInt();
                          final totalUnits = log.waterBottles + log.waterSachets + glasses + ml;
                          if (totalUnits == 0) return const SizedBox();

                          final totalBottleEquiv = log.waterBottles +
                              (log.waterSachets * 0.5) +
                              (glasses * 0.25) +
                              (ml / 750.0);
                          final percent = ((totalBottleEquiv / targetBottles) * 100).round();

                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(log.dateString, style: AppTypography.mono(size: 12, color: Colors.white70)),
                                    const SizedBox(height: 4),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: (percent >= 100 ? Colors.green : const Color(0xFF3DA9FC)).withValues(alpha: 0.15),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        '$percent% of goal',
                                        style: AppTypography.mono(
                                          size: 10,
                                          color: percent >= 100 ? Colors.greenAccent : const Color(0xFF3DA9FC),
                                        ).copyWith(fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                  ],
                                ),
                                const Spacer(),
                                if (log.waterBottles > 0) Text('🍼${log.waterBottles}  ', style: AppTypography.body(size: 13)),
                                if (log.waterSachets > 0) Text('💧${log.waterSachets}  ', style: AppTypography.body(size: 13)),
                                if (glasses > 0) Text('🥛$glasses  ', style: AppTypography.body(size: 13)),
                                if (ml > 0) Text('${ml}ml ', style: AppTypography.mono(size: 11, color: const Color(0xFF3DA9FC))),
                                const SizedBox(width: 8),
                                InkWell(
                                  onTap: () {
                                    _showEditHydrationDialog(log, onSaved: () {
                                      setSheetState(() {});
                                      setState(() {});
                                      refreshUI();
                                    });
                                  },
                                  borderRadius: BorderRadius.circular(6),
                                  child: const Padding(
                                    padding: EdgeInsets.all(4),
                                    child: Icon(Icons.edit, size: 16, color: Color(0xFF3DA9FC)),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildExtraFeaturesSection() {
    final hasPushups = widget.repository.profile.trackPushups;
    final hasGrips = widget.repository.profile.trackHandGrips;
    final hasReps = widget.repository.profile.trackDailyReps;
    final allEnabled = hasPushups && hasGrips && hasReps;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Reset Today button
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () {
              showDialog(
                context: context,
                builder: (c) => AlertDialog(
                  backgroundColor: AppColors.surfaceElevated,
                  title: Text('Reset Physical Data?', style: AppTypography.title(size: 18)),
                  content: Text('This will clear today\'s water and rep counts.', style: AppTypography.body(size: 14)),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(c), child: Text('Cancel')),
                    TextButton(
                      onPressed: () { widget.repository.resetTodayPhysical(); Navigator.pop(c); refreshUI(); },
                      child: Text('Reset', style: TextStyle(color: AppColors.recoveryRed)),
                    ),
                  ],
                ),
              );
            },
            icon: Icon(Icons.refresh, color: AppColors.textMuted, size: 18),
            label: Text('Reset Today\'s Physical Log', style: AppTypography.title(size: 14, color: AppColors.textMuted)),
            style: OutlinedButton.styleFrom(
              padding: EdgeInsets.symmetric(vertical: 16),
              side: BorderSide(color: AppColors.textMuted.withOpacity(0.3)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ),
        SizedBox(height: 20),

        Text('EXTRA TRACKING FEATURES & CUSTOM METRICS', style: AppTypography.mono(size: 11, color: AppColors.textMuted).copyWith(fontWeight: FontWeight.w700)),
        SizedBox(height: 10),
        Container(
          padding: EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: AppColors.physical.withOpacity(0.2)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Active Trackers & Custom Metrics', style: AppTypography.body(size: 13, color: AppColors.textMuted)),
                  ElevatedButton.icon(
                    onPressed: _showAddCustomMetricDialog,
                    icon: Icon(Icons.add, size: 14, color: Colors.black),
                    label: Text('Add New', style: AppTypography.mono(size: 11, color: Colors.black).copyWith(fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.physical, padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6)),
                  ),
                ],
              ),
              SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('QUICK SUGGESTED TRACKERS:', style: AppTypography.mono(size: 10, color: AppColors.physical).copyWith(fontWeight: FontWeight.bold)),
                  TextButton.icon(
                    onPressed: () => widget.repository.setHideQuickSuggestions(!widget.repository.hideQuickSuggestions),
                    icon: Icon(!widget.repository.hideQuickSuggestions ? Icons.visibility_off : Icons.visibility, size: 14, color: AppColors.physical),
                    label: Text(!widget.repository.hideQuickSuggestions ? 'Hide Suggestions' : 'Show Suggestions', style: AppTypography.mono(size: 10, color: AppColors.physical)),
                  ),
                ],
              ),
              if (!widget.repository.hideQuickSuggestions) ...[
                SizedBox(height: 6),
                Wrap(
                  spacing: 6, runSpacing: 6,
                  children: [
                    {'title': 'Pullups', 'target': 25, 'unit': 'reps'},
                    {'title': 'Plank Duration', 'target': 180, 'unit': 'secs'},
                    {'title': 'Water Intake', 'target': 3000, 'unit': 'ml'},
                    {'title': 'Jump Rope', 'target': 500, 'unit': 'skips'},
                  ].map((s) {
                    return ActionChip(
                      backgroundColor: AppColors.surfaceElevated,
                      label: Text('+ ${s['title']}', style: AppTypography.mono(size: 10, color: AppColors.textPrimary)),
                      onPressed: () {
                        widget.repository.addCustomExtraMetric(s['title'] as String, s['target'] as int, s['unit'] as String);
                        refreshUI();
                      },
                    );
                  }).toList(),
                ),
              ],
              SizedBox(height: 14),
              _buildFeatureToggleRow(
                'Pushup Tracking', Icons.sports_gymnastics,
                'Track daily pushup reps with 7-day chart',
                isEnabled: hasPushups,
                onToggle: (val) { widget.repository.updateBodyTrackingFlags(pushups: val); refreshUI(); },
              ),
              _buildFeatureToggleRow(
                'Hand Grip Tracking', Icons.sports_handball,
                'Track daily hand grip reps',
                isEnabled: hasGrips,
                onToggle: (val) { widget.repository.updateBodyTrackingFlags(handGrips: val); refreshUI(); },
              ),
              _buildFeatureToggleRow(
                'Daily Workout Reps', Icons.fitness_center,
                'Track dumbbells, squats & ab reps',
                isEnabled: hasReps,
                onToggle: (val) { widget.repository.updateBodyTrackingFlags(dailyReps: val); refreshUI(); },
              ),
              ...widget.repository.customExtraMetrics.map((metric) {
                final id = metric['id'] as String;
                final title = metric['title'] as String;
                final target = metric['targetReps'] as int? ?? 10;
                final current = metric['currentReps'] as int? ?? 0;
                final unit = metric['unit'] as String? ?? 'reps';

                return Container(
                  margin: EdgeInsets.only(bottom: 10),
                  padding: EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceElevated,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.analytics_outlined, color: AppColors.physical, size: 20),
                      SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(title, style: AppTypography.title(size: 14)),
                            Text('$current / $target $unit today', style: AppTypography.mono(size: 11, color: AppColors.textMuted)),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.remove_circle_outline, color: AppColors.textMuted, size: 20),
                        onPressed: () { widget.repository.logCustomExtraMetricProgress(id, -1); refreshUI(); },
                      ),
                      IconButton(
                        icon: Icon(Icons.add_circle_outline, color: AppColors.physical, size: 20),
                        onPressed: () { widget.repository.logCustomExtraMetricProgress(id, 1); refreshUI(); },
                      ),
                      IconButton(
                        icon: Icon(Icons.edit_outlined, color: AppColors.textMuted, size: 18),
                        onPressed: () => _showEditCustomMetricDialog(metric),
                      ),
                      IconButton(
                        icon: Icon(Icons.delete_outline, color: AppColors.recoveryRed, size: 18),
                        onPressed: () { widget.repository.deleteCustomExtraMetric(id); refreshUI(); },
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
      ],
    );
  }

  void _showAddCustomMetricDialog() {
    final titleCtrl = TextEditingController();
    final targetCtrl = TextEditingController(text: '10');
    final unitCtrl = TextEditingController(text: 'reps');

    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: AppColors.surfaceElevated,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Add Custom Metric Tracker', style: AppTypography.title(size: 16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: titleCtrl, style: AppTypography.body(size: 14), decoration: const InputDecoration(labelText: 'Metric Name (e.g. Pullups)')),
            SizedBox(height: 8),
            TextField(controller: targetCtrl, keyboardType: TextInputType.number, style: AppTypography.body(size: 14), decoration: const InputDecoration(labelText: 'Target Goal')),
            SizedBox(height: 8),
            TextField(controller: unitCtrl, style: AppTypography.body(size: 14), decoration: const InputDecoration(labelText: 'Unit (e.g. reps, mins, km)')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              if (titleCtrl.text.trim().isNotEmpty) {
                widget.repository.addCustomExtraMetric(titleCtrl.text.trim(), int.tryParse(targetCtrl.text) ?? 10, unitCtrl.text.trim());
                Navigator.pop(c);
                refreshUI();
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.physical),
            child: Text('Add Metric', style: TextStyle(color: Colors.black)),
          ),
        ],
      ),
    );
  }

  void _showEditCustomMetricDialog(Map<String, dynamic> metric) {
    final titleCtrl = TextEditingController(text: metric['title']);
    final targetCtrl = TextEditingController(text: (metric['targetReps'] ?? 10).toString());
    final unitCtrl = TextEditingController(text: metric['unit'] ?? 'reps');
    final id = metric['id'] as String;

    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: AppColors.surfaceElevated,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Edit Metric Tracker', style: AppTypography.title(size: 16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: titleCtrl, style: AppTypography.body(size: 14), decoration: const InputDecoration(labelText: 'Metric Name')),
            SizedBox(height: 8),
            TextField(controller: targetCtrl, keyboardType: TextInputType.number, style: AppTypography.body(size: 14), decoration: const InputDecoration(labelText: 'Target Goal')),
            SizedBox(height: 8),
            TextField(controller: unitCtrl, style: AppTypography.body(size: 14), decoration: const InputDecoration(labelText: 'Unit')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              if (titleCtrl.text.trim().isNotEmpty) {
                widget.repository.updateCustomExtraMetric(id, titleCtrl.text.trim(), int.tryParse(targetCtrl.text) ?? 10, unitCtrl.text.trim());
                Navigator.pop(c);
                refreshUI();
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.physical),
            child: Text('Save Changes', style: TextStyle(color: Colors.black)),
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureToggleRow(String title, IconData icon, String subtitle, {required bool isEnabled, required ValueChanged<bool> onToggle}) {
    return Padding(
      padding: EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, color: isEnabled ? AppColors.physical : AppColors.textMuted, size: 20),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTypography.title(size: 14)),
                Text(subtitle, style: AppTypography.body(size: 12, color: AppColors.textMuted)),
              ],
            ),
          ),
          Switch(
            value: isEnabled,
            activeColor: AppColors.physical,
            onChanged: onToggle,
          ),
        ],
      ),
    );
  }

  void _show30DayDisciplineReviewModal() {
    int totalPushups = 0;
    int totalHandGrips = 0;
    int totalDailyReps = 0;
    int totalWaterBottles = 0;
    int totalWaterSachets = 0;
    int activeDaysCount = 0;

    final now = DateTime.now();
    final List<Map<String, dynamic>> dailySummaries = [];

    for (int i = 0; i < 30; i++) {
      final dt = now.subtract(Duration(days: i));
      final dateStr = XLockDateUtils.formatDate(dt);
      DailyLog? log;
      if (dateStr == widget.repository.todayString) {
        log = widget.repository.todayLog;
      } else {
        try {
          log = widget.repository.dailyHistory.firstWhere((l) => l.dateString == dateStr);
        } catch (_) {
          log = null;
        }
      }

      final push = log?.pushupReps ?? 0;
      final grip = log?.handGripReps ?? 0;
      final bot = log?.waterCount ?? 0;

      if (push > 0 || grip > 0 || bot > 0) {
        activeDaysCount++;
      }

      totalPushups += push;
      totalHandGrips += grip;
      totalWaterBottles += bot;

      dailySummaries.add({
        'date': dateStr,
        'pushups': push,
        'handGrips': grip,
        'bottles': bot,
      });
    }

    final avgPushups = (totalPushups / 30.0).toStringAsFixed(1);
    final avgGrips = (totalHandGrips / 30.0).toStringAsFixed(1);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF14141C),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.75,
          maxChildSize: 0.92,
          minChildSize: 0.4,
          builder: (ctx, scrollController) {
            return Padding(
              padding: EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(color: AppColors.physical.withOpacity(0.5), borderRadius: BorderRadius.circular(2)),
                    ),
                  ),
                  SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('📊 30-DAY DISCIPLINE REVIEW', style: AppTypography.mono(size: 12, color: AppColors.physical).copyWith(fontWeight: FontWeight.bold)),
                      Container(
                        padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(color: AppColors.physical.withOpacity(0.18), borderRadius: BorderRadius.circular(6)),
                        child: Text('$activeDaysCount/30 ACTIVE DAYS', style: AppTypography.mono(size: 10, color: AppColors.physical).copyWith(fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                  SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: EdgeInsets.all(14),
                          decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14)),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Total Pushups', style: AppTypography.mono(size: 10, color: AppColors.textMuted)),
                              Text('$totalPushups', style: AppTypography.displayBold(size: 22, color: AppColors.physical)),
                              Text('Avg $avgPushups/day', style: AppTypography.mono(size: 10, color: AppColors.textMuted)),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Container(
                          padding: EdgeInsets.all(14),
                          decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14)),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Total Hand Grips', style: AppTypography.mono(size: 10, color: AppColors.textMuted)),
                              Text('$totalHandGrips', style: AppTypography.displayBold(size: 22, color: AppColors.calmOrange)),
                              Text('Avg $avgGrips/day', style: AppTypography.mono(size: 10, color: AppColors.textMuted)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: EdgeInsets.all(14),
                          decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14)),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('30-Day Hydration', style: AppTypography.mono(size: 10, color: AppColors.textMuted)),
                              Text('$totalWaterBottles bot / $totalWaterSachets sach', style: AppTypography.mono(size: 12, color: const Color(0xFF3DA9FC)).copyWith(fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Container(
                          padding: EdgeInsets.all(14),
                          decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14)),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Other Daily Reps', style: AppTypography.mono(size: 10, color: AppColors.textMuted)),
                              Text('$totalDailyReps reps', style: AppTypography.mono(size: 12, color: AppColors.mental).copyWith(fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 20),
                  Text('PAST 30 DAYS LOG BREAKDOWN', style: AppTypography.mono(size: 11, color: AppColors.textMuted).copyWith(fontWeight: FontWeight.bold)),
                  SizedBox(height: 10),
                  Expanded(
                    child: ListView.builder(
                      controller: scrollController,
                      itemCount: dailySummaries.length,
                      itemBuilder: (ctx, idx) {
                        final s = dailySummaries[idx];
                        return Container(
                          margin: EdgeInsets.only(bottom: 8),
                          padding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(10)),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(s['date'], style: AppTypography.mono(size: 12, color: AppColors.textPrimary)),
                              Text('Push: ${s['pushups']} · Grip: ${s['handGrips']} · H2O: ${s['bottles']}b', style: AppTypography.mono(size: 11, color: AppColors.physical)),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
  void _showPushupsHistoryModal() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceElevated,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final Map<String, DailyLog> map = {};
            for (final l in widget.repository.dailyHistory) {
              map[l.dateString] = l;
            }
            map[widget.repository.todayLog.dateString] = widget.repository.todayLog;
            final logsWithPushups = map.values
                .where((l) => l.pushupReps > 0)
                .toList()
              ..sort((a, b) => b.dateString.compareTo(a.dateString));

            return Container(
              padding: const EdgeInsets.all(24),
              height: MediaQuery.of(ctx).size.height * 0.65,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.fitness_center, color: AppColors.physical, size: 18),
                          const SizedBox(width: 8),
                          Text('PUSHUPS LOGGED HISTORY', style: AppTypography.mono(size: 12, color: AppColors.physical).copyWith(fontWeight: FontWeight.bold)),
                        ],
                      ),
                      IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: logsWithPushups.isEmpty
                        ? Center(child: Text('No pushups logged yet', style: AppTypography.body(size: 14, color: AppColors.textMuted)))
                        : ListView.builder(
                            itemCount: logsWithPushups.length,
                            itemBuilder: (context, idx) {
                              final log = logsWithPushups[idx];
                              return Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  children: [
                                    Text(log.dateString, style: AppTypography.mono(size: 12, color: Colors.white70)),
                                    const Spacer(),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(color: AppColors.physical.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(8)),
                                      child: Text('🔥 ${log.pushupReps} Reps', style: AppTypography.mono(size: 12, color: AppColors.physical).copyWith(fontWeight: FontWeight.bold)),
                                    ),
                                    const SizedBox(width: 8),
                                    InkWell(
                                      onTap: () {
                                        _showEditPushupsDialog(log.dateString, log.pushupReps, onSaved: () {
                                          setSheetState(() {});
                                          setState(() {});
                                          refreshUI();
                                        });
                                      },
                                      borderRadius: BorderRadius.circular(6),
                                      child: Padding(
                                        padding: const EdgeInsets.all(4),
                                        child: Icon(Icons.edit, size: 16, color: AppColors.physical),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showCustomPushupsDialog() {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceElevated,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Log Custom Pushup Reps', style: AppTypography.title(size: 16)),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          style: AppTypography.displayBold(size: 24),
          textAlign: TextAlign.center,
          decoration: const InputDecoration(hintText: 'e.g. 30'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              final val = int.tryParse(ctrl.text);
              if (val != null && val >= 0) {
                widget.repository.setPushupReps(val);
                refreshUI();
              }
              Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.physical),
            child: Text('Override Reps', style: TextStyle(color: Colors.black)),
          ),
        ],
      ),
    );
  }

  void _showCustomHandGripsDialog() {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceElevated,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Log Custom Hand Grip Reps', style: AppTypography.title(size: 16)),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          style: AppTypography.displayBold(size: 24),
          textAlign: TextAlign.center,
          decoration: const InputDecoration(hintText: 'e.g. 50'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              final val = int.tryParse(ctrl.text);
              if (val != null && val >= 0) {
                widget.repository.setHandGripReps(val);
                refreshUI();
              }
              Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.physical),
            child: Text('Override Reps', style: TextStyle(color: Colors.black)),
          ),
        ],
      ),
    );
  }

  void _show30DayWorkoutAndCustomReviewModal() {
    int totalDumbbellReps = 0;
    int totalDumbbellSets = 0;
    int totalSquatReps = 0;
    int totalAbsReps = 0;
    int totalPushupReps = 0;
    int totalHandGripReps = 0;
    int totalWaterBottles = 0;
    int totalWaterSachets = 0;
    int activeDays = 0;

    final now = DateTime.now();
    final List<Map<String, dynamic>> logs = [];

    for (int i = 0; i < 30; i++) {
      final dt = now.subtract(Duration(days: i));
      final dateStr = XLockDateUtils.formatDate(dt);
      DailyLog? log;
      if (dateStr == widget.repository.todayString) {
        log = widget.repository.todayLog;
      } else {
        try {
          log = widget.repository.dailyHistory.firstWhere((l) => l.dateString == dateStr);
        } catch (_) {
          log = null;
        }
      }

      final pReps = log?.pushupReps ?? 0;
      final gReps = log?.handGripReps ?? 0;
      final wBot = log?.waterBottles ?? (log?.waterCount ?? 0);
      final wSach = log?.waterSachets ?? 0;
      final dReps = log?.dumbbellReps ?? 0;
      final dSets = log?.dumbbellSets ?? 0;
      final sReps = log?.squatReps ?? 0;
      final aReps = log?.absReps ?? 0;
      final Map<String, dynamic> customMap = log?.customBodyMetrics ?? <String, dynamic>{};

      final hasAnyData = pReps > 0 ||
          gReps > 0 ||
          wBot > 0 ||
          wSach > 0 ||
          dReps > 0 ||
          sReps > 0 ||
          aReps > 0 ||
          customMap.values.any((v) => (v is num && v > 0));

      if (hasAnyData) {
        activeDays++;
      }

      totalPushupReps += pReps;
      totalHandGripReps += gReps;
      totalWaterBottles += wBot;
      totalWaterSachets += wSach;
      totalDumbbellReps += dReps;
      totalDumbbellSets += dSets;
      totalSquatReps += sReps;
      totalAbsReps += aReps;

      logs.add({
        'date': dateStr,
        'pushups': pReps,
        'grips': gReps,
        'bottles': wBot,
        'sachets': wSach,
        'dumbbellReps': dReps,
        'dumbbellSets': dSets,
        'squats': sReps,
        'abs': aReps,
        'custom': customMap,
      });
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF14141C),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.8,
          maxChildSize: 0.94,
          minChildSize: 0.4,
          builder: (ctx, sc) {
            return Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(color: AppColors.physical.withOpacity(0.5), borderRadius: BorderRadius.circular(2)),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('🏋️ 30-DAY WORKOUT & CUSTOM REVIEW', style: AppTypography.mono(size: 12, color: AppColors.physical).copyWith(fontWeight: FontWeight.bold)),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(color: AppColors.physical.withOpacity(0.18), borderRadius: BorderRadius.circular(6)),
                        child: Text('$activeDays/30 ACTIVE DAYS', style: AppTypography.mono(size: 10, color: AppColors.physical).copyWith(fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(12)),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Dumbbells Total', style: AppTypography.mono(size: 10, color: AppColors.textMuted)),
                              const SizedBox(height: 4),
                              Text('$totalDumbbellReps reps', style: AppTypography.displayBold(size: 18, color: AppColors.physical)),
                              if (totalDumbbellSets > 0)
                                Text('$totalDumbbellSets sets logged', style: AppTypography.mono(size: 9, color: AppColors.textMuted)),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(12)),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Squats & Abs', style: AppTypography.mono(size: 10, color: AppColors.textMuted)),
                              const SizedBox(height: 4),
                              Text('${totalSquatReps + totalAbsReps} reps', style: AppTypography.displayBold(size: 18, color: AppColors.physical)),
                              Text('Sq: $totalSquatReps | Abs: $totalAbsReps', style: AppTypography.mono(size: 9, color: AppColors.textMuted)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(12)),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Hydration (30 Days)', style: AppTypography.mono(size: 10, color: AppColors.textMuted)),
                              const SizedBox(height: 4),
                              Text('$totalWaterBottles bot / $totalWaterSachets sach', style: AppTypography.displayBold(size: 15, color: const Color(0xFF3DA9FC))),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(12)),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Pushups & Grips', style: AppTypography.mono(size: 10, color: AppColors.textMuted)),
                              const SizedBox(height: 4),
                              Text('$totalPushupReps P / $totalHandGripReps G', style: AppTypography.displayBold(size: 15, color: AppColors.calmOrange)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text('DAY-BY-DAY WORKOUT & CUSTOM LOGS', style: AppTypography.mono(size: 11, color: AppColors.textMuted).copyWith(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  Expanded(
                    child: activeDays == 0
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.fitness_center, size: 44, color: AppColors.textMuted.withOpacity(0.4)),
                                const SizedBox(height: 12),
                                Text(
                                  'No workouts logged in the past 30 days yet.',
                                  style: AppTypography.title(size: 14, color: AppColors.textMuted),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Start logging your reps and water today to track your volume history!',
                                  style: AppTypography.body(size: 12, color: AppColors.textMuted),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          )
                        : ListView.builder(
                            controller: sc,
                            itemCount: logs.length,
                            itemBuilder: (ctx, idx) {
                              final item = logs[idx];
                              final customMap = (item['custom'] as Map<String, dynamic>?) ?? <String, dynamic>{};
                              final dReps = (item['dumbbellReps'] as int?) ?? 0;
                              final dSets = (item['dumbbellSets'] as int?) ?? 0;
                              final squats = (item['squats'] as int?) ?? 0;
                              final abs = (item['abs'] as int?) ?? 0;
                              final pushups = (item['pushups'] as int?) ?? 0;
                              final grips = (item['grips'] as int?) ?? 0;
                              final bottles = (item['bottles'] as int?) ?? 0;
                              final sachets = (item['sachets'] as int?) ?? 0;
                              final hasAny = dReps > 0 ||
                                  squats > 0 ||
                                  abs > 0 ||
                                  pushups > 0 ||
                                  grips > 0 ||
                                  bottles > 0 ||
                                  sachets > 0 ||
                                  customMap.values.any((v) => (v is num && v > 0));
                              if (!hasAny) return const SizedBox.shrink();

                              return Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: AppColors.surfaceElevated),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(item['date']?.toString() ?? '', style: AppTypography.mono(size: 11, color: AppColors.physical).copyWith(fontWeight: FontWeight.bold)),
                                        if (dSets > 0)
                                          Text('$dSets Dumbbell Sets', style: AppTypography.mono(size: 10, color: AppColors.textMuted)),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Wrap(
                                      spacing: 10,
                                      runSpacing: 4,
                                      children: [
                                        if (dReps > 0) Text('🏋️ Dumbbells: $dReps', style: AppTypography.body(size: 12)),
                                        if (squats > 0) Text('🦵 Squats: $squats', style: AppTypography.body(size: 12)),
                                        if (abs > 0) Text('⚡ Abs: $abs', style: AppTypography.body(size: 12)),
                                        if (pushups > 0) Text('🔥 Pushups: $pushups', style: AppTypography.body(size: 12)),
                                        if (grips > 0) Text('✊ Grips: $grips', style: AppTypography.body(size: 12)),
                                        if (bottles > 0) Text('💧 Bottles: $bottles', style: AppTypography.body(size: 12, color: const Color(0xFF3DA9FC))),
                                        if (sachets > 0) Text('💧 Sachets: $sachets', style: AppTypography.body(size: 12, color: const Color(0xFF3DA9FC))),
                                        ...customMap.entries.where((e) => e.value is num && (e.value as num) > 0).map((e) => Text('${e.key}: ${e.value}', style: AppTypography.mono(size: 11, color: AppColors.physical))),
                                      ],
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppColors.physical),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Text('CLOSE REVIEW', style: AppTypography.mono(size: 11, color: AppColors.physical).copyWith(fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildSwipePointer(Color color) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Swipe for More', style: AppTypography.mono(size: 10, color: AppColors.textMuted)),
          SizedBox(height: 4),
          Icon(Icons.keyboard_arrow_down, color: color, size: 24),
        ],
      ).animate(onPlay: (controller) => controller.repeat(reverse: true)).moveY(begin: -5, end: 5, duration: 800.ms),
    );
  }

  // ─── Hand Grips History Modal ─────────────────────────────────────────────
  void _showHandGripsHistoryModal() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceElevated,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final Map<String, DailyLog> map = {};
            for (final l in widget.repository.dailyHistory) {
              map[l.dateString] = l;
            }
            map[widget.repository.todayLog.dateString] = widget.repository.todayLog;
            final logsWithGrips = map.values
                .where((l) => l.handGripReps > 0)
                .toList()
              ..sort((a, b) => b.dateString.compareTo(a.dateString));

            return Container(
              padding: const EdgeInsets.all(24),
              height: MediaQuery.of(ctx).size.height * 0.65,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.back_hand, color: AppColors.calmOrange, size: 18),
                          const SizedBox(width: 8),
                          Text(
                            'HAND GRIPS HISTORY',
                            style: AppTypography.mono(size: 12, color: AppColors.calmOrange).copyWith(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: logsWithGrips.isEmpty
                        ? Center(child: Text('No hand grips logged yet', style: AppTypography.body(size: 14, color: AppColors.textMuted)))
                        : ListView.builder(
                            itemCount: logsWithGrips.length,
                            itemBuilder: (context, idx) {
                              final log = logsWithGrips[idx];
                              return Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  children: [
                                    Text(log.dateString, style: AppTypography.mono(size: 12, color: Colors.white70)),
                                    const Spacer(),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: AppColors.calmOrange.withValues(alpha: 0.15),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        '✊ ${log.handGripReps} Reps',
                                        style: AppTypography.mono(size: 12, color: AppColors.calmOrange).copyWith(fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    InkWell(
                                      onTap: () {
                                        _showEditHandGripsDialog(log.dateString, log.handGripReps, onSaved: () {
                                          setSheetState(() {});
                                          setState(() {});
                                          refreshUI();
                                        });
                                      },
                                      borderRadius: BorderRadius.circular(6),
                                      child: Padding(
                                        padding: const EdgeInsets.all(4),
                                        child: Icon(Icons.edit, size: 16, color: AppColors.calmOrange),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // ─── Daily Reps History Modal ─────────────────────────────────────────────
  void _showDailyRepsHistoryModal() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceElevated,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final Map<String, DailyLog> map = {};
            for (final l in widget.repository.dailyHistory) {
              map[l.dateString] = l;
            }
            map[widget.repository.todayLog.dateString] = widget.repository.todayLog;
            final logsWithReps = map.values
                .where((l) => l.dumbbellReps > 0 || l.squatReps > 0 || l.absReps > 0)
                .toList()
              ..sort((a, b) => b.dateString.compareTo(a.dateString));

            return Container(
              padding: const EdgeInsets.all(24),
              height: MediaQuery.of(ctx).size.height * 0.7,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.fitness_center, color: AppColors.physical, size: 18),
                          const SizedBox(width: 8),
                          Text(
                            'DAILY REPS HISTORY',
                            style: AppTypography.mono(size: 12, color: AppColors.physical).copyWith(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: logsWithReps.isEmpty
                        ? Center(child: Text('No daily reps logged yet', style: AppTypography.body(size: 14, color: AppColors.textMuted)))
                        : ListView.builder(
                            itemCount: logsWithReps.length,
                            itemBuilder: (context, idx) {
                              final log = logsWithReps[idx];
                              return Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  children: [
                                    Text(log.dateString, style: AppTypography.mono(size: 12, color: Colors.white70)),
                                    const Spacer(),
                                    Wrap(
                                      spacing: 6,
                                      children: [
                                        if (log.dumbbellReps > 0)
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                            decoration: BoxDecoration(color: AppColors.physical.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(6)),
                                            child: Text('🏋️ ${log.dumbbellReps}', style: AppTypography.mono(size: 10, color: AppColors.physical).copyWith(fontWeight: FontWeight.bold)),
                                          ),
                                        if (log.squatReps > 0)
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                            decoration: BoxDecoration(color: AppColors.physical.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(6)),
                                            child: Text('🦵 ${log.squatReps}', style: AppTypography.mono(size: 10, color: AppColors.physical).copyWith(fontWeight: FontWeight.bold)),
                                          ),
                                        if (log.absReps > 0)
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                            decoration: BoxDecoration(color: AppColors.physical.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(6)),
                                            child: Text('🍫 ${log.absReps}', style: AppTypography.mono(size: 10, color: AppColors.physical).copyWith(fontWeight: FontWeight.bold)),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(width: 8),
                                    InkWell(
                                      onTap: () {
                                        _showEditDailyRepsDialog(log, onSaved: () {
                                          setSheetState(() {});
                                          setState(() {});
                                          refreshUI();
                                        });
                                      },
                                      borderRadius: BorderRadius.circular(6),
                                      child: Padding(
                                        padding: const EdgeInsets.all(4),
                                        child: Icon(Icons.edit, size: 16, color: AppColors.physical),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // ─── Edit Dialogs ──────────────────────────────────────────────────────────
  void _showEditPushupsDialog(String dateStr, int currentVal, {required VoidCallback onSaved}) {
    final ctrl = TextEditingController(text: currentVal.toString());
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceElevated,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Edit Pushup Reps ($dateStr)', style: AppTypography.title(size: 16)),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          style: AppTypography.displayBold(size: 24),
          textAlign: TextAlign.center,
          decoration: const InputDecoration(hintText: 'e.g. 50'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              final val = int.tryParse(ctrl.text);
              if (val != null && val >= 0) {
                widget.repository.setPushupRepsForDate(dateStr, val);
                onSaved();
              }
              Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.physical, foregroundColor: Colors.black),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showEditHandGripsDialog(String dateStr, int currentVal, {required VoidCallback onSaved}) {
    final ctrl = TextEditingController(text: currentVal.toString());
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceElevated,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Edit Hand Grips ($dateStr)', style: AppTypography.title(size: 16)),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          style: AppTypography.displayBold(size: 24),
          textAlign: TextAlign.center,
          decoration: const InputDecoration(hintText: 'e.g. 50'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              final val = int.tryParse(ctrl.text);
              if (val != null && val >= 0) {
                widget.repository.setHandGripRepsForDate(dateStr, val);
                onSaved();
              }
              Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.calmOrange, foregroundColor: Colors.black),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showEditDailyRepsDialog(DailyLog log, {required VoidCallback onSaved}) {
    final dumbCtrl = TextEditingController(text: log.dumbbellReps.toString());
    final squatCtrl = TextEditingController(text: log.squatReps.toString());
    final absCtrl = TextEditingController(text: log.absReps.toString());

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceElevated,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Edit Reps (${log.dateString})', style: AppTypography.title(size: 16)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: dumbCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Dumbbell Reps', prefixIcon: Icon(Icons.fitness_center)),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: squatCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Squat Reps', prefixIcon: Icon(Icons.accessibility_new)),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: absCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Ab Reps', prefixIcon: Icon(Icons.bolt)),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              final d = int.tryParse(dumbCtrl.text) ?? log.dumbbellReps;
              final s = int.tryParse(squatCtrl.text) ?? log.squatReps;
              final a = int.tryParse(absCtrl.text) ?? log.absReps;
              widget.repository.setDailyRepsForDate(log.dateString, dumbbells: d, squats: s, abs: a);
              onSaved();
              Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.physical, foregroundColor: Colors.black),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showEditHydrationDialog(DailyLog log, {required VoidCallback onSaved}) {
    final glasses = (log.customBodyMetrics['water_glasses'] as num? ?? 0).toInt();
    final ml = (log.customBodyMetrics['water_ml'] as num? ?? 0).toInt();
    final botCtrl = TextEditingController(text: log.waterBottles.toString());
    final sachCtrl = TextEditingController(text: log.waterSachets.toString());
    final glassCtrl = TextEditingController(text: glasses.toString());
    final mlCtrl = TextEditingController(text: ml.toString());

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceElevated,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Edit Hydration (${log.dateString})', style: AppTypography.title(size: 16)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: botCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Bottles (750ml)', prefixIcon: Icon(Icons.local_drink)),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: sachCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Sachets (500ml)', prefixIcon: Icon(Icons.opacity)),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: glassCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Glasses (250ml)', prefixIcon: Icon(Icons.wine_bar)),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: mlCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Direct Milliliters (ml)', prefixIcon: Icon(Icons.water_drop)),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              final b = int.tryParse(botCtrl.text) ?? log.waterBottles;
              final s = int.tryParse(sachCtrl.text) ?? log.waterSachets;
              final g = int.tryParse(glassCtrl.text) ?? glasses;
              final m = int.tryParse(mlCtrl.text) ?? ml;
              widget.repository.updateWaterLogForDate(log.dateString, bottles: b, sachets: s, glasses: g, ml: m);
              onSaved();
              Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF3DA9FC), foregroundColor: Colors.black),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}
