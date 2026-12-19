import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../theme/app_theme.dart';
import '../data/app_repository.dart';
import '../widgets/ember_ring.dart';
import '../widgets/rotating_card.dart';
import '../widgets/heatmap_calendar.dart';
import 'rewards_screen.dart';
import '../widgets/evening_modals.dart';
import '../engine/coach_engine.dart';

class HomeScreen extends StatefulWidget {
  final AppRepository repository;
  final VoidCallback onOpenProfile;
  final VoidCallback onOpenSettings;
  final VoidCallback onOpenPINLayer;

  const HomeScreen({
    Key? key,
    required this.repository,
    required this.onOpenProfile,
    required this.onOpenSettings,
    required this.onOpenPINLayer,
  }) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _todoController = TextEditingController();

  AppRepository get repository => widget.repository;
  VoidCallback get onOpenProfile => widget.onOpenProfile;
  VoidCallback get onOpenSettings => widget.onOpenSettings;
  VoidCallback get onOpenPINLayer => widget.onOpenPINLayer;

  @override
  void initState() {
    super.initState();
    widget.repository.addListener(_onRepositoryUpdated);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        EveningModals.showIfNeeded(context, widget.repository);
      }
    });
  }

  void _onRepositoryUpdated() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    widget.repository.removeListener(_onRepositoryUpdated);
    _todoController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final repository = widget.repository;
    final onOpenProfile = widget.onOpenProfile;
    final onOpenSettings = widget.onOpenSettings;
    final todayLog = repository.todayLog;
    final completionRate = repository.todayCompletionRate;
    final completedPillars = repository.completedActivePillarsCount;
    final totalPillars = repository.totalActivePillarsCount;

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'XLOCK v4.0 · OFFLINE',
                          style: AppTypography.mono(size: 11, color: AppColors.ember).copyWith(
                            letterSpacing: 1.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Text(
                              'Hi, ${repository.profile.firstName}',
                              style: AppTypography.displayBold(size: 26),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppColors.ember.withOpacity(0.18),
                                borderRadius: BorderRadius.circular(AppRadius.pill),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 6,
                                    height: 6,
                                    decoration: const BoxDecoration(
                                      color: AppColors.ember,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'LOCKED IN',
                                    style: AppTypography.mono(size: 10, color: AppColors.ember).copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Row(
                    children: [
                      _buildHeaderButton(
                        icon: Icons.person_outline,
                        onTap: onOpenProfile,
                      ),
                      const SizedBox(width: 8),
                      _buildHeaderButton(
                        icon: Icons.settings_outlined,
                        onTap: onOpenSettings,
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Ember Ring Day Counter Card (Composite Streak Ring)
              EmberRingCard(
                streakCount: repository.currentStreak,
                completionRate: completionRate,
                completedPillars: completedPillars,
                totalPillars: totalPillars,
                isCompleted: repository.isTodayFullyCompleted,
                onTapRing: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => RewardsScreen(repository: repository)),
                  );
                },
                onTapToDoHistory: () => _showFullHistoryModal(context, initialTab: 1),
                onTapCustomLogs: () => _showFullHistoryModal(context, initialTab: 2),
                onTapPillarsBadge: () => _showPillarBreakdownModal(context, todayLog),
              ),
              const SizedBox(height: 20),

              // To-Do for Tomorrow Section (Nightly Focus) - Under Composite Streak Section
              _buildTomorrowTodoSection(context, repository),
              const SizedBox(height: 20),

              // Coaching Engine ("The Brain")
              _buildCoachingBrainCard(context),
              const SizedBox(height: 20),

              // Rotating Scripture / Question Reminder Card
              RotatingReminderCard(
                verses: repository.scriptureBank,
                onLogReflection: () => _showQuickSpiritualCheckIn(context),
              ),
              const SizedBox(height: 20),

              // Consistency & Heatmap Calendar
              ConsistencyCalendarCard(
                repository: repository,
                onTapCalendar: () => _showFullHistoryModal(context),
              ),
              const SizedBox(height: 20),

              const SizedBox(height: 100), // Bottom navbar clearance
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderButton({required IconData icon, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.surfaceElevated),
        ),
        child: Icon(icon, color: AppColors.textPrimary, size: 20),
      ),
    );
  }

  Widget _buildTomorrowTodoSection(BuildContext context, AppRepository repository) {
    final tomorrowList = repository.getOrCreateTomorrowTodoList();
    final items = tomorrowList.items;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.surfaceElevated),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.08),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.playlist_add_check_rounded, color: Colors.white, size: 18),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'TO-DO FOR TOMORROW',
                        style: AppTypography.mono(size: 11, color: Colors.white).copyWith(
                          letterSpacing: 1.2,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Nightly focus & high-leverage goals',
                        style: AppTypography.body(size: 11, color: AppColors.textMuted),
                      ),
                    ],
                  ),
                ],
              ),
              InkWell(
                onTap: () async {
                  await EveningModals.showTodoModal(context, repository);
                  if (mounted) setState(() {});
                },
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.nightlight_round, size: 12, color: Colors.black),
                      const SizedBox(width: 4),
                      Text(
                        'PLAN TONIGHT',
                        style: AppTypography.mono(size: 10, color: Colors.black).copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Quick Add Input
          Row(
            children: [
              Expanded(
                child: Container(
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceElevated,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.white.withOpacity(0.08)),
                  ),
                  child: TextField(
                    controller: _todoController,
                    style: AppTypography.body(size: 13, color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'Add priority task for tomorrow...',
                      hintStyle: AppTypography.body(size: 12, color: AppColors.textMuted),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      border: InputBorder.none,
                      isDense: true,
                    ),
                    onSubmitted: (val) {
                      if (val.trim().isNotEmpty) {
                        repository.addTomorrowTodo(val.trim());
                        _todoController.clear();
                        setState(() {});
                      }
                    },
                  ),
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: () {
                  final text = _todoController.text.trim();
                  if (text.isNotEmpty) {
                    repository.addTomorrowTodo(text);
                    _todoController.clear();
                    setState(() {});
                  }
                },
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  height: 40,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    'ADD',
                    style: AppTypography.mono(size: 11, color: Colors.black).copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Items List or Empty State
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Center(
                child: Text(
                  'No priorities set for tomorrow yet.\nAdd one above or tap Plan Tonight.',
                  textAlign: TextAlign.center,
                  style: AppTypography.body(size: 12, color: AppColors.textMuted),
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 6),
              itemBuilder: (ctx, idx) {
                final item = items[idx];
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceElevated.withOpacity(0.5),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: item.isCompleted
                          ? Colors.white.withOpacity(0.04)
                          : Colors.white.withOpacity(0.08),
                    ),
                  ),
                  child: Row(
                    children: [
                      InkWell(
                        onTap: () {
                          repository.toggleTomorrowTodo(item.id);
                          setState(() {});
                        },
                        child: Container(
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(
                            color: item.isCompleted ? Colors.white : Colors.transparent,
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(
                              color: item.isCompleted ? Colors.white : Colors.white38,
                              width: 1.5,
                            ),
                          ),
                          child: item.isCompleted
                              ? const Icon(Icons.check, size: 14, color: Colors.black)
                              : null,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          item.text,
                          style: AppTypography.body(size: 13, color: item.isCompleted ? AppColors.textMuted : Colors.white).copyWith(
                            decoration: item.isCompleted ? TextDecoration.lineThrough : null,
                          ),
                        ),
                      ),
                      InkWell(
                        onTap: () {
                          repository.deleteTomorrowTodo(item.id);
                          setState(() {});
                        },
                        child: const Padding(
                          padding: EdgeInsets.all(4),
                          child: Icon(Icons.close, size: 15, color: Colors.white38),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildCoachingBrainCard(BuildContext context) {
    final log = repository.todayLog;
    final history = repository.dailyHistory;
    final enabledPillars = repository.enabledPillars;
    final totalPillars = repository.totalActivePillarsCount;
    final recoveryClean = repository.recoveryHistory.any((r) => r.dateString == repository.todayString && r.isCleanDay);
    final completedPillars = log.countCompletedPillars(enabledPillars, recoveryClean: recoveryClean);
    final isDoneToday = log.isPillarsCompleted(enabledPillars, recoveryClean: recoveryClean);
    final userName = repository.profile.firstName.isNotEmpty ? repository.profile.firstName : 'Champion';

    String title;
    String body;

    final hasAnyActivityToday = log.pushupReps > 0 ||
        log.handGripReps > 0 ||
        log.dumbbellReps > 0 ||
        log.waterBottles > 0 ||
        log.waterSachets > 0 ||
        log.mentalCheckIn ||
        log.spiritualCheckIn ||
        log.physicalCheckIn ||
        log.recoveryCheckIn ||
        log.pomodoroLogs.isNotEmpty ||
        log.readingMinutes > 0;

    if (history.isEmpty && !hasAnyActivityToday && repository.currentStreak == 0) {
      title = 'System Initialized · Establishing Baseline';
      body = 'Welcome to XLOCK, $userName. You are at Day 0. Your targets are set across your $totalPillars active pillars (${enabledPillars.map((p) => p.toUpperCase()).join(', ')}). Complete your daily targets to activate your streak and unlock dynamic coaching insights.';
    } else if (isDoneToday && totalPillars > 0) {
      title = 'Flawless Execution · 100% Locked In';
      body = 'Outstanding discipline, $userName! All $totalPillars active pillars are completed for today. Your 360° circle is locked in and your streak will advance tomorrow.';
    } else if (completedPillars > 0) {
      final remaining = totalPillars - completedPillars;
      title = 'Progress in Motion ($completedPillars/$totalPillars Pillars)';
      body = 'Solid momentum today, $userName. You have executed $completedPillars of your $totalPillars active pillars. $remaining remaining to complete today\'s circle.';
    } else if (hasAnyActivityToday) {
      final activities = <String>[];
      if (log.pushupReps > 0) activities.add('${log.pushupReps} pushups');
      if (log.handGripReps > 0) activities.add('${log.handGripReps} grips');
      if (log.waterBottles > 0) activities.add('${log.waterBottles} water bottles');
      if (log.pomodoroLogs.isNotEmpty) activities.add('${log.pomodoroLogs.length} focus sessions');
      if (log.readingMinutes > 0) activities.add('${log.readingMinutes}m reading');

      title = 'Active Discipline Underway';
      body = '$userName, you have logged ${activities.join(', ')} today. Complete all your active pillars to lock in today\'s circle.';
    } else {
      title = 'Day in Progress · Awaiting Execution';
      body = '$userName, you have 0 of $totalPillars pillars completed today. Step into your routine and take the first action to build compound momentum.';
    }

    return InkWell(
      onTap: () {
        final eval = CoachEngine.evaluateLog(repository.todayLog, repository: repository);
        showModalBottomSheet(
          context: context,
          backgroundColor: const Color(0xFF14141C),
          isScrollControlled: true,
          shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
          builder: (ctx) => DraggableScrollableSheet(
            initialChildSize: 0.75,
            maxChildSize: 0.92,
            minChildSize: 0.4,
            expand: false,
            builder: (ctx, sc) => Padding(
              padding: const EdgeInsets.all(24),
              child: ListView(
                controller: sc,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(color: AppColors.mental.withOpacity(0.5), borderRadius: BorderRadius.circular(2)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      const Icon(Icons.psychology, color: AppColors.mental, size: 22),
                      const SizedBox(width: 8),
                      Text('AI COACHING INTEL REPORT', style: AppTypography.mono(size: 13, color: AppColors.mental).copyWith(fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(eval.feedbackText, style: AppTypography.body(size: 14).copyWith(height: 1.6)),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        );
      },
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(color: AppColors.surfaceElevated, width: 1.2),
          gradient: LinearGradient(
            colors: [AppColors.surface, AppColors.mental.withOpacity(0.08)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.mental.withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.psychology, color: AppColors.mental, size: 20),
                ),
                const SizedBox(width: 10),
                Text(
                  'COACHING ENGINE ("THE BRAIN")',
                  style: AppTypography.mono(size: 11, color: AppColors.mental).copyWith(
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                Icon(Icons.touch_app, size: 14, color: AppColors.mental.withOpacity(0.7)),
                const SizedBox(width: 4),
                Text('DETAILS', style: AppTypography.mono(size: 10, color: AppColors.mental.withOpacity(0.8))),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              title,
              style: AppTypography.title(size: 15),
            ),
            const SizedBox(height: 6),
            Text(
              body,
              style: AppTypography.body(size: 13, color: AppColors.textMuted).copyWith(height: 1.5),
            ),
          ],
        ),
      ),
    ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.08, end: 0);
  }

  Widget _buildRoutineChecklistPreview(BuildContext context) {
    final items = repository.morningRoutine;
    final completedCount = items.where((i) => i.isCompleted).length;

    return Container(
      padding: const EdgeInsets.all(20),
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
              Row(
                children: [
                  const Icon(Icons.wb_sunny_outlined, color: AppColors.physical, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    'MORNING ROUTINE PREVIEW',
                    style: AppTypography.mono(size: 11, color: AppColors.physical).copyWith(
                      letterSpacing: 1.2,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.physical.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Text(
                  '$completedCount/${items.length} Done',
                  style: AppTypography.mono(size: 11, color: AppColors.physical),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...items.take(4).map((item) {
            return InkWell(
              onTap: () => repository.toggleMorningRoutineItem(item.id),
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    Icon(
                      item.isCompleted ? Icons.check_circle : Icons.circle_outlined,
                      color: item.isCompleted ? AppColors.physical : AppColors.textMuted,
                      size: 22,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        item.title,
                        style: AppTypography.body(
                          size: 14,
                          color: item.isCompleted ? AppColors.textPrimary : AppColors.textPrimary.withOpacity(0.85),
                        ).copyWith(
                          decoration: item.isCompleted ? TextDecoration.lineThrough : null,
                        ),
                      ),
                    ),
                    if (item.hasRepCounter)
                      Text(
                        '${item.currentReps}/${item.targetReps}',
                        style: AppTypography.mono(size: 12, color: AppColors.textMuted),
                      ),
                  ],
                ),
              ),
            );
          }).toList(),
          const SizedBox(height: 12),
          Center(
            child: Text(
              'Switch to the "Schedule" tab to inspect your morning routine.',
              style: AppTypography.body(size: 12, color: AppColors.textMuted),
            ),
          ),
        ],
      ),
    );
  }

  void _showPillarBreakdownModal(BuildContext context, dynamic todayLog) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceElevated,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.hero)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('DAILY PILLAR BREAKDOWN', style: AppTypography.mono(size: 12, color: AppColors.ember)),
                  IconButton(
                    icon: const Icon(Icons.close, color: AppColors.textMuted),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              Text('Today\'s Active Pillars', style: AppTypography.displayBold(size: 22)),
              const SizedBox(height: 8),
              Text(
                'Complete all ${repository.totalActivePillarsCount} enabled pillars today to close the circle. Streak increases by +1 on next day transition.',
                style: AppTypography.body(size: 13, color: AppColors.textMuted),
              ),
              const SizedBox(height: 20),
              if (repository.isPillarEnabled('focus'))
                _buildBreakdownRow(
                  'Focus & Mental',
                  repository.isFocusPillarCompletedToday,
                  AppColors.mental,
                  'Pomodoro session, reading, or intentional check-in logged',
                ),
              if (repository.isPillarEnabled('faith'))
                _buildBreakdownRow(
                  'Faith & Spiritual',
                  repository.isFaithPillarCompletedToday,
                  AppColors.spiritual,
                  'Prayer, Bible reading, or scripture reflection logged',
                ),
              if (repository.isPillarEnabled('body'))
                _buildBreakdownRow(
                  'Body & Physical',
                  repository.isBodyPillarCompletedToday,
                  AppColors.physical,
                  'Workout reps, pushups, water intake, or gym mode logged',
                ),
              if (repository.isPillarEnabled('recovery'))
                _buildBreakdownRow(
                  'Recovery & Clean',
                  repository.isRecoveryPillarCompletedToday,
                  AppColors.recoveryRed,
                  'Daily clean status logged in Recovery layer',
                ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.ember,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.button)),
                  ),
                  child: Text('Got it, keep building', style: AppTypography.title(size: 15, color: Colors.black)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBreakdownRow(String title, bool isDone, Color color, String desc) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: isDone ? color.withOpacity(0.2) : AppColors.surface,
              shape: BoxShape.circle,
            ),
            child: Icon(
              isDone ? Icons.check : Icons.circle_outlined,
              color: isDone ? color : AppColors.textMuted,
              size: 18,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTypography.title(size: 15, color: isDone ? AppColors.textPrimary : AppColors.textMuted)),
                Text(desc, style: AppTypography.body(size: 12, color: AppColors.textMuted)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showQuickSpiritualCheckIn(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceElevated,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.hero)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('QUICK SPIRITUAL CHECK-IN', style: AppTypography.mono(size: 12, color: AppColors.spiritual)),
              const SizedBox(height: 8),
              Text('Have you connected with God today?', style: AppTypography.displayBold(size: 22)),
              const SizedBox(height: 14),
              Text(
                'He loves you and wants you to know him more. Consecrate the day right now.',
                style: AppTypography.body(size: 14, color: AppColors.textPrimary),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        repository.logSpiritualCheckIn(spoken: true, connected: true, closeness: 'closer');
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Spiritual Check-In Logged! +1 to Spiritual Streak.')),
                        );
                      },
                      icon: const Icon(Icons.check, color: Colors.black),
                      label: Text('Yes, Connected', style: AppTypography.title(size: 14, color: Colors.black)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.spiritual,
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.button)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        repository.logSpiritualCheckIn(spoken: false, connected: false, closeness: 'same');
                        Navigator.pop(context);
                      },
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        side: const BorderSide(color: AppColors.textMuted),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.button)),
                      ),
                      child: Text('Not Yet / Need Prayer', style: AppTypography.title(size: 14, color: AppColors.textMuted)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  void _showFullHistoryModal(BuildContext context, {int initialTab = 0}) {
    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          backgroundColor: AppColors.surfaceElevated,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.hero)),
          child: DefaultTabController(
            length: 3,
            initialIndex: initialTab.clamp(0, 2),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('30-DAY LOG HISTORY', style: AppTypography.displayBold(size: 20)),
                  const SizedBox(height: 16),
                  TabBar(
                    labelColor: AppColors.ember,
                    unselectedLabelColor: AppColors.textMuted,
                    indicatorColor: AppColors.ember,
                    tabs: const [
                      Tab(text: 'Pillars'),
                      Tab(text: 'To-Dos'),
                      Tab(text: 'Custom'),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 320,
                    child: TabBarView(
                      children: [
                        // Pillars Tab
                        Builder(
                          builder: (context) {
                            final totalPillars = repository.totalActivePillarsCount;
                            final now = DateTime.now();
                            final past30Logs = List.generate(30, (i) {
                              final d = now.subtract(Duration(days: i));
                              final dStr = DateFormat('yyyy-MM-dd').format(d);
                              return repository.getDailyLogForDate(dStr);
                            });

                            return ListView.builder(
                              itemCount: past30Logs.length,
                              itemBuilder: (context, idx) {
                                final log = past30Logs[idx];
                                final isClean = repository.recoveryHistory.any((r) => r.dateString == log.dateString && r.isCleanDay);
                                final isCompleted = log.isPillarsCompleted(repository.enabledPillars, recoveryClean: isClean);
                                final completedCount = log.countCompletedPillars(repository.enabledPillars, recoveryClean: isClean);
                                final isToday = log.dateString == repository.todayString;

                                return ListTile(
                                  dense: true,
                                  leading: Icon(
                                    isCompleted ? Icons.local_fire_department : (completedCount > 0 ? Icons.check_circle_outline : Icons.circle_outlined),
                                    color: isCompleted ? AppColors.ember : (completedCount > 0 ? const Color(0xFFFF9500) : AppColors.textMuted),
                                    size: 22,
                                  ),
                                  title: Row(
                                    children: [
                                      Text(log.dateString, style: AppTypography.mono(size: 13).copyWith(fontWeight: isToday ? FontWeight.bold : FontWeight.normal)),
                                      if (isToday) ...[
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                          decoration: BoxDecoration(
                                            color: AppColors.ember.withOpacity(0.15),
                                            borderRadius: BorderRadius.circular(4),
                                          ),
                                          child: Text('TODAY', style: AppTypography.mono(size: 9, color: AppColors.ember).copyWith(fontWeight: FontWeight.bold)),
                                        ),
                                      ],
                                    ],
                                  ),
                                  subtitle: Text(
                                    "$completedCount/$totalPillars Pillars Completed${isCompleted ? ' (100% Locked In)' : ''}",
                                    style: AppTypography.body(size: 12, color: isCompleted ? AppColors.ember : AppColors.textMuted),
                                  ),
                                );
                              },
                            );
                          },
                        ),
                        // To-Dos Tab
                        Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: SizedBox(
                                width: double.infinity,
                                child: ElevatedButton.icon(
                                  onPressed: () async {
                                    Navigator.pop(context);
                                    await EveningModals.showTodoModal(context, repository);
                                  },
                                  icon: const Icon(Icons.add, size: 16, color: Colors.black),
                                  label: const Text('+ Add To-Do for Tomorrow', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 13)),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.white,
                                    foregroundColor: Colors.black,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.button)),
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: repository.nextDayTodos.isEmpty 
                                ? Center(child: Text("No To-Dos logged yet.", style: TextStyle(color: AppColors.textMuted)))
                                : ListView.builder(
                                    itemCount: repository.nextDayTodos.length,
                                    itemBuilder: (context, idx) {
                                      final todo = repository.nextDayTodos[idx];
                                      return ListTile(
                                        title: Text(todo.targetDateString, style: AppTypography.mono(size: 14)),
                                        subtitle: Text("${todo.items.length} tasks scheduled.", style: TextStyle(color: AppColors.textMuted)),
                                      );
                                    },
                                  ),
                            ),
                          ],
                        ),
                        // Custom Logs Tab
                        Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: SizedBox(
                                width: double.infinity,
                                child: ElevatedButton.icon(
                                  onPressed: () async {
                                    Navigator.pop(context);
                                    await EveningModals.showCustomLogModal(context, repository);
                                  },
                                  icon: const Icon(Icons.add, size: 16, color: Colors.black),
                                  label: const Text('+ Add Evening Reflection', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 13)),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.white,
                                    foregroundColor: Colors.black,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.button)),
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: repository.customDailyLogsHistory.isEmpty 
                                ? Center(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(Icons.rate_review_outlined, color: Colors.white24, size: 40),
                                        const SizedBox(height: 12),
                                        Text("No evening reflections logged yet.", style: AppTypography.title(size: 14, color: Colors.white60)),
                                        const SizedBox(height: 4),
                                        Text("Tap '+ Add Evening Reflection' to log your day", style: AppTypography.body(size: 12, color: Colors.white30)),
                                      ],
                                    ),
                                  )
                                : ListView.builder(
                                    itemCount: repository.customDailyLogsHistory.length,
                                    itemBuilder: (context, idx) {
                                      final log = repository.customDailyLogsHistory[idx];
                                      return Container(
                                        margin: const EdgeInsets.only(bottom: 12),
                                        padding: const EdgeInsets.all(16),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF1B1B1B),
                                          borderRadius: BorderRadius.circular(14),
                                          border: Border.all(color: Colors.white12),
                                        ),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            // Header: Date & Time Badge
                                            Row(
                                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                              children: [
                                                Row(
                                                  children: [
                                                    Container(
                                                      padding: const EdgeInsets.all(6),
                                                      decoration: BoxDecoration(
                                                        color: const Color(0xFF00E5FF).withValues(alpha: 0.15),
                                                        borderRadius: BorderRadius.circular(8),
                                                      ),
                                                      child: const Icon(Icons.edit_calendar_outlined, color: Color(0xFF00E5FF), size: 16),
                                                    ),
                                                    const SizedBox(width: 8),
                                                    Text(log.dateString, style: AppTypography.title(size: 15, color: Colors.white)),
                                                  ],
                                                ),
                                                Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                                  decoration: BoxDecoration(
                                                    color: const Color(0xFF262626),
                                                    borderRadius: BorderRadius.circular(8),
                                                  ),
                                                  child: Text(
                                                    log.timeString.isNotEmpty ? log.timeString : 'Evening',
                                                    style: AppTypography.mono(size: 11, color: const Color(0xFF00E5FF)).copyWith(fontWeight: FontWeight.bold),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 12),
                                            // Actually Accomplished
                                            Text(
                                              'WHAT WAS ACCOMPLISHED / REFLECTED:',
                                              style: AppTypography.mono(size: 10, color: Colors.white54).copyWith(letterSpacing: 0.8, fontWeight: FontWeight.w700),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              log.actuallyDid.isNotEmpty ? log.actuallyDid : "No reflection recorded.",
                                              style: AppTypography.body(size: 13, color: Colors.white.withValues(alpha: 0.95)).copyWith(height: 1.4),
                                            ),
                                            if (log.planNow.isNotEmpty) ...[
                                              const SizedBox(height: 10),
                                              Text(
                                                'MINDSET & NEXT ACTIONS:',
                                                style: AppTypography.mono(size: 10, color: const Color(0xFFFF9500)).copyWith(letterSpacing: 0.8, fontWeight: FontWeight.w700),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                log.planNow,
                                                style: AppTypography.body(size: 13, color: Colors.white70).copyWith(height: 1.4),
                                              ),
                                            ],
                                          ],
                                        ),
                                      );
                                    },
                                  ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.ember,
                      foregroundColor: Colors.black,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.button)),
                    ),
                    child: Text('Close', style: AppTypography.title(size: 14, color: Colors.black)),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}


