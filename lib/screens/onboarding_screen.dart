import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'dart:io';
import '../utils/platform_info.dart';
import '../theme/app_theme.dart';
import '../data/app_repository.dart';
import '../models/morning_routine.dart';
import '../models/prayer_log.dart';
import 'app_shell.dart';


class OnboardingScreen extends StatefulWidget {
  final AppRepository repository;
  final bool isRerun;

  const OnboardingScreen({
    Key? key,
    required this.repository,
    this.isRerun = false,
  }) : super(key: key);

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  // Controllers for user profile & schedule
  late TextEditingController _nameController;
  late TextEditingController _headlineController;
  late TextEditingController _bioController;
  late TextEditingController _wakeTimeController;
  late TextEditingController _sleepTimeController;
  late TextEditingController _lockInTimeController;
  late TextEditingController _accountabilityPhoneController;

  late TextEditingController _pillarMentalCtrl;
  late TextEditingController _pillarSpiritualCtrl;
  late TextEditingController _pillarPhysicalCtrl;
  late TextEditingController _pillarRecoveryCtrl;

  // Custom items controllers
  final TextEditingController _routineItemController = TextEditingController();
  final TextEditingController _prayerItemController = TextEditingController();
  final TextEditingController _skillItemController = TextEditingController();
  final TextEditingController _bookTitleController = TextEditingController();
  final TextEditingController _bookAuthorController = TextEditingController();
  final TextEditingController _habitTriggerController = TextEditingController();
  final TextEditingController _schedItemTitleController = TextEditingController();
  final TextEditingController _schedItemTimeController = TextEditingController(text: '09:00 AM');

  // Permissions & Profile state
  bool _notifGranted = false;
  bool _dndGranted = false;
  String _gender = 'Male';

  // Body Tracking Opt-In
  bool _trackPushups = false;
  bool _trackHandGrips = false;
  bool _trackDailyReps = false;

  @override
  void initState() {
    super.initState();
    final p = widget.repository.profile;
    final s = widget.repository.schedule;

    _gender = p.gender.isNotEmpty ? p.gender : 'Male';
    _nameController = TextEditingController(text: p.name);
    _headlineController = TextEditingController(text: p.headline);
    _bioController = TextEditingController(text: p.shortBio);
    _wakeTimeController = TextEditingController(text: s.wakeTime);
    _sleepTimeController = TextEditingController(text: s.sleepTime);
    _lockInTimeController = TextEditingController(text: s.lockInTime);
    _accountabilityPhoneController = TextEditingController(text: s.accountabilityContactPhone);

    _pillarMentalCtrl = TextEditingController(text: widget.repository.getPillarTitle('mental'));
    _pillarSpiritualCtrl = TextEditingController(text: widget.repository.getPillarTitle('spiritual'));
    _pillarPhysicalCtrl = TextEditingController(text: widget.repository.getPillarTitle('physical'));
    _pillarRecoveryCtrl = TextEditingController(text: widget.repository.getPillarTitle('recovery'));

    _trackPushups = p.trackPushups;
    _trackHandGrips = p.trackHandGrips;
    _trackDailyReps = p.trackDailyReps;

    _checkPermissions();
  }

  Future<void> _checkPermissions() async {
    _notifGranted = await Permission.notification.isGranted;
    if (mounted) setState(() {});
  }

  void _saveCurrentStepData() {
    final p = widget.repository.profile;
    final s = widget.repository.schedule;

    p.name = _nameController.text.trim().isNotEmpty ? _nameController.text.trim() : p.name;
    p.gender = _gender;
    p.headline = _headlineController.text.trim().isNotEmpty ? _headlineController.text.trim() : p.headline;
    p.shortBio = _bioController.text.trim().isNotEmpty ? _bioController.text.trim() : p.shortBio;

    s.wakeTime = _wakeTimeController.text.trim().isNotEmpty ? _wakeTimeController.text.trim() : s.wakeTime;
    s.sleepTime = _sleepTimeController.text.trim().isNotEmpty ? _sleepTimeController.text.trim() : s.sleepTime;
    s.lockInTime = _lockInTimeController.text.trim().isNotEmpty ? _lockInTimeController.text.trim() : s.lockInTime;
    s.accountabilityContactPhone = _accountabilityPhoneController.text.trim().isNotEmpty ? _accountabilityPhoneController.text.trim() : s.accountabilityContactPhone;

    if (_pillarMentalCtrl.text.trim().isNotEmpty) widget.repository.updatePillarTitle('mental', _pillarMentalCtrl.text);
    if (_pillarSpiritualCtrl.text.trim().isNotEmpty) widget.repository.updatePillarTitle('spiritual', _pillarSpiritualCtrl.text);
    if (_pillarPhysicalCtrl.text.trim().isNotEmpty) widget.repository.updatePillarTitle('physical', _pillarPhysicalCtrl.text);
    if (_pillarRecoveryCtrl.text.trim().isNotEmpty) widget.repository.updatePillarTitle('recovery', _pillarRecoveryCtrl.text);

    widget.repository.updateProfileBioData(
      name: p.name,
      gender: p.gender,
      headline: p.headline,
      shortBio: p.shortBio,
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _headlineController.dispose();
    _bioController.dispose();
    _wakeTimeController.dispose();
    _sleepTimeController.dispose();
    _lockInTimeController.dispose();
    _accountabilityPhoneController.dispose();
    _pillarMentalCtrl.dispose();
    _pillarSpiritualCtrl.dispose();
    _pillarPhysicalCtrl.dispose();
    _pillarRecoveryCtrl.dispose();
    _routineItemController.dispose();
    _prayerItemController.dispose();
    _skillItemController.dispose();
    _bookTitleController.dispose();
    _bookAuthorController.dispose();
    _habitTriggerController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  void _finishAndExitOnboarding() {
    _saveCurrentStepData();
    widget.repository.updateBodyTrackingFlags(
      pushups: _trackPushups,
      handGrips: _trackHandGrips,
      dailyReps: _trackDailyReps,
    );

    // Sync all profile skills into learningSkills so they appear in Learning Commitments
    for (final skill in widget.repository.profile.skills) {
      if (!widget.repository.learningSkills.any((s) => s.name.toLowerCase() == skill.toLowerCase())) {
        widget.repository.addLearningSkill(skill);
      }
    }

    widget.repository.hasSeenOnboarding = true;
    widget.repository.markOnboardingComplete();

    if (widget.isRerun && Navigator.of(context).canPop()) {
      widget.repository.saveAll();
      Navigator.of(context).pop();
    } else {
      widget.repository.saveAll();
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => AppShell(repository: widget.repository)),
        (route) => false,
      );
    }
  }

  void _nextPage() {
    _saveCurrentStepData();
    if (_currentPage == 9) {
      _finishAndExitOnboarding();
    } else {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Column(
          children: [
            // Top Progress Header
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 24, vertical: 14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'XLOCK ONBOARDING (${_currentPage + 1}/10)',
                    style: AppTypography.mono(size: 11, color: AppColors.work).copyWith(
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.0,
                    ),
                  ),
                  TextButton(
                    onPressed: _finishAndExitOnboarding,
                    child: Text(
                      'Skip for Now',
                      style: AppTypography.body(size: 13, color: AppColors.textMuted),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 24),
              child: LinearProgressIndicator(
                value: (_currentPage + 1) / 10.0,
                backgroundColor: AppColors.surfaceElevated,
                valueColor: const AlwaysStoppedAnimation<Color>(AppColors.work),
                minHeight: 4,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            SizedBox(height: 12),

            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const BouncingScrollPhysics(),
                onPageChanged: (idx) {
                  _saveCurrentStepData();
                  setState(() => _currentPage = idx);
                },
                children: [
                  _buildPage1Welcome(),
                  _buildPage2Permissions(),
                  _buildPage3ProfileSetup(),
                  _buildPage4ScheduleSetup(),
                  _buildPage4bBodyTrackingSetup(),
                  _buildPage5ScheduleSetup(),
                  _buildPage6SpiritualSetup(),
                  _buildPage7SkillsSetup(),
                  _buildPage8BooksSetup(),
                  _buildPage9HabitsReady(),
                ],
              ),
            ),

            // Bottom Navigation Bar
            Padding(
              padding: EdgeInsets.all(20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (_currentPage > 0)
                    TextButton.icon(
                      onPressed: () {
                        _pageController.previousPage(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeOutCubic,
                        );
                      },
                      icon: Icon(Icons.arrow_back_ios, size: 14, color: AppColors.textPrimary),
                      label: Text('Back', style: AppTypography.body(color: AppColors.textPrimary)),
                    )
                  else
                    SizedBox(),
                  ElevatedButton(
                    onPressed: _nextPage,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.button),
                      ),
                    ),
                    child: Text(
                      _currentPage == 9 ? 'LOCK IN NOW' : 'Continue',
                      style: AppTypography.title(size: 15, color: Colors.black).copyWith(fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 1. Welcome
  Widget _buildPage1Welcome() {
    return _buildOnboardingContainer(
      icon: Icons.lock_outline,
      iconColor: AppColors.work,
      title: 'WELCOME TO XLOCK',
      subtitle: 'Replacing Willpower with Systems',
      description:
          'XLOCK is built for intentional growth across 3 unbreakable pillars:\n\n'
          '• Physical Discipline · Mental Focus\n'
          '• Spiritual Alignment\n\n'
          'Configure your profile and habits now, or skip to finish setup later in your settings.',
    );
  }

  // 2. System Permissions
  Widget _buildPage2Permissions() {
    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.work.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.security, color: AppColors.work, size: 40),
          ),
          SizedBox(height: 16),
          Text('SYSTEM PERMISSIONS', style: AppTypography.mono(size: 12, color: AppColors.work).copyWith(fontWeight: FontWeight.w700)),
          SizedBox(height: 6),
          Text('Enable Core OS Features', style: AppTypography.displayBold(size: 24)),
          SizedBox(height: 8),
          Text('To run alarms and reminders, enable system permissions below:', style: AppTypography.body(size: 14, color: AppColors.textMuted)),
          SizedBox(height: 20),

          _buildPermissionTile(
            title: 'Notifications & Alarms',
            subtitle: 'Required for hourly pulses, prayer alarms & lock-in blocks',
            icon: Icons.notifications_active,
            isGranted: _notifGranted,
            onRequest: () async {
              final s = await Permission.notification.request();
              setState(() => _notifGranted = s.isGranted);
            },
          ),
          SizedBox(height: 12),
          _buildPermissionTile(
            title: 'Exact Alarms & Schedule',
            subtitle: 'Ensures alarms ring reliably on time',
            icon: Icons.alarm,
            isGranted: true,
            onRequest: () async {
              await openAppSettings();
            },
          ),
          SizedBox(height: 12),
          if (isAndroidDevice)
            _buildPermissionTile(
              title: 'Do Not Disturb (DND) Access',
              subtitle: 'Allows lock-in pulses to sound during critical focus blocks',
              icon: Icons.do_not_disturb_on,
              isGranted: _dndGranted,
              onRequest: () async {
                final s = await Permission.accessNotificationPolicy.request();
                setState(() => _dndGranted = s.isGranted);
              },
            ),
        ],
      ),
    );
  }

  Widget _buildPermissionTile({
    required String title,
    required String subtitle,
    required IconData icon,
    required bool isGranted,
    required VoidCallback onRequest,
  }) {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: AppTheme.innerGlowDecoration(
        glowColor: isGranted ? AppColors.work : AppColors.textMuted,
        borderRadius: 16,
        bgColor: const Color(0xFF14141A),
      ),
      child: Row(
        children: [
          Icon(icon, color: isGranted ? AppColors.work : AppColors.textMuted, size: 28),
          SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTypography.title(size: 15)),
                SizedBox(height: 2),
                Text(subtitle, style: AppTypography.body(size: 12, color: AppColors.textMuted)),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: onRequest,
            style: ElevatedButton.styleFrom(
              backgroundColor: isGranted ? AppColors.surfaceElevated : Colors.white,
              foregroundColor: isGranted ? Colors.white70 : Colors.black,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            ),
            child: Text(
              isGranted ? 'Enabled ✓' : 'Enable',
              style: AppTypography.mono(size: 11, color: isGranted ? Colors.white70 : Colors.black).copyWith(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  // 3. User Details & Profile
  Widget _buildPage3ProfileSetup() {
    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.person_outline, color: AppColors.work, size: 40),
          SizedBox(height: 12),
          Text('PERSONAL PROFILE', style: AppTypography.mono(size: 12, color: AppColors.work).copyWith(fontWeight: FontWeight.w700)),
          SizedBox(height: 6),
          Text('Your Identity & Goals', style: AppTypography.displayBold(size: 24)),
          SizedBox(height: 16),

          _buildInputField('Full Name', _nameController, 'e.g. Alex Johnson'),
          SizedBox(height: 12),
          Text('Gender', style: AppTypography.mono(size: 11, color: AppColors.textMuted).copyWith(fontWeight: FontWeight.w600)),
          SizedBox(height: 6),
          Row(
            children: ['Male', 'Female'].map((g) {
              final isSel = _gender == g;
              return Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _gender = g),
                  child: Container(
                    margin: EdgeInsets.only(right: 8),
                    padding: EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: isSel ? Colors.white : AppColors.surfaceElevated,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: isSel ? Colors.white : Colors.transparent),
                    ),
                    child: Center(
                      child: Text(
                        g,
                        style: AppTypography.title(size: 14, color: isSel ? Colors.black : AppColors.textPrimary).copyWith(fontWeight: isSel ? FontWeight.bold : FontWeight.normal),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          SizedBox(height: 12),
          _buildInputField('Craft / Focus Headline', _headlineController, 'e.g. Full-Stack Developer & Fitness Athlete'),
          SizedBox(height: 12),
          _buildInputField('Short Bio / Vision', _bioController, 'e.g. Building high performance systems and maintaining athletic discipline...', maxLines: 2),
          SizedBox(height: 16),
          SizedBox(height: 16),
          Divider(color: AppColors.surfaceElevated),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.shield_outlined, color: Colors.white, size: 18),
              const SizedBox(width: 8),
              Text('CORE DISCIPLINE PILLARS', style: AppTypography.mono(size: 12, color: Colors.white).copyWith(fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 4),
          Text('Your discipline system is built on these 4 foundational pillars. You can customize their names below:', style: AppTypography.body(size: 12, color: AppColors.textMuted)),
          const SizedBox(height: 14),
          ...[
            {'id': 'mental', 'ctrl': _pillarMentalCtrl},
            {'id': 'spiritual', 'ctrl': _pillarSpiritualCtrl},
            {'id': 'physical', 'ctrl': _pillarPhysicalCtrl},
            {'id': 'recovery', 'ctrl': _pillarRecoveryCtrl},
          ].map((item) {
            final id = item['id'] as String;
            final ctrl = item['ctrl'] as TextEditingController;
            final pillarColor = widget.repository.getPillarColor(id);
            final icon = widget.repository.getPillarIcon(id);
            final desc = widget.repository.getPillarDescription(id);
            final shortTitle = widget.repository.getPillarShortTitle(id);

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: pillarColor.withValues(alpha: 0.35)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: pillarColor.withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(icon, color: pillarColor, size: 20),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              shortTitle.toUpperCase(),
                              style: AppTypography.mono(size: 10, color: pillarColor).copyWith(fontWeight: FontWeight.w800, letterSpacing: 1.1),
                            ),
                            const SizedBox(height: 4),
                            TextField(
                              controller: ctrl,
                              style: AppTypography.title(size: 14, color: Colors.white).copyWith(fontWeight: FontWeight.w700),
                              decoration: const InputDecoration(
                                isDense: true,
                                contentPadding: EdgeInsets.symmetric(vertical: 4),
                                border: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white24)),
                                enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white24)),
                                focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white)),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(desc, style: AppTypography.body(size: 11, color: AppColors.textMuted)),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  // 4. Schedule Engine
  Widget _buildPage4ScheduleSetup() {
    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.schedule, color: AppColors.work, size: 40),
          SizedBox(height: 12),
          Text('SCHEDULE ENGINE', style: AppTypography.mono(size: 12, color: AppColors.work).copyWith(fontWeight: FontWeight.w700)),
          SizedBox(height: 6),
          Text('Daily Time Anchors', style: AppTypography.displayBold(size: 24)),
          SizedBox(height: 8),
          Text('Tap any time anchor below to select exact times using clock picker:', style: AppTypography.body(size: 13, color: AppColors.textMuted)),
          SizedBox(height: 16),

          _buildTimePickerTile('Morning Wake Up Time', _wakeTimeController, Icons.wb_sunny_outlined),
          SizedBox(height: 12),
          _buildTimePickerTile('Night Rest / Sleep Time', _sleepTimeController, Icons.bedtime_outlined),
          SizedBox(height: 12),
          _buildInputField('Accountability Contact Phone', _accountabilityPhoneController, 'e.g. +1 555-0192'),
        ],
      ),
    );
  }

  Widget _buildTimePickerTile(String label, TextEditingController controller, IconData icon) {
    return GestureDetector(
      onTap: () async {
        TimeOfDay initial = const TimeOfDay(hour: 7, minute: 0);
        try {
          final text = controller.text.trim();
          if (text.isNotEmpty) {
            final parts = text.split(' ');
            final timeParts = parts.first.split(':');
            int h = int.parse(timeParts[0]);
            int m = int.parse(timeParts[1]);
            if (parts.length > 1 && parts[1].toUpperCase() == 'PM' && h < 12) h += 12;
            if (parts.length > 1 && parts[1].toUpperCase() == 'AM' && h == 12) h = 0;
            initial = TimeOfDay(hour: h, minute: m);
          }
        } catch (_) {}

        final picked = await showTimePicker(
          context: context,
          initialTime: initial,
          builder: (context, child) {
            return MediaQuery(
              data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: false),
              child: Theme(
                data: AppTheme.darkTheme.copyWith(
                  colorScheme: const ColorScheme.dark(
                    primary: AppColors.work,
                    surface: Color(0xFF1A1A24),
                    onSurface: Colors.white,
                  ),
                ),
                child: child!,
              ),
            );
          },
        );

        if (picked != null) {
          final hour = picked.hourOfPeriod == 0 ? 12 : picked.hourOfPeriod;
          final period = picked.period == DayPeriod.am ? 'AM' : 'PM';
          final minuteStr = picked.minute.toString().padLeft(2, '0');
          setState(() {
            controller.text = '$hour:$minuteStr $period';
          });
        }
      },
      child: Container(
        padding: EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.work.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.work, size: 22),
            SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: AppTypography.mono(size: 11, color: AppColors.textMuted)),
                  SizedBox(height: 4),
                  Text(
                    controller.text.isEmpty ? 'Tap to set time' : controller.text,
                    style: AppTypography.title(size: 16, color: controller.text.isEmpty ? AppColors.textDisabled : AppColors.textPrimary),
                  ),
                ],
              ),
            ),
            Icon(Icons.access_time_filled, color: AppColors.work, size: 20),
          ],
        ),
      ),
    );
  }

  // 4b. Body Tracking Opt-In
  Widget _buildPage4bBodyTrackingSetup() {
    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.physical.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.fitness_center, color: AppColors.physical, size: 40),
          ),
          SizedBox(height: 12),
          Text('BODY TRACKING SETUP', style: AppTypography.mono(size: 12, color: AppColors.physical).copyWith(fontWeight: FontWeight.w700)),
          SizedBox(height: 6),
          Text('Choose What to Track', style: AppTypography.displayBold(size: 24)),
          SizedBox(height: 8),
          Text(
            'Select only what you want to track daily. You can always add or remove from the Body page later.',
            style: AppTypography.body(size: 14, color: AppColors.textMuted),
          ),
          SizedBox(height: 20),

          _buildTrackingToggle(
            icon: Icons.fitness_center,
            title: 'Workout Mode (Gym)',
            subtitle: 'Enable Gym workout splits with exercise GIFs',
            value: widget.repository.gymModeEnabled,
            onChanged: (v) {
              setState(() {
                widget.repository.gymModeEnabled = v;
                widget.repository.saveAll();
              });
            },
          ),
          SizedBox(height: 12),
          _buildTrackingToggle(
            icon: Icons.sports_gymnastics,
            title: 'Pushups',
            subtitle: 'Track daily pushup reps with a progress chart',
            value: _trackPushups,
            onChanged: (v) => setState(() => _trackPushups = v),
          ),
          SizedBox(height: 12),
          _buildTrackingToggle(
            icon: Icons.sports_handball,
            title: 'Hand Grips',
            subtitle: 'Track daily hand grip reps alongside pushups',
            value: _trackHandGrips,
            onChanged: (v) => setState(() => _trackHandGrips = v),
          ),
          SizedBox(height: 12),
          _buildTrackingToggle(
            icon: Icons.fitness_center,
            title: 'Daily Workout Reps',
            subtitle: 'Track dumbbell, squat and ab reps each day',
            value: _trackDailyReps,
            onChanged: (v) => setState(() => _trackDailyReps = v),
          ),
          SizedBox(height: 20),
          Container(
            padding: EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surfaceElevated,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline, color: AppColors.textMuted, size: 18),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'The Body page also has Workout Mode (Gym), Hydration Tracking, Eating Logs and Custom Metrics — available for everyone.',
                    style: AppTypography.body(size: 12, color: AppColors.textMuted),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrackingToggle({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return GestureDetector(
      onTap: () => onChanged(!value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: value ? AppColors.physical.withValues(alpha: 0.12) : AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: value ? AppColors.physical : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: value ? AppColors.physical : AppColors.textMuted, size: 26),
            SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppTypography.title(size: 15, color: value ? AppColors.physical : AppColors.textPrimary)),
                  SizedBox(height: 2),
                  Text(subtitle, style: AppTypography.body(size: 12, color: AppColors.textMuted)),
                ],
              ),
            ),
            Switch(
              value: value,
              onChanged: onChanged,
              activeColor: AppColors.physical,
              activeTrackColor: AppColors.physical.withValues(alpha: 0.3),
            ),
          ],
        ),
      ),
    );
  }

  // 5. Daily Schedule & Timeline Setup
  Widget _buildPage5ScheduleSetup() {
    final customItems = widget.repository.schedule.customScheduleItems;

    void addCustomItem(String title, String time) {
      if (title.trim().isEmpty) return;
      widget.repository.schedule.customScheduleItems.add({
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'title': title.trim(),
        'timeString': time.trim(),
        'time': time.trim(),
        'frequency': 'Daily',
        'desc': 'Scheduled from onboarding',
        'color': 'focusBlue',
      });
      widget.repository.saveAll();
      _schedItemTitleController.clear();
      setState(() {});
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF00E5FF).withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.calendar_month, color: Color(0xFF00E5FF), size: 36),
          ),
          const SizedBox(height: 12),
          Text('DAILY SCHEDULE & TIMELINE', style: AppTypography.mono(size: 12, color: const Color(0xFF00E5FF)).copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text('Build Your Day\'s Rhythm', style: AppTypography.displayBold(size: 24)),
          const SizedBox(height: 8),
          Text(
            'Create your daily routine blocks now or skip and customize later.',
            style: AppTypography.body(size: 13, color: AppColors.textMuted),
          ),
          const SizedBox(height: 16),

          // Prominent Swipe-Right Navigation Banner
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF16202A),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFF00E5FF).withValues(alpha: 0.4), width: 1.2),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.swipe_right_rounded, color: Color(0xFF00E5FF), size: 24),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'HOW TO ACCESS IN APP',
                        style: AppTypography.mono(size: 11, color: const Color(0xFF00E5FF)).copyWith(fontWeight: FontWeight.bold, letterSpacing: 0.8),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Swipe right anytime from the main Home dashboard (or tap the Schedule tab) to access your full 24-hour visual schedule timeline!',
                        style: AppTypography.body(size: 12, color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Quick Presets
          Text('QUICK SCHEDULE PRESETS (TAP TO ADD):', style: AppTypography.mono(size: 11, color: Colors.white70).copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              {'title': 'Deep Work Block', 'time': '09:00 AM'},
              {'title': 'Gym & Training', 'time': '05:00 PM'},
              {'title': 'Book Reading Session', 'time': '08:30 PM'},
              {'title': 'Night Reflection & Prayer', 'time': '10:00 PM'},
            ].map((preset) {
              final isAlreadyAdded = customItems.any((it) => it['title'] == preset['title']);
              return ActionChip(
                backgroundColor: isAlreadyAdded ? const Color(0xFF00E5FF).withValues(alpha: 0.2) : AppColors.surfaceElevated,
                side: BorderSide(color: isAlreadyAdded ? const Color(0xFF00E5FF) : Colors.white12),
                avatar: Icon(isAlreadyAdded ? Icons.check : Icons.add, size: 14, color: isAlreadyAdded ? const Color(0xFF00E5FF) : Colors.white70),
                label: Text('${preset['title']} (${preset['time']})', style: TextStyle(fontSize: 11, color: isAlreadyAdded ? const Color(0xFF00E5FF) : Colors.white)),
                onPressed: () {
                  if (!isAlreadyAdded) {
                    addCustomItem(preset['title']!, preset['time']!);
                  }
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 18),

          // Custom Schedule Item Creator
          Text('ADD CUSTOM TIMELINE ITEM:', style: AppTypography.mono(size: 11, color: Colors.white70).copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          TextField(
            controller: _schedItemTitleController,
            style: AppTypography.body(size: 14),
            decoration: InputDecoration(
              hintText: 'Activity title (e.g. Masterclass / Evening Walk)...',
              filled: true,
              fillColor: AppColors.surfaceElevated,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _buildTimePickerTile('Time', _schedItemTimeController, Icons.access_time),
              ),
              const SizedBox(width: 10),
              ElevatedButton(
                onPressed: () => addCustomItem(_schedItemTitleController.text, _schedItemTimeController.text),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('+ ADD', style: TextStyle(color: Colors.black, fontWeight: FontWeight.w800, fontSize: 13)),
              ),
            ],
          ),
          const SizedBox(height: 16),

          if (customItems.isNotEmpty) ...[
            Text('CURRENT TIMELINE BLOCKS (${customItems.length}):', style: AppTypography.mono(size: 11, color: AppColors.textMuted)),
            const SizedBox(height: 8),
            ...customItems.map((item) {
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(color: AppColors.surfaceElevated, borderRadius: BorderRadius.circular(10)),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.schedule, size: 16, color: Color(0xFF00E5FF)),
                        const SizedBox(width: 8),
                        Text(item['title'] ?? '', style: AppTypography.title(size: 14)),
                      ],
                    ),
                    Row(
                      children: [
                        Text(item['timeString'] ?? item['time'] ?? '', style: AppTypography.mono(size: 12, color: Colors.white70)),
                        const SizedBox(width: 6),
                        IconButton(
                          icon: const Icon(Icons.close, size: 16, color: AppColors.textMuted),
                          constraints: const BoxConstraints(),
                          padding: const EdgeInsets.all(4),
                          onPressed: () {
                            customItems.remove(item);
                            widget.repository.saveAll();
                            setState(() {});
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }),
          ],

          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: TextButton(
              onPressed: _nextPage,
              child: Text(
                'Skip & Set Up Later in App →',
                style: AppTypography.mono(size: 12, color: AppColors.textMuted).copyWith(decoration: TextDecoration.underline),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 6. Spiritual Setup
  Widget _buildPage6SpiritualSetup() {
    final prayers = widget.repository.prayerRequests;
    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.auto_awesome, color: AppColors.work, size: 40),
          SizedBox(height: 12),
          Text('SPIRITUAL & PRAYER', style: AppTypography.mono(size: 12, color: AppColors.work).copyWith(fontWeight: FontWeight.w700)),
          SizedBox(height: 6),
          Text('Prayer Requests & Focus', style: AppTypography.displayBold(size: 24)),
          SizedBox(height: 14),

          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _prayerItemController,
                  style: AppTypography.body(size: 14),
                  decoration: InputDecoration(
                    hintText: 'Add prayer target (e.g. Family clarity)...',
                    filled: true,
                    fillColor: AppColors.surfaceElevated,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  ),
                ),
              ),
              SizedBox(width: 10),
              ElevatedButton(
                onPressed: () {
                  if (_prayerItemController.text.trim().isNotEmpty) {
                    prayers.insert(0, PrayerRequest(
                      id: DateTime.now().millisecondsSinceEpoch.toString(),
                      requestText: _prayerItemController.text.trim(),
                      dateAdded: DateTime.now(),
                    ));
                    widget.repository.saveAll();
                    _prayerItemController.clear();
                    setState(() {});
                  }
                },
                style: ElevatedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: Colors.black, padding: const EdgeInsets.all(16)),
                child: const Icon(Icons.add, color: Colors.black),
              ),
            ],
          ),
          SizedBox(height: 16),
          ...prayers.map((item) {
            return Container(
              margin: EdgeInsets.only(bottom: 8),
              padding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(color: AppColors.surfaceElevated, borderRadius: BorderRadius.circular(10)),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(item.requestText, style: AppTypography.body(size: 14)),
                  IconButton(
                    icon: Icon(Icons.close, size: 18, color: AppColors.textMuted),
                    onPressed: () {
                      prayers.removeWhere((p) => p.id == item.id);
                      widget.repository.saveAll();
                      setState(() {});
                    },
                  ),
                ],
              ),
            );
          }).toList(),
        ],
      ),
    );
  }

  // 7. Skills Setup
  Widget _buildPage7SkillsSetup() {
    final skills = widget.repository.profile.skills;
    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.code, color: AppColors.work, size: 40),
          SizedBox(height: 12),
          Text('SKILLS TO TRACK', style: AppTypography.mono(size: 12, color: AppColors.work).copyWith(fontWeight: FontWeight.w700)),
          SizedBox(height: 6),
          Text('Craft & Learning Goals', style: AppTypography.displayBold(size: 24)),
          SizedBox(height: 14),

          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _skillItemController,
                  style: AppTypography.body(size: 14),
                  decoration: InputDecoration(
                    hintText: 'Add skill (e.g. Flutter Architecture)...',
                    filled: true,
                    fillColor: AppColors.surfaceElevated,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  ),
                ),
              ),
              SizedBox(width: 10),
              ElevatedButton(
                onPressed: () {
                  final text = _skillItemController.text.trim();
                  if (text.isNotEmpty) {
                    skills.add(text);
                    widget.repository.addLearningSkill(text);
                    _skillItemController.clear();
                    setState(() {});
                  }
                },
                style: ElevatedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: Colors.black, padding: const EdgeInsets.all(16)),
                child: const Icon(Icons.add, color: Colors.black),
              ),
            ],
          ),
          SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: skills.map((sk) {
              return Chip(
                label: Text(sk, style: AppTypography.body(size: 12)),
                backgroundColor: AppColors.surfaceElevated,
                onDeleted: () {
                  skills.remove(sk);
                  widget.repository.learningSkills.removeWhere((s) => s.name.toLowerCase() == sk.toLowerCase());
                  widget.repository.saveAll();
                  setState(() {});
                },
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  // 8. Books Setup
  Widget _buildPage8BooksSetup() {
    final bookTracker = widget.repository.bookTracker;
    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.menu_book, color: AppColors.work, size: 40),
          SizedBox(height: 12),
          Text('READING LIST', style: AppTypography.mono(size: 12, color: AppColors.work).copyWith(fontWeight: FontWeight.w700)),
          SizedBox(height: 6),
          Text('Book & Reading Goal', style: AppTypography.displayBold(size: 24)),
          SizedBox(height: 14),

          _buildInputField('Current Book Title', _bookTitleController, 'e.g. Atomic Habits'),
          SizedBox(height: 8),
          _buildInputField('Target Daily Minutes', _bookAuthorController, 'e.g. 30'),
          SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () {
                if (_bookTitleController.text.trim().isNotEmpty) {
                  bookTracker.title = _bookTitleController.text.trim();
                  bookTracker.currentTargetMinutes = int.tryParse(_bookAuthorController.text.trim()) ?? 30;
                  widget.repository.saveAll();
                  setState(() {});
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Reading goal updated!'), duration: Duration(milliseconds: 1500)),
                  );
                }
              },
              icon: const Icon(Icons.check, color: Colors.black),
              label: Text('Save Reading Target', style: AppTypography.title(size: 14, color: Colors.black).copyWith(fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: Colors.black, padding: const EdgeInsets.symmetric(vertical: 14)),
            ),
          ),
          SizedBox(height: 16),
          if (bookTracker.title != null && bookTracker.title!.isNotEmpty)
            Container(
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(color: AppColors.surfaceElevated, borderRadius: BorderRadius.circular(12)),
              child: Row(
                children: [
                  Icon(Icons.book, color: AppColors.work),
                  SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(bookTracker.title!, style: AppTypography.title(size: 15)),
                      Text('${bookTracker.currentTargetMinutes} mins/day goal', style: AppTypography.body(size: 12, color: AppColors.textMuted)),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  // 9. Habits to Quit / Ready
  Widget _buildPage9HabitsReady() {
    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.rocket_launch, color: AppColors.work, size: 40),
          SizedBox(height: 12),
          Text('HABITS TO QUIT & READY', style: AppTypography.mono(size: 12, color: AppColors.work).copyWith(fontWeight: FontWeight.w700)),
          SizedBox(height: 6),
          Text('Lock In Your Growth', style: AppTypography.displayBold(size: 24)),
          SizedBox(height: 14),

          _buildInputField('Habit to Quit / Trigger to Avoid', _habitTriggerController, 'e.g. Late night doom-scrolling'),
          SizedBox(height: 20),
          Container(
            padding: EdgeInsets.all(18),
            decoration: AppTheme.innerGlowDecoration(glowColor: AppColors.work, borderRadius: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('YOUR SYSTEM IS READY', style: AppTypography.mono(size: 12, color: AppColors.work).copyWith(fontWeight: FontWeight.w700)),
                SizedBox(height: 8),
                Text('All parameters, schedules, routines, and custom goals are configured and ready.', style: AppTypography.body(size: 14)),
                SizedBox(height: 12),
                Text('Tap "LOCK IN NOW" below to enter your dashboard.', style: AppTypography.body(size: 13, color: AppColors.textMuted)),
              ],
            ),
          ),
          SizedBox(height: 24),
          Center(
            child: Column(
              children: [
                Text('🙏 Credits to GOD for Inspiration', style: AppTypography.mono(size: 11, color: AppColors.textMuted).copyWith(fontWeight: FontWeight.bold)),
                SizedBox(height: 4),
                Text('© XLOCK 2026 · All Rights Reserved', style: AppTypography.mono(size: 10, color: AppColors.textMuted)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // UI Helpers
  Widget _buildInputField(String label, TextEditingController controller, String hint, {int maxLines = 1}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTypography.mono(size: 11, color: AppColors.textMuted).copyWith(fontWeight: FontWeight.w600)),
        SizedBox(height: 6),
        TextField(
          controller: controller,
          maxLines: maxLines,
          style: AppTypography.body(size: 14),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: AppTypography.body(size: 13, color: AppColors.textDisabled),
            filled: true,
            fillColor: AppColors.surfaceElevated,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
          ),
        ),
      ],
    );
  }

  Widget _buildOnboardingContainer({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required String description,
  }) {
    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: iconColor, size: 44),
          ),
          SizedBox(height: 20),
          Text(title, style: AppTypography.mono(size: 12, color: iconColor).copyWith(fontWeight: FontWeight.w700)),
          SizedBox(height: 6),
          Text(subtitle, style: AppTypography.displayBold(size: 24)),
          SizedBox(height: 16),
          Text(
            description,
            style: AppTypography.body(size: 15, color: AppColors.textPrimary).copyWith(height: 1.5),
          ),
        ],
      ),
    );
  }
}


