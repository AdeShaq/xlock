import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:alarm/alarm.dart';
import 'package:alarm/utils/alarm_set.dart';
import 'package:audioplayers/audioplayers.dart';
import '../data/app_repository.dart';
import '../widgets/glass_navbar.dart';
import '../widgets/evening_modals.dart';
import '../widgets/flee_overlay.dart';
import '../widgets/morning_lockout_overlay.dart';
import 'home_screen.dart';
import 'focus_screen.dart';
import 'faith_screen.dart';
import 'body_screen.dart';
import 'recovery_screen.dart';
import 'profile_screen.dart';
import 'settings_screen.dart';
import 'onboarding_screen.dart';
import 'schedule_screen.dart';
import 'daily_assessment_screen.dart';
import 'rewards_screen.dart';
import '../widgets/badge_unlocked_modal.dart';

class AppShell extends StatefulWidget {
  final AppRepository repository;
  const AppShell({Key? key, required this.repository}) : super(key: key);

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> with WidgetsBindingObserver {
  int _currentIndex = 0;
  StreamSubscription<AlarmSet>? _alarmSubscription;
  final Set<int> _activeAlarmDialogIds = {};
  DateTime? _lastBackPressTime;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.repository.addListener(_onRepositoryChange);
    widget.repository.newlyUnlockedBadgeNotifier.addListener(_onBadgeUnlockedChange);
    widget.repository.activeActivityModalNotifier.addListener(_onActiveActivityModalChange);

    // Check immediately if there's already an unacknowledged badge waiting
    WidgetsBinding.instance.addPostFrameCallback((_) => _onBadgeUnlockedChange());
    WidgetsBinding.instance.addPostFrameCallback((_) => EveningModals.showIfNeeded(context, widget.repository));
    WidgetsBinding.instance.addPostFrameCallback((_) => _onActiveActivityModalChange());

    // Play Welcome Chime if enabled
    if (widget.repository.schedule.startupSoundEnabled) {
      try {
        final AudioPlayer player = AudioPlayer();
        player.play(AssetSource('sounds/app_welcome.wav')).then((_) {
          player.onPlayerComplete.first.then((_) => player.dispose()).catchError((_) {
            try { player.dispose(); } catch (_) {}
          });
        }).catchError((_) {
          player.dispose();
        });
      } catch (_) {}
    }

    _alarmSubscription = Alarm.ringing.listen((alarmSet) {
      if (mounted) {
        for (final alarm in alarmSet.alarms) {
          if (!_activeAlarmDialogIds.contains(alarm.id)) {
            _activeAlarmDialogIds.add(alarm.id);
            _showAlarmDialog(alarm);
          }
        }
      }
    });
  }

  void _onRepositoryChange() {
    if (mounted) setState(() {});
  }

  void _onActiveActivityModalChange() {
    final modalData = widget.repository.activeActivityModalNotifier.value;
    if (modalData != null && mounted) {
      widget.repository.activeActivityModalNotifier.value = null;
      final desc = modalData['description'] ?? '';
      if (desc.isNotEmpty) {
        _showActivityDetailModal(
          context,
          modalData['title'] ?? 'Activity',
          modalData['time'] ?? '',
          desc,
        );
      }
    }
  }

  void _onBadgeUnlockedChange() {
    final badge = widget.repository.newlyUnlockedBadgeNotifier.value;
    if (badge != null && mounted) {
      // Immediately acknowledge so it doesn't trigger again on restart
      widget.repository.acknowledgeBadge(badge.id);

      BadgeUnlockedModal.show(
        context,
        badge: badge,
        gender: widget.repository.profile.gender,
        userName: widget.repository.profile.firstName,
        onViewRewards: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => RewardsScreen(repository: widget.repository)),
          );
        },
      );
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _alarmSubscription?.cancel();
    widget.repository.removeListener(_onRepositoryChange);
    widget.repository.newlyUnlockedBadgeNotifier.removeListener(_onBadgeUnlockedChange);
    widget.repository.activeActivityModalNotifier.removeListener(_onActiveActivityModalChange);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive || state == AppLifecycleState.detached) {
      widget.repository.saveAll();
      widget.repository.triggerInstantProgressNotification();
    } else if (state == AppLifecycleState.resumed) {
      widget.repository.clearInstantProgressNotification();
      widget.repository.checkDayOnResume();
      widget.repository.syncAllAlarmsAndReminders();
      EveningModals.showIfNeeded(context, widget.repository);
      _onActiveActivityModalChange();
    }
  }

  void _showAlarmDialog(AlarmSettings settings) {
    if (!mounted) return;
    final isRestTimerAlarm = settings.id == 99999;
    final isWakeUpAlarm = settings.id == 1;
    final isReminderAlarm = settings.id >= 9000 && !isRestTimerAlarm;

    if (isReminderAlarm) {
      // Auto-reschedule next occurrence for reminder alarm
      widget.repository.rescheduleNextReminderAlarm(settings.id);
    }

    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF161618),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            settings.notificationSettings.title,
            style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                settings.notificationSettings.body,
                style: const TextStyle(color: Colors.grey, fontSize: 16),
              ),
              if (isWakeUpAlarm) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFF9800).withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFFF9800).withValues(alpha: 0.4)),
                  ),
                  child: const Text(
                    '🌅 Morning Lockout: Disarming starts a 30-minute screen disconnect for morning consecration.',
                    style: TextStyle(color: Color(0xFFFF9800), fontSize: 12),
                  ),
                ),
              ],
            ],
          ),
          actions: [
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () async {
                  await Alarm.stop(settings.id);
                  _activeAlarmDialogIds.remove(settings.id);
                  if (isRestTimerAlarm) {
                    widget.repository.clearGymRestTimer();
                  } else if (isReminderAlarm) {
                    await widget.repository.rescheduleNextReminderAlarm(settings.id);
                  }
                  widget.repository.updateScheduleAnchors();
                  if (isWakeUpAlarm) {
                    widget.repository.triggerMorningLockout(true, durationMinutes: 30);
                  }
                  if (mounted) {
                    if (isWakeUpAlarm && widget.repository.isMorningLockoutActive) {
                      // The lockout sits on the first screen, so close anything open above it.
                      Navigator.popUntil(context, (route) => route.isFirst);
                    } else {
                      Navigator.pop(context);
                    }
                  }

                  final details = widget.repository.getScheduleItemDetailsForAlarm(settings.id, settings.notificationSettings.title);
                  final desc = (details != null && details['description']?.isNotEmpty == true)
                      ? details['description']!
                      : (settings.notificationSettings.body.isNotEmpty ? settings.notificationSettings.body : '');
                  if (desc.isNotEmpty && mounted) {
                    _showActivityDetailModal(
                      context,
                      details?['title'] ?? settings.notificationSettings.title,
                      details?['time'] ?? '',
                      desc,
                    );
                  }
                },
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Color(0xFFD32F2F)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('STOP ALARM', style: TextStyle(color: Color(0xFFD32F2F), fontSize: 14, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        );
      },
    ).then((_) {
        _activeAlarmDialogIds.remove(settings.id);
      }).catchError((e) {
        _activeAlarmDialogIds.remove(settings.id);
      });
    } catch (e) {
      _activeAlarmDialogIds.remove(settings.id);
    }
  }

  void _showActivityDetailModal(BuildContext context, String title, String time, String description) {
    final cleanTitle = title.replaceFirst('🔔', '').trim();
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: const Color(0xFF18181A),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          contentPadding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.amber.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.event_note, color: Colors.amber, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      cleanTitle,
                      style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    if (time.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        time,
                        style: const TextStyle(color: Colors.white60, fontSize: 13, fontFamily: 'Courier'),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white10,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  'WHAT TO DO',
                  style: TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 1.2),
                ),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF222226),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.white12),
                ),
                child: SingleChildScrollView(
                  child: Text(
                    description,
                    style: const TextStyle(color: Colors.white, fontSize: 14, height: 1.5),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: () => Navigator.pop(ctx),
                child: const Text(
                  'CLOSE & PROCEED',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  void _onTripleTapHome() {
    // No-op
  }

  void _openProfile() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => ProfileScreen(repository: widget.repository)),
    );
  }

  void _openSettings() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SettingsScreen(
          repository: widget.repository,
          onRestartOnboarding: () {
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(builder: (_) => OnboardingScreen(repository: widget.repository, isRerun: true)),
            );
          },
        ),
      ),
    );
  }

  Future<void> _callContact() async {
    final phone = widget.repository.schedule.accountabilityContactPhone;
    final uri = Uri.parse('tel:$phone');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.repository.showDailyAssessment) {
      return DailyAssessmentScreen(repository: widget.repository);
    }

    // Dynamic Tabs list based on enabled pillars
    final activeTabs = <String>['home'];
    if (widget.repository.isPillarEnabled('focus')) activeTabs.add('focus');
    if (widget.repository.isPillarEnabled('faith')) activeTabs.add('faith');
    if (widget.repository.isPillarEnabled('body')) activeTabs.add('body');
    if (widget.repository.isPillarEnabled('recovery')) activeTabs.add('recovery');

    if (_currentIndex >= activeTabs.length) {
      _currentIndex = 0;
    }

    final currentTab = activeTabs[_currentIndex];
    Widget bodyWidget;
    switch (currentTab) {
      case 'focus':
        bodyWidget = FocusScreen(repository: widget.repository);
        break;
      case 'faith':
        bodyWidget = FaithScreen(repository: widget.repository);
        break;
      case 'body':
        bodyWidget = BodyScreen(repository: widget.repository);
        break;
      case 'recovery':
        bodyWidget = RecoveryScreen(
          repository: widget.repository,
          onClose: () => setState(() => _currentIndex = 0),
        );
        break;
      case 'home':
      default:
        bodyWidget = HomeScreen(
          repository: widget.repository,
          onOpenProfile: _openProfile,
          onOpenSettings: _openSettings,
          onOpenPINLayer: _onTripleTapHome,
        );
        break;
    }

    final mainApp = Stack(
      children: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 280),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          child: KeyedSubtree(
            key: ValueKey<int>(_currentIndex),
            child: bodyWidget,
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: GlassNavBar(
            currentIndex: _currentIndex,
            onTabSelected: (index) {
              setState(() => _currentIndex = index);
            },
            onTripleTapHome: _onTripleTapHome,
            repository: widget.repository,
          ),
        ),
        if (widget.repository.isFleeAlarmActive)
          Positioned.fill(
            child: FleeAlarmOverlay(
              onDismiss: () {
                widget.repository.triggerFleeAlarm(false);
              },
              onLaunchUrgeSurf: () {
                widget.repository.triggerFleeAlarm(false);
                _onTripleTapHome();
              },
              onCallContact: () {
                widget.repository.triggerFleeAlarm(false);
                _callContact();
              },
              onDoPushups: () {
                widget.repository.triggerFleeAlarm(false);
                final bodyIdx = activeTabs.indexOf('body');
                if (bodyIdx != -1) setState(() => _currentIndex = bodyIdx);
              },
            ),
          ),
      ],
    );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (_currentIndex != 0) {
          setState(() => _currentIndex = 0);
          return;
        }
        final now = DateTime.now();
        if (_lastBackPressTime == null || now.difference(_lastBackPressTime!) > const Duration(seconds: 2)) {
          _lastBackPressTime = now;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Press back again to exit XLOCK'),
              duration: Duration(seconds: 2),
              backgroundColor: Color(0xFF222222),
              behavior: SnackBarBehavior.floating,
            ),
          );
          return;
        }
        SystemNavigator.pop();
      },
      child: Scaffold(
        body: Stack(
          children: [
            PageView(
              children: [
                mainApp,
                ScheduleScreen(repository: widget.repository),
              ],
            ),
            if (widget.repository.isMorningLockoutActive)
              Positioned.fill(
                child: MorningLockoutOverlay(
                  repository: widget.repository,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
