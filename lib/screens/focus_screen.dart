import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:alarm/alarm.dart';
import 'package:alarm/model/alarm_settings.dart';
import 'package:alarm/model/volume_settings.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';
import '../data/app_repository.dart';
import '../models/skill_tracker.dart';
import 'package:kiosk_mode/kiosk_mode.dart';
import 'package:alarm/model/notification_settings.dart';
import 'package:audioplayers/audioplayers.dart';

const dndChannel = MethodChannel('com.shadrach.xlock/dnd');

class FocusScreen extends StatefulWidget {
  final AppRepository repository;

  const FocusScreen({Key? key, required this.repository}) : super(key: key);

  @override
  State<FocusScreen> createState() => _FocusScreenState();
}

class _FocusScreenState extends State<FocusScreen> with WidgetsBindingObserver {
  final ScrollController _mainScrollController = ScrollController();

  void _startPomodoroForReading() {
    final bookTitle = widget.repository.bookTracker.title ?? 'Book Reading';
    setState(() {
      _currentPurpose = 'Reading: $bookTitle';
      _selectedMinutes = 25;
      _secondsRemaining = 25 * 60;
    });
    if (_mainScrollController.hasClients) {
      _mainScrollController.animateTo(0, duration: const Duration(milliseconds: 500), curve: Curves.easeInOut);
    }
    _startTimer();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('🍅 Started 25m Focus Block for "$bookTitle"!'),
        duration: const Duration(seconds: 2),
      ),
    );
  }
  int _selectedMinutes = 25;
  int _secondsRemaining = 25 * 60;
  Timer? _timer;
  bool _isRunning = false;
  String _currentPurpose = 'Deep Work';

  bool _isReadingTimerRunning = false;
  Timer? _readingTimer;
  int _elapsedReadingSeconds = 0;
  
  final TextEditingController _quickLogMinutesCtrl = TextEditingController();
  final TextEditingController _quickLogPagesCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadState();
  }

  Future<void> _loadState() async {
    final prefs = await SharedPreferences.getInstance();
    final endTimeStr = prefs.getString('focusEndTime');
    if (endTimeStr != null) {
      final endTime = DateTime.parse(endTimeStr);
      final now = DateTime.now();
      if (endTime.isAfter(now)) {
        setState(() {
          _secondsRemaining = endTime.difference(now).inSeconds;
          _selectedMinutes = prefs.getInt('focusSelectedMinutes') ?? 25;
          _isRunning = true;
        });
        _startTimer(resume: true);
      } else {
        prefs.remove('focusEndTime');
        // Timer finished while app was closed
        setState(() {
          _secondsRemaining = 0;
          _isRunning = false;
        });
        widget.repository.logMentalFocusSession(
          
          
          
        );
      }
    }
  }

  void _exitFocusModeState() async {
    setState(() => _isRunning = false);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('focusEndTime');
    await prefs.remove('focusPurpose');
    await Alarm.stop(999);
    try { await stopKioskMode(); } catch (_) {}
    try { await dndChannel.invokeMethod('setInterruptionFilterAll'); } catch (_) {}
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _isRunning) {
      _loadState();
    }
  }

  void _startTimer({bool resume = false}) async {
    if (_isRunning && !resume) return;
    setState(() => _isRunning = true);
    
    try { await startKioskMode(); } catch (_) {}
    try { await dndChannel.invokeMethod('setInterruptionFilterNone'); } catch (_) {}
    
    final prefs = await SharedPreferences.getInstance();
    if (!resume) {
      final endTime = DateTime.now().add(Duration(seconds: _secondsRemaining));
      await prefs.setString('focusEndTime', endTime.toIso8601String());
      await prefs.setInt('focusSelectedMinutes', _selectedMinutes);
      await prefs.setString('focusPurpose', _currentPurpose);
      
      // Schedule Alarm
      final alarmSettings = AlarmSettings(
        id: 999, // Unique ID for focus timer
        dateTime: endTime,
        assetAudioPath: 'assets/sounds/flee_alarm.wav',
        loopAudio: false,
        vibrate: true,
        volumeSettings: VolumeSettings.fade(
          volume: widget.repository.schedule.customAlarmVolume,
          fadeDuration: const Duration(seconds: 3),
          volumeEnforced: true,
        ),
        notificationSettings: NotificationSettings(
          title: 'Focus Session Completed!',
          body: 'Your $_selectedMinutes-minute focus session on "$_currentPurpose" has finished.',
          stopButton: 'STOP',
        ),
        warningNotificationOnKill: false,
      );
      await Alarm.set(alarmSettings: alarmSettings);
    }

    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) async {
      if (_secondsRemaining > 0) {
        setState(() => _secondsRemaining--);
      } else {
        _timer?.cancel();
        _exitFocusModeState();
        widget.repository.logMentalFocusSession(
          
          
          
        );

        // Ring Completion Alarm Sound
        try {
          final player = AudioPlayer();
          await player.play(AssetSource('sounds/timer_beep.wav'));
        } catch (_) {}

        if (mounted) {
          showDialog(
            context: context,
            builder: (ctx) => AlertDialog(
              backgroundColor: AppColors.surface,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: Row(
                children: [
                  Icon(Icons.check_circle, color: AppColors.mental, size: 28),
                  SizedBox(width: 10),
                  Text('TIME UP! 🎯', style: AppTypography.displayBold(size: 20, color: AppColors.mental)),
                ],
              ),
              content: Text(
                'Great job! Your $_selectedMinutes-minute session on "$_currentPurpose" is complete and logged in your history.',
                style: AppTypography.body(size: 14),
              ),
              actions: [
                ElevatedButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.mental),
                  child: Text('LOGGED & DONE', style: AppTypography.title(size: 13, color: Colors.black)),
                ),
              ],
            ),
          );
        }
      }
    });
  }

  void _showRecoveryPinDialog(VoidCallback onSuccess) {
    final TextEditingController pinCtrl = TextEditingController();
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppColors.surfaceElevated,
          title: Text('EMERGENCY EXIT', style: AppTypography.displayBold(size: 20, color: AppColors.calmRed)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Enter recovery PIN to exit Kiosk Mode early.', style: AppTypography.body(size: 14)),
              SizedBox(height: 16),
              TextField(
                controller: pinCtrl,
                keyboardType: TextInputType.number,
                obscureText: true,
                style: AppTypography.mono(size: 24),
                decoration: const InputDecoration(hintText: 'PIN'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Cancel', style: AppTypography.title(size: 14, color: AppColors.textMuted)),
            ),
            TextButton(
              onPressed: () {
                if (pinCtrl.text == widget.repository.profile.recoveryPin) {
                  Navigator.pop(context);
                  onSuccess();
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Invalid PIN')));
                }
              },
              child: Text('Unlock', style: AppTypography.title(size: 14, color: AppColors.calmRed)),
            ),
          ],
        );
      },
    );
  }

  void _pauseTimer() async {
    _showRecoveryPinDialog(() {
      _timer?.cancel();
      _exitFocusModeState();
    });
  }

  void _resetTimer(int minutes) async {
    if (_isRunning) {
      _showRecoveryPinDialog(() {
        _timer?.cancel();
        _exitFocusModeState();
        setState(() {
          _selectedMinutes = minutes;
          _secondsRemaining = minutes * 60;
        });
      });
    } else {
      setState(() {
        _selectedMinutes = minutes;
        _secondsRemaining = minutes * 60;
      });
    }
  }

  void _showFocusSetupModal() {
    final TextEditingController purposeCtrl = TextEditingController(text: _currentPurpose);
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceElevated,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom, left: 24, right: 24, top: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('FOCUS SETUP', style: AppTypography.mono(size: 12, color: AppColors.mental)),
              SizedBox(height: 12),
              TextField(
                controller: purposeCtrl,
                style: AppTypography.title(size: 16),
                decoration: InputDecoration(
                  labelText: 'Session Purpose',
                  labelStyle: AppTypography.body(size: 12, color: AppColors.textMuted),
                  enabledBorder: const UnderlineInputBorder(borderSide: BorderSide(color: AppColors.textMuted)),
                  focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: AppColors.mental)),
                ),
              ),
              SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    setState(() {
                      _currentPurpose = purposeCtrl.text.isNotEmpty ? purposeCtrl.text : 'Deep Work';
                    });
                    Navigator.pop(context);
                    _startTimer();
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.mental, padding: EdgeInsets.symmetric(vertical: 16)),
                  child: Text('Enter Kiosk Mode & Start Timer', style: AppTypography.title(size: 15, color: AppColors.bg)),
                ),
              ),
              SizedBox(height: 24),
            ],
          ),
        );
      },
    );
  }

  /// Show the +1% confirmation modal requiring journal entry
  void _showSkillIncrementDialog(LearningSkill skill) {
    final TextEditingController journalCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          backgroundColor: AppColors.surfaceElevated,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 12, height: 12,
                      decoration: BoxDecoration(color: skill.color, shape: BoxShape.circle),
                    ),
                    SizedBox(width: 8),
                    Expanded(child: Text(skill.name.toUpperCase(), style: AppTypography.mono(size: 12, color: skill.color).copyWith(fontWeight: FontWeight.w700))),
                  ],
                ),
                SizedBox(height: 6),
                Text('${skill.progressPercent}% → ${(skill.progressPercent + 1).clamp(0, 100)}%', style: AppTypography.displayBold(size: 20)),
                SizedBox(height: 16),
                Text('What did you learn or do today? Write in your physical journal first, then confirm below.', style: AppTypography.body(size: 13, color: AppColors.textMuted)),
                SizedBox(height: 12),
                TextField(
                  controller: journalCtrl,
                  maxLines: 3,
                  style: AppTypography.body(size: 14),
                  decoration: InputDecoration(
                    hintText: 'e.g. Completed chapter 3 on recursion',
                    hintStyle: AppTypography.body(size: 13, color: AppColors.textMuted),
                    filled: true,
                    fillColor: AppColors.surface,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  ),
                ),
                SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: Text('Cancel', style: AppTypography.title(size: 14, color: AppColors.textMuted)),
                      ),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          if (journalCtrl.text.trim().isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Please write what you learned before confirming.')),
                            );
                            return;
                          }
                          final success = widget.repository.incrementSkillProgress(skill.id, journalCtrl.text.trim());
                          Navigator.pop(context);
                          if (success) {
                            setState(() {});
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('🎯 ${skill.name}: +1% logged! Level: ${skill.levelTag} (${skill.progressPercent}%)')),
                            );
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('⚠️ Daily limit reached! You can only log +1% per skill per day.')),
                            );
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: skill.color,
                          padding: EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        child: Text('Confirm +1%', style: AppTypography.title(size: 14, color: AppColors.bg)),
                      ),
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

  /// Show skill history
  void _showSkillHistory(LearningSkill skill) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceElevated,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.6,
          maxChildSize: 0.85,
          minChildSize: 0.3,
          builder: (context, scrollController) {
            return Padding(
              padding: EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: AppColors.textMuted, borderRadius: BorderRadius.circular(2)))),
                  SizedBox(height: 16),
                  Row(
                    children: [
                      Container(width: 10, height: 10, decoration: BoxDecoration(color: skill.color, shape: BoxShape.circle)),
                      SizedBox(width: 8),
                      Text('${skill.name} — ${skill.progressPercent}%', style: AppTypography.title(size: 16)),
                    ],
                  ),
                  SizedBox(height: 16),
                  Expanded(
                    child: skill.logs.isEmpty
                        ? Center(child: Text('No progress logged yet', style: AppTypography.body(size: 14, color: AppColors.textMuted)))
                        : ListView.builder(
                            controller: scrollController,
                            itemCount: skill.logs.length,
                            itemBuilder: (context, index) {
                              final log = skill.logs[skill.logs.length - 1 - index]; // latest first
                              final dt = DateTime.tryParse(log.dateTimeIso);
                              final dateStr = dt != null ? '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}' : log.dateTimeIso;
                              return Container(
                                margin: EdgeInsets.only(bottom: 10),
                                padding: EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(dateStr, style: AppTypography.mono(size: 11, color: AppColors.textMuted)),
                                    SizedBox(height: 4),
                                    Text(log.journalNote, style: AppTypography.body(size: 14)),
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

  void _showDailySkillSelectorModal() {
    final allSkills = widget.repository.learningSkills;
    final Set<String> tempSelected = Set.from(widget.repository.todaySelectedSkillIds);

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceElevated,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.tune, color: AppColors.mental, size: 20),
                          SizedBox(width: 8),
                          Text('TODAY\'S FOCUS SKILLS COMMITMENT', style: AppTypography.mono(size: 12, color: AppColors.mental).copyWith(fontWeight: FontWeight.w700)),
                        ],
                      ),
                      IconButton(icon: Icon(Icons.close), onPressed: () => Navigator.pop(context)),
                    ],
                  ),
                  SizedBox(height: 8),
                  Text('Select which skills you commit to practicing today. Unselected skills stay hidden until tomorrow for a neat, compact workspace.', style: AppTypography.body(size: 13, color: AppColors.textMuted)),
                  SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        _showAddSkillDialog();
                      },
                      icon: Icon(Icons.add, color: AppColors.mental, size: 18),
                      label: Text('➕ ADD NEW LEARNING COMMITMENT', style: AppTypography.title(size: 13, color: AppColors.mental)),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: AppColors.mental, width: 1.5),
                        padding: EdgeInsets.symmetric(vertical: 10),
                      ),
                    ),
                  ),
                  SizedBox(height: 16),
                  Flexible(
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: allSkills.length,
                      itemBuilder: (context, index) {
                        final skill = allSkills[index];
                        final isSel = tempSelected.contains(skill.id);
                        return CheckboxListTile(
                          value: isSel,
                          activeColor: skill.color,
                          title: Row(
                            children: [
                              Container(width: 8, height: 8, decoration: BoxDecoration(color: skill.color, shape: BoxShape.circle)),
                              SizedBox(width: 8),
                              Expanded(child: Text(skill.name, style: AppTypography.title(size: 14))),
                              Container(
                                padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: skill.levelTagColor.withOpacity(0.18),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(skill.levelTag, style: AppTypography.mono(size: 9, color: skill.levelTagColor).copyWith(fontWeight: FontWeight.w700)),
                              ),
                            ],
                          ),
                          onChanged: (val) {
                            setModalState(() {
                              if (val == true) {
                                tempSelected.add(skill.id);
                              } else {
                                tempSelected.remove(skill.id);
                              }
                            });
                          },
                        );
                      },
                    ),
                  ),
                  SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        if (tempSelected.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Please select at least 1 skill for today.')),
                          );
                          return;
                        }
                        widget.repository.setTodaySelectedSkills(tempSelected.toList());
                        Navigator.pop(context);
                        setState(() {});
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.mental,
                        padding: EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Text('Confirm Today\'s Commitments (${tempSelected.length})', style: AppTypography.title(size: 14, color: AppColors.bg)),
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

  void _showAddSkillDialog() {
    final nameCtrl = TextEditingController();
    int selectedColorValue = 0xFF00FF88;
    final colorOptions = [
      0xFF00FF88, 0xFF00F0FF, 0xFFFF0055, 0xFFFFB700, 0xFF9D00FF,
      0xFFFF5500, 0xFF00FFCC, 0xFFFF00D4, 0xFF39FF14, 0xFFFFD700,
    ];

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return Dialog(
              backgroundColor: AppColors.surfaceElevated,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('ADD NEW SKILL', style: AppTypography.mono(size: 12, color: AppColors.mental).copyWith(fontWeight: FontWeight.w700)),
                    SizedBox(height: 16),
                    TextField(
                      controller: nameCtrl,
                      style: AppTypography.title(size: 16),
                      decoration: InputDecoration(
                        hintText: 'Skill name (e.g. Piano)',
                        hintStyle: AppTypography.body(size: 14, color: AppColors.textMuted),
                        filled: true,
                        fillColor: AppColors.surface,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                      ),
                    ),
                    SizedBox(height: 16),
                    Text('Pick a color', style: AppTypography.body(size: 12, color: AppColors.textMuted)),
                    SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: colorOptions.map((c) {
                        final isSel = selectedColorValue == c;
                        return GestureDetector(
                          onTap: () => setDialogState(() => selectedColorValue = c),
                          child: Container(
                            width: 32, height: 32,
                            decoration: BoxDecoration(
                              color: Color(c),
                              shape: BoxShape.circle,
                              border: isSel ? Border.all(color: AppColors.textPrimary, width: 3) : null,
                            ),
                          ),
                        );
                      }).toList(),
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
                            if (nameCtrl.text.trim().isNotEmpty) {
                              widget.repository.addLearningSkill(nameCtrl.text.trim(), selectedColorValue);
                              Navigator.pop(context);
                              setState(() {});
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Color(selectedColorValue),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          child: Text('Add Skill', style: AppTypography.title(size: 14, color: AppColors.bg)),
                        ),
                      ],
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

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _readingTimer?.cancel();
    _quickLogMinutesCtrl.dispose();
    _quickLogPagesCtrl.dispose();
    super.dispose();
  }

  String get _timeString {
    final mins = (_secondsRemaining ~/ 60).toString().padLeft(2, '0');
    final secs = (_secondsRemaining % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  String get _formattedReadingTime {
    final mins = (_elapsedReadingSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (_elapsedReadingSeconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  void _startReadingTimer() {
    setState(() {
      _isReadingTimerRunning = true;
      _elapsedReadingSeconds = 0;
    });
    _readingTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        _elapsedReadingSeconds++;
      });
    });
  }

  void _stopReadingTimer() {
    if (!_isReadingTimerRunning) return;
    _readingTimer?.cancel();
    final minsRead = (_elapsedReadingSeconds / 60).ceil();
    final elapsedSecs = _elapsedReadingSeconds;
    
    setState(() {
      _isReadingTimerRunning = false;
      _elapsedReadingSeconds = 0;
    });

    if (elapsedSecs >= 30) {
      final actualMins = minsRead < 1 ? 1 : minsRead;
      _showPagesPromptAfterTimer(actualMins);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Session under 30 seconds, not recorded.')),
      );
    }
  }

  void _showPagesPromptAfterTimer(int minsRead) {
    final pagesCtrl = TextEditingController(text: '0');
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: AppColors.surfaceElevated,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Reading Timer Finished', style: AppTypography.title(size: 16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('You read for $minsRead minute${minsRead > 1 ? "s" : ""}!', style: AppTypography.body(size: 14, color: AppColors.mental)),
            const SizedBox(height: 12),
            TextField(
              controller: pagesCtrl,
              keyboardType: TextInputType.number,
              style: AppTypography.body(size: 14),
              decoration: const InputDecoration(labelText: 'How many pages did you read?'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              widget.repository.logBookReading(minsRead, 0);
              Navigator.pop(c);
              setState(() {});
            },
            child: Text('Skip Pages', style: TextStyle(color: AppColors.textMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.mental),
            onPressed: () {
              final pages = int.tryParse(pagesCtrl.text) ?? 0;
              widget.repository.logBookReading(minsRead, pages);
              Navigator.pop(c);
              setState(() {});
            },
            child: const Text('Save Session', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: SingleChildScrollView(
          controller: _mainScrollController,
          padding: EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.mental.withOpacity(0.18),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.center_focus_strong, color: AppColors.mental, size: 24),
                  ),
                  SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'PILLAR I · ${widget.repository.getPillarTitle('mental').toUpperCase()}',
                        style: AppTypography.mono(size: 11, color: AppColors.mental).copyWith(
                          letterSpacing: 1.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text('Deep Work & Intentionality', style: AppTypography.displayBold(size: 22)),
                    ],
                  ),
                ],
              ),
              SizedBox(height: 24),

              // Pomodoro Timer Card
              Container(
                padding: EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.hero),
                  border: Border.all(color: AppColors.mental.withOpacity(0.3), width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.mental.withOpacity(0.06),
                      blurRadius: 32,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Text('POMODORO FOCUS TIMER',
                      style: AppTypography.mono(size: 12, color: AppColors.mental).copyWith(
                        letterSpacing: 1.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text('Eliminate All Background Noise', style: AppTypography.body(size: 14, color: AppColors.textMuted)),
                    SizedBox(height: 12),
                    GestureDetector(
                      onTap: () async {
                        try {
                          final isGranted = await dndChannel.invokeMethod('isGranted');
                          if (isGranted == false) {
                            await dndChannel.invokeMethod('gotoSettings');
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('DND Access Already Granted!')));
                          }
                        } catch (e) {
                           ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Error requesting DND Access.')));
                        }
                      },
                      child: Container(
                        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppColors.mental.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.do_not_disturb_on, color: AppColors.mental, size: 16),
                            SizedBox(width: 6),
                            Text('Grant DND Access', style: AppTypography.mono(size: 11, color: AppColors.mental)),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(height: 32),
                    // Digital Timer Clock
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: 200,
                          height: 200,
                          child: CircularProgressIndicator(
                            value: 1.0 - (_secondsRemaining / (_selectedMinutes * 60)),
                            strokeWidth: 10,
                            backgroundColor: AppColors.surfaceElevated,
                            valueColor: const AlwaysStoppedAnimation<Color>(AppColors.mental),
                          ),
                        ),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _timeString,
                              style: AppTypography.displayBlack(size: 46, color: AppColors.textPrimary),
                            ),
                            Text(
                              _isRunning ? 'LOCKED IN' : 'READY',
                              style: AppTypography.mono(size: 12, color: _isRunning ? AppColors.mental : AppColors.textMuted),
                            ),
                          ],
                        ),
                      ],
                    ),
                    SizedBox(height: 32),
                    // Scroll Incentive Indicator
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('SELECT FOCUS DURATION:', style: AppTypography.mono(size: 10, color: AppColors.textMuted).copyWith(fontWeight: FontWeight.bold)),
                        Row(
                          children: [
                            Text('SWIPE FOR MORE TIMES', style: AppTypography.mono(size: 9, color: AppColors.mental).copyWith(fontWeight: FontWeight.bold)),
                            SizedBox(width: 4),
                            Icon(Icons.arrow_forward, size: 12, color: AppColors.mental),
                          ],
                        ),
                      ],
                    ),
                    SizedBox(height: 8),
                    // Duration selector
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _buildDurationChip(5, '5m Quick'),
                          SizedBox(width: 8),
                          _buildDurationChip(15, '15m Sprint'),
                          SizedBox(width: 8),
                          _buildDurationChip(25, '25m Standard'),
                          SizedBox(width: 8),
                          _buildDurationChip(30, '30m Focus'),
                          SizedBox(width: 8),
                          _buildDurationChip(50, '50m Deep Work'),
                          SizedBox(width: 8),
                          _buildDurationChip(60, '1 hr Full'),
                          SizedBox(width: 8),
                          _buildCustomDurationChip(),
                        ],
                      ),
                    ),
                    SizedBox(height: 28),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ElevatedButton.icon(
                          onPressed: _isRunning ? _pauseTimer : _showFocusSetupModal,
                          icon: Icon(_isRunning ? Icons.pause : Icons.play_arrow, color: AppColors.bg),
                          label: Text(_isRunning ? 'Pause Timer' : 'Start Focus Session', style: AppTypography.title(size: 15, color: AppColors.bg)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.mental,
                            padding: EdgeInsets.symmetric(horizontal: 28, vertical: 16),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.button)),
                          ),
                        ),
                        SizedBox(width: 12),
                        IconButton(
                          onPressed: () => _resetTimer(_selectedMinutes),
                          icon: Icon(Icons.refresh, color: AppColors.textMuted),
                          style: IconButton.styleFrom(
                            backgroundColor: AppColors.surfaceElevated,
                            padding: EdgeInsets.all(14),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.08, end: 0),
              SizedBox(height: 24),

              // ============== WEEKLY LEARNING SECTION ==============
              Container(
                padding: EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.hero),
                  border: Border.all(color: AppColors.mental.withOpacity(0.3), width: 1.5),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.school, color: AppColors.mental, size: 20),
                            SizedBox(width: 8),
                            Text('TODAY\'S LEARNING COMMITMENTS', style: AppTypography.mono(size: 11, color: AppColors.mental).copyWith(fontWeight: FontWeight.w700)),
                          ],
                        ),
                        GestureDetector(
                          onTap: _showDailySkillSelectorModal,
                          child: Container(
                            padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: AppColors.mental.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: AppColors.mental.withOpacity(0.4)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.tune, color: AppColors.mental, size: 14),
                                SizedBox(width: 4),
                                Text('Filter', style: AppTypography.mono(size: 10, color: AppColors.mental).copyWith(fontWeight: FontWeight.bold)),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 6),
                    Text('Neat & focused 1% daily learning commitments', style: AppTypography.body(size: 13, color: AppColors.textMuted)),
                    SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _showAddSkillDialog,
                        icon: Icon(Icons.add, color: Colors.black, size: 16),
                        label: Text('+ ADD NEW LEARNING COMMITMENT', style: AppTypography.mono(size: 11, color: Colors.black).copyWith(fontWeight: FontWeight.bold)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.mental,
                          padding: EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ),
                    SizedBox(height: 20),
                    if (widget.repository.learningSkills.isEmpty)
                      // New user — no skills added yet
                      Container(
                        width: double.infinity,
                        padding: EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceElevated,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.mental.withOpacity(0.3), style: BorderStyle.solid),
                        ),
                        child: Column(
                          children: [
                            Icon(Icons.add_circle_outline, color: AppColors.mental, size: 36),
                            SizedBox(height: 12),
                            Text('No Learning Commitments Yet', style: AppTypography.title(size: 16)),
                            SizedBox(height: 6),
                            Text(
                              'Add a skill you want to learn and track daily — your first 1% improvement starts here.',
                              style: AppTypography.body(size: 13, color: AppColors.textMuted),
                              textAlign: TextAlign.center,
                            ),
                            SizedBox(height: 16),
                            ElevatedButton.icon(
                              onPressed: _showAddSkillDialog,
                              icon: Icon(Icons.add, size: 18, color: Colors.black),
                              label: Text('Add Your First Skill', style: AppTypography.title(size: 14, color: Colors.black)),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.mental,
                                padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                            ),
                          ],
                        ),
                      )
                    else if (widget.repository.needsDailySkillSelection || widget.repository.getTodaySkills.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceElevated,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.mental.withOpacity(0.4)),
                        ),
                        child: Column(
                          children: [
                            Icon(Icons.touch_app, color: AppColors.mental, size: 28),
                            SizedBox(height: 8),
                            Text('What are you learning today, ${widget.repository.profile.firstName}?', style: AppTypography.title(size: 15)),
                            SizedBox(height: 4),
                            Text('Select your focus skills for today to keep your workspace neat and compact.', style: AppTypography.body(size: 12, color: AppColors.textMuted), textAlign: TextAlign.center),
                            SizedBox(height: 14),
                            ElevatedButton(
                              onPressed: _showDailySkillSelectorModal,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.mental,
                                padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              child: Text('Select Today\'s Focus Skills', style: AppTypography.title(size: 14, color: AppColors.bg)),
                            ),
                          ],
                        ),
                      )
                    else
                      ...widget.repository.getTodaySkills.map((skill) => _buildSkillProgressItem(skill)),

                  ],
                ),
              ).animate().fadeIn(duration: 500.ms).slideY(begin: 0.1, end: 0),
              // Reading & Book Tracker Card
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.card),
                  border: Border.all(color: AppColors.mental.withOpacity(0.3), width: 1.2),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      alignment: WrapAlignment.spaceBetween,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.menu_book, color: AppColors.mental, size: 20),
                            const SizedBox(width: 8),
                            Text('READING TRACKER', style: AppTypography.mono(size: 11, color: AppColors.mental).copyWith(fontWeight: FontWeight.w700)),
                          ],
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            GestureDetector(
                              onTap: _showAddOrSwitchBookDialog,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppColors.mental.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(color: AppColors.mental.withOpacity(0.4)),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.swap_horiz, color: AppColors.mental, size: 13),
                                    const SizedBox(width: 3),
                                    Text('+ Book / Switch', style: AppTypography.mono(size: 10, color: AppColors.mental).copyWith(fontWeight: FontWeight.bold)),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            GestureDetector(
                              onTap: _showReadingHistoryModal,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppColors.mental.withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.history, color: AppColors.mental, size: 12),
                                    const SizedBox(width: 3),
                                    Text('Logs', style: AppTypography.mono(size: 10, color: AppColors.mental)),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            GestureDetector(
                              onTap: _showCompletedBooksLibraryModal,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppColors.mental.withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.local_library, color: AppColors.mental, size: 12),
                                    const SizedBox(width: 3),
                                    Text('Library (${widget.repository.completedBooks.length})', style: AppTypography.mono(size: 10, color: AppColors.mental)),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      widget.repository.bookTracker.title ?? 'No Current Book Selected',
                      style: AppTypography.title(size: 16),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${widget.repository.bookTracker.totalPagesRead} / ${widget.repository.bookTracker.totalPages > 0 ? widget.repository.bookTracker.totalPages : "—"} pages read • ${widget.repository.bookTracker.todayMinutesRead} / ${widget.repository.bookTracker.currentTargetMinutes} mins today',
                      style: AppTypography.body(size: 12, color: AppColors.textMuted),
                    ),
                    const SizedBox(height: 10),
                    // Progress bar
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: widget.repository.bookTracker.totalPages > 0
                            ? (widget.repository.bookTracker.totalPagesRead / widget.repository.bookTracker.totalPages).clamp(0.0, 1.0)
                            : (widget.repository.bookTracker.todayMinutesRead / widget.repository.bookTracker.currentTargetMinutes).clamp(0.0, 1.0),
                        backgroundColor: AppColors.surfaceElevated,
                        valueColor: const AlwaysStoppedAnimation<Color>(AppColors.mental),
                        minHeight: 6,
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Quick Action Buttons: Log Reading & Start/Stop Timer
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _showLogReadingDialog,
                            icon: const Icon(Icons.add_task, color: Colors.black, size: 16),
                            label: const Text('Log Reading', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 12)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.mental,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.button)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _isReadingTimerRunning ? _stopReadingTimer : _startReadingTimer,
                            icon: Icon(
                              _isReadingTimerRunning ? Icons.stop_circle : Icons.timer_outlined,
                              color: _isReadingTimerRunning ? const Color(0xFFFF5252) : AppColors.mental,
                              size: 16,
                            ),
                            label: Text(
                              _isReadingTimerRunning ? 'Stop ($_formattedReadingTime)' : 'Reading Timer',
                              style: TextStyle(
                                color: _isReadingTimerRunning ? const Color(0xFFFF5252) : AppColors.mental,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(
                                color: _isReadingTimerRunning ? const Color(0xFFFF5252) : AppColors.mental.withOpacity(0.4),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.button)),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // Pomodoro Reading Integration Banner
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppColors.mental.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.mental.withValues(alpha: 0.3)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.alarm_on, size: 18, color: AppColors.mental),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Want deep immersion? Lock into a structured focus block.',
                              style: AppTypography.body(size: 11, color: Colors.white70),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            onPressed: _startPomodoroForReading,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.mental,
                              foregroundColor: Colors.black,
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              minimumSize: const Size(0, 30),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                            ),
                            child: const Text('Read with Pomodoro 🍅', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.black)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Daily Target adjustment row
                    Row(
                      children: [
                        OutlinedButton.icon(
                          onPressed: () {
                            final cur = widget.repository.bookTracker.currentTargetMinutes;
                            if (cur > 15) {
                              widget.repository.bookTracker.currentTargetMinutes = cur - 15;
                              widget.repository.saveAll();
                              setState(() {});
                            }
                          },
                          icon: Icon(Icons.remove, size: 14, color: AppColors.mental),
                          label: Text('-15m Target', style: AppTypography.mono(size: 11, color: AppColors.mental)),
                          style: OutlinedButton.styleFrom(side: BorderSide(color: AppColors.mental.withOpacity(0.3))),
                        ),
                        SizedBox(width: 8),
                        OutlinedButton.icon(
                          onPressed: () {
                            final cur = widget.repository.bookTracker.currentTargetMinutes;
                            widget.repository.bookTracker.currentTargetMinutes = cur + 15;
                            widget.repository.saveAll();
                            setState(() {});
                          },
                          icon: Icon(Icons.add, size: 14, color: AppColors.mental),
                          label: Text('+15m Target', style: AppTypography.mono(size: 11, color: AppColors.mental)),
                          style: OutlinedButton.styleFrom(side: BorderSide(color: AppColors.mental.withOpacity(0.3))),
                        ),
                      ],
                    ),
                  ],
                ),
              ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.1, end: 0),
              SizedBox(height: 20),

              // Intentionality Check-In
              Container(
                padding: EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.card),
                  border: Border.all(color: AppColors.surfaceElevated, width: 1.2),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.psychology_alt, color: AppColors.mental, size: 20),
                        SizedBox(width: 8),
                        Text('INTENTIONALITY CHECK-IN', style: AppTypography.mono(size: 11, color: AppColors.mental).copyWith(fontWeight: FontWeight.w700)),
                      ],
                    ),
                    SizedBox(height: 12),
                    Text(
                      'Are you locking in right now or drifting into passive scrolling?',
                      style: AppTypography.title(size: 16),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Every minute of focus multiplies your compound effect.',
                      style: AppTypography.body(size: 13, color: AppColors.textMuted),
                    ),
                    SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () {
                          widget.repository.logMentalFocusSession();
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Focus Logged! You are intentionally locked in.')),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.mental.withOpacity(0.2),
                          foregroundColor: AppColors.mental,
                          padding: EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.button)),
                        ),
                        child: Text('Yes — I Am Locked In Right Now', style: AppTypography.title(size: 14, color: AppColors.mental)),
                      ),
                    ),
                  ],
                ),
              ).animate().fadeIn(duration: 450.ms).slideY(begin: 0.1, end: 0),
              SizedBox(height: 20),

              // Doom-Scroll Alternatives Card
              Container(
                padding: EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.card),
                  border: Border.all(color: AppColors.surfaceElevated, width: 1.2),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('DOOM-SCROLL ALTERNATIVES', style: AppTypography.mono(size: 11, color: AppColors.textMuted).copyWith(fontWeight: FontWeight.w700)),
                    SizedBox(height: 6),
                    Text('Instead of scrolling, switch to:', style: AppTypography.title(size: 16)),
                    SizedBox(height: 16),
                    _buildAlternativeItem(Icons.menu_book, 'Open Your Book Tracker', 'Read even one page — compound knowledge daily.'),
                    SizedBox(height: 12),
                    _buildAlternativeItem(Icons.school, widget.repository.learningSkills.isNotEmpty ? 'Practice ${widget.repository.learningSkills.first.name}' : 'Practice a Skill You Are Learning', 'Even 5 minutes of practice compounds over time.'),
                    SizedBox(height: 12),
                    _buildAlternativeItem(Icons.self_improvement, 'Meditate or Pray for 5 Minutes', 'Reset your mind and reconnect with your purpose.'),
                  ],
                ),
              ),
              SizedBox(height: 100),
            ],
          ),
        ),
      ),
    );
  }

  void _showEditSkillDialog(LearningSkill skill) {
    final nameCtrl = TextEditingController(text: skill.name);
    int selectedColorValue = skill.colorValue;
    final colorOptions = [
      0xFF00FF88, 0xFF00F0FF, 0xFFFF0055, 0xFFFFB700, 0xFF9D00FF,
      0xFFFF5500, 0xFF00FFCC, 0xFFFF00D4, 0xFF39FF14, 0xFFFFD700,
    ];

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return Dialog(
              backgroundColor: AppColors.surfaceElevated,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('EDIT COMMITMENT', style: AppTypography.mono(size: 12, color: AppColors.mental).copyWith(fontWeight: FontWeight.w700)),
                        IconButton(
                          icon: Icon(Icons.delete_outline, color: AppColors.calmRed),
                          onPressed: () {
                            widget.repository.removeLearningSkill(skill.id);
                            Navigator.pop(context);
                            setState(() {});
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Deleted commitment "${skill.name}"')),
                            );
                          },
                        ),
                      ],
                    ),
                    SizedBox(height: 12),
                    TextField(
                      controller: nameCtrl,
                      style: AppTypography.title(size: 16),
                      decoration: InputDecoration(
                        hintText: 'Skill commitment name',
                        filled: true,
                        fillColor: AppColors.surface,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                      ),
                    ),
                    SizedBox(height: 16),
                    Text('Pick a color', style: AppTypography.body(size: 12, color: AppColors.textMuted)),
                    SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: colorOptions.map((c) {
                        final isSel = selectedColorValue == c;
                        return GestureDetector(
                          onTap: () => setDialogState(() => selectedColorValue = c),
                          child: Container(
                            width: 32, height: 32,
                            decoration: BoxDecoration(
                              color: Color(c),
                              shape: BoxShape.circle,
                              border: isSel ? Border.all(color: AppColors.textPrimary, width: 3) : null,
                            ),
                          ),
                        );
                      }).toList(),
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
                            if (nameCtrl.text.trim().isNotEmpty) {
                              widget.repository.updateLearningSkill(skill.id, nameCtrl.text.trim(), selectedColorValue);
                              Navigator.pop(context);
                              setState(() {});
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Color(selectedColorValue),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          child: Text('Save Changes', style: AppTypography.title(size: 14, color: AppColors.bg)),
                        ),
                      ],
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
  void _showLogReadingDialog() {
    final titleCtrl = TextEditingController(text: widget.repository.bookTracker.title ?? '');
    final minutesCtrl = TextEditingController();
    final pagesCtrl = TextEditingController();
    final reflectionCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: AppColors.surfaceElevated,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Log Reading Session', style: AppTypography.title(size: 16)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                style: AppTypography.body(size: 14),
                decoration: const InputDecoration(labelText: 'Book Title (Optional)'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: minutesCtrl,
                keyboardType: TextInputType.number,
                style: AppTypography.body(size: 14),
                decoration: const InputDecoration(labelText: 'Minutes Read (e.g. 30)'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: pagesCtrl,
                keyboardType: TextInputType.number,
                style: AppTypography.body(size: 14),
                decoration: const InputDecoration(labelText: 'Pages Read (e.g. 15)'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: reflectionCtrl,
                style: AppTypography.body(size: 14),
                decoration: const InputDecoration(labelText: 'Key Takeaway / Notes (Optional)'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: Text('CANCEL', style: AppTypography.mono(color: AppColors.textMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.mental),
            onPressed: () {
              final mins = int.tryParse(minutesCtrl.text) ?? 0;
              final pages = int.tryParse(pagesCtrl.text) ?? 0;
              if (mins > 0 || pages > 0) {
                widget.repository.logBookReading(
                  mins,
                  pages,
                  reflection: reflectionCtrl.text.isNotEmpty ? reflectionCtrl.text : (titleCtrl.text.isNotEmpty ? titleCtrl.text : null),
                );
                setState(() {});
              }
              Navigator.pop(c);
            },
            child: const Text('LOG', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _showAddOrSwitchBookDialog() {
    final titleCtrl = TextEditingController();
    final pagesCtrl = TextEditingController(text: '250');
    final targetCtrl = TextEditingController(text: '30');

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceElevated,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final userBooks = widget.repository.userBooks;
            final currentTitle = widget.repository.bookTracker.title;

            return Padding(
              padding: EdgeInsets.only(
                left: 20, right: 20, top: 20,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 30,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2)))),
                    const SizedBox(height: 16),
                    Text('MANAGE BOOKS & LIBRARY', style: AppTypography.mono(size: 11, color: AppColors.mental).copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 6),
                    Text('Select or Add a Book to Track', style: AppTypography.displayBold(size: 18)),
                    const SizedBox(height: 16),

                    if (userBooks.isNotEmpty) ...[
                      Text('YOUR TRACKED BOOKS (Tap to Switch):', style: AppTypography.mono(size: 10, color: AppColors.textMuted)),
                      const SizedBox(height: 8),
                      ...userBooks.map((b) {
                        final bTitle = b['title'] as String? ?? 'Untitled';
                        final bPages = b['totalPages'] as int? ?? 0;
                        final bTarget = b['targetMinutes'] as int? ?? 30;
                        final isCurrent = bTitle == currentTitle;

                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          decoration: BoxDecoration(
                            color: isCurrent ? AppColors.mental.withOpacity(0.12) : AppColors.surface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: isCurrent ? AppColors.mental : Colors.white12),
                          ),
                          child: ListTile(
                            leading: Icon(Icons.book, color: isCurrent ? AppColors.mental : Colors.white54),
                            title: Text(bTitle, style: AppTypography.title(size: 14)),
                            subtitle: Text('$bPages pages • $bTarget mins daily target', style: AppTypography.body(size: 11, color: AppColors.textMuted)),
                            trailing: isCurrent
                                ? Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(color: AppColors.mental, borderRadius: BorderRadius.circular(6)),
                                    child: const Text('ACTIVE', style: TextStyle(color: Colors.black, fontSize: 10, fontWeight: FontWeight.bold)),
                                  )
                                : TextButton(
                                    onPressed: () {
                                      widget.repository.selectActiveBook(bTitle, bPages, bTarget);
                                      Navigator.pop(ctx);
                                      setState(() {});
                                    },
                                    child: const Text('SWITCH', style: TextStyle(color: AppColors.mental, fontSize: 11)),
                                  ),
                          ),
                        );
                      }),
                      const SizedBox(height: 16),
                      const Divider(color: Colors.white12),
                      const SizedBox(height: 12),
                    ],

                    Text('ADD A NEW BOOK:', style: AppTypography.mono(size: 10, color: AppColors.mental).copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    TextField(
                      controller: titleCtrl,
                      style: AppTypography.body(size: 14),
                      decoration: const InputDecoration(labelText: 'Book Title (e.g. Atomic Habits, Deep Work)'),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: pagesCtrl,
                            keyboardType: TextInputType.number,
                            style: AppTypography.body(size: 14),
                            decoration: const InputDecoration(labelText: 'Total Pages'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: targetCtrl,
                            keyboardType: TextInputType.number,
                            style: AppTypography.body(size: 14),
                            decoration: const InputDecoration(labelText: 'Target Mins/Day'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.mental,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.button)),
                        ),
                        icon: const Icon(Icons.add, color: Colors.black),
                        label: const Text('+ Add & Activate Book', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 14)),
                        onPressed: () {
                          final title = titleCtrl.text.trim();
                          if (title.isNotEmpty) {
                            final pages = int.tryParse(pagesCtrl.text) ?? 0;
                            final target = int.tryParse(targetCtrl.text) ?? 30;
                            widget.repository.addNewBook(title, totalPages: pages, targetMinutes: target);
                            Navigator.pop(ctx);
                            setState(() {});
                          }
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

  void _showReadingHistoryModal() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceElevated,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) {
        final sessions = widget.repository.bookTracker.sessions.reversed.toList();
        return Container(
          padding: EdgeInsets.all(24),
          height: MediaQuery.of(ctx).size.height * 0.65,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('READING LOG HISTORY', style: AppTypography.mono(size: 12, color: AppColors.mental).copyWith(fontWeight: FontWeight.bold)),
                  IconButton(icon: Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
                ],
              ),
              SizedBox(height: 12),
              Expanded(
                child: sessions.isEmpty
                    ? Center(child: Text('No reading sessions logged yet.', style: AppTypography.body(size: 14, color: AppColors.textMuted)))
                    : ListView.builder(
                        itemCount: sessions.length,
                        itemBuilder: (context, idx) {
                          final s = sessions[idx];
                          return Container(
                            margin: EdgeInsets.only(bottom: 10),
                            padding: EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppColors.mental.withOpacity(0.2)),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(s.bookTitle ?? 'Reading Session', style: AppTypography.title(size: 14)),
                                    SizedBox(height: 2),
                                    Text('Date: ${s.dateString}', style: AppTypography.mono(size: 11, color: AppColors.textMuted)),
                                  ],
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text('${s.minutes} Mins · ${s.pages} Pages', style: AppTypography.mono(size: 12, color: AppColors.mental).copyWith(fontWeight: FontWeight.bold)),
                                  ],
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
  }

  void _showCompletedBooksLibraryModal() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceElevated,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) {
        final books = widget.repository.completedBooks;
        return Container(
          padding: EdgeInsets.all(24),
          height: MediaQuery.of(ctx).size.height * 0.65,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('📚 COMPLETED BOOKS LIBRARY', style: AppTypography.mono(size: 12, color: AppColors.mental).copyWith(fontWeight: FontWeight.bold)),
                  IconButton(icon: Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
                ],
              ),
              SizedBox(height: 12),
              Expanded(
                child: books.isEmpty
                    ? Center(child: Text('No completed books archived yet.', style: AppTypography.body(size: 14, color: AppColors.textMuted)))
                    : ListView.builder(
                        itemCount: books.length,
                        itemBuilder: (context, idx) {
                          final b = books[idx];
                          return Container(
                            margin: EdgeInsets.only(bottom: 12),
                            padding: EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: AppColors.mental.withOpacity(0.3)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(child: Text(b.title, style: AppTypography.title(size: 15), overflow: TextOverflow.ellipsis)),
                                    Container(
                                      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(color: AppColors.mental.withOpacity(0.18), borderRadius: BorderRadius.circular(6)),
                                      child: Text('COMPLETED ✓', style: AppTypography.mono(size: 10, color: AppColors.mental).copyWith(fontWeight: FontWeight.bold)),
                                    ),
                                  ],
                                ),
                                SizedBox(height: 6),
                                Text('Completed Date: ${b.dateCompleted}', style: AppTypography.mono(size: 11, color: AppColors.textMuted)),
                                Text('Total Pages Read: ${b.totalPagesRead} · Target Record: ${b.targetMinutes}m/day', style: AppTypography.mono(size: 11, color: AppColors.textMuted)),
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
  }

  void _showEditBookDialog() {
    final titleCtrl = TextEditingController(text: widget.repository.bookTracker.title ?? '');
    final minutesCtrl = TextEditingController(text: widget.repository.bookTracker.currentTargetMinutes.toString());

    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: AppColors.surfaceElevated,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Edit Book & Reading Goal', style: AppTypography.title(size: 16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleCtrl,
              style: AppTypography.body(size: 14),
              decoration: const InputDecoration(labelText: 'Book Title (e.g. Atomic Habits)'),
            ),
            SizedBox(height: 10),
            TextField(
              controller: minutesCtrl,
              keyboardType: TextInputType.number,
              style: AppTypography.body(size: 14),
              decoration: const InputDecoration(labelText: 'Daily Reading Target (Minutes)'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              widget.repository.markBookCompleted();
              Navigator.pop(c);
              setState(() {});
            },
            child: Text('Archive & Complete Book', style: TextStyle(color: AppColors.mental)),
          ),
          ElevatedButton(
            onPressed: () {
              if (titleCtrl.text.trim().isNotEmpty) {
                widget.repository.bookTracker.title = titleCtrl.text.trim();
                widget.repository.bookTracker.currentTargetMinutes = int.tryParse(minutesCtrl.text) ?? 30;
                widget.repository.saveAll();
                Navigator.pop(c);
                setState(() {});
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.mental),
            child: Text('Save Goal', style: TextStyle(color: Colors.black)),
          ),
        ],
      ),
    );
  }

  Widget _buildSkillProgressItem(LearningSkill skill) {
    final bool isLoggedToday = skill.lastLoggedDate == widget.repository.todayString;

    return Container(
      margin: EdgeInsets.only(bottom: 14),
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: isLoggedToday ? Border.all(color: skill.color.withOpacity(0.3), width: 1) : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 8, height: 8,
                decoration: BoxDecoration(color: skill.color, shape: BoxShape.circle),
              ),
              SizedBox(width: 8),
              Expanded(
                child: Row(
                  children: [
                    Flexible(child: Text(skill.name, style: AppTypography.title(size: 14), overflow: TextOverflow.ellipsis)),
                    SizedBox(width: 8),
                    // Visible Level Status Tag (BEGINNER / ADVANCED / EXPERT)
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: skill.levelTagColor.withOpacity(0.18),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: skill.levelTagColor.withOpacity(0.5), width: 0.8),
                      ),
                      child: Text(
                        skill.levelTag,
                        style: AppTypography.mono(size: 9, color: skill.levelTagColor).copyWith(fontWeight: FontWeight.w700, letterSpacing: 0.5),
                      ),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: () => _showEditSkillDialog(skill),
                child: Icon(Icons.edit_note, color: AppColors.mental, size: 20),
              ),
              SizedBox(width: 8),
              GestureDetector(
                onTap: () => _showSkillHistory(skill),
                child: Icon(Icons.history, color: AppColors.textMuted, size: 18),
              ),
              SizedBox(width: 8),
              Text('${skill.progressPercent}%', style: AppTypography.mono(size: 14, color: skill.color).copyWith(fontWeight: FontWeight.w700)),
            ],
          ),
          SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: skill.currentCyclePercent / 100.0,
              backgroundColor: AppColors.surface,
              valueColor: AlwaysStoppedAnimation<Color>(skill.color),
              minHeight: 8,
            ),
          ),
          SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: isLoggedToday
                  ? () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('⚠️ ${skill.name}: You already logged your +1% for today! Come back tomorrow.')),
                      );
                    }
                  : () => _showSkillIncrementDialog(skill),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: isLoggedToday ? AppColors.textMuted.withOpacity(0.3) : skill.color.withOpacity(0.5)),
                backgroundColor: isLoggedToday ? AppColors.surface.withOpacity(0.5) : Colors.transparent,
                padding: EdgeInsets.symmetric(vertical: 10),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (isLoggedToday) ...[
                    Icon(Icons.check_circle, size: 14, color: AppColors.textMuted),
                    SizedBox(width: 6),
                    Text(
                      'LOGGED TODAY (+1%)',
                      style: AppTypography.mono(size: 11, color: AppColors.textMuted).copyWith(fontWeight: FontWeight.w700),
                    ),
                  ] else ...[
                    Text(
                      '+1%',
                      style: AppTypography.mono(size: 12, color: skill.color).copyWith(fontWeight: FontWeight.w700),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDurationChip(int minutes, String label) {
    final isSelected = _selectedMinutes == minutes && !_isRunning;
    return ChoiceChip(
      label: Text(label, style: AppTypography.mono(size: 11, color: isSelected ? Colors.black : AppColors.textPrimary)),
      selected: isSelected,
      selectedColor: AppColors.mental,
      backgroundColor: AppColors.surfaceElevated,
      onSelected: _isRunning ? null : (selected) {
        if (selected) _resetTimer(minutes);
      },
    );
  }

  Widget _buildCustomDurationChip() {
    return ActionChip(
      avatar: Icon(Icons.timer_outlined, size: 14, color: AppColors.mental),
      label: Text('Custom Min', style: AppTypography.mono(size: 11, color: AppColors.textPrimary)),
      backgroundColor: AppColors.surfaceElevated,
      onPressed: _isRunning ? null : () {
        final ctrl = TextEditingController(text: '$_selectedMinutes');
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: AppColors.surfaceElevated,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Text('Set Custom Focus Time (Minutes)', style: AppTypography.title(size: 16)),
            content: TextField(
              controller: ctrl,
              keyboardType: TextInputType.number,
              style: AppTypography.displayBold(size: 24),
              textAlign: TextAlign.center,
              decoration: const InputDecoration(
                hintText: 'e.g. 45',
                suffixText: 'mins',
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: Text('Cancel', style: AppTypography.body(size: 13, color: AppColors.textMuted))),
              ElevatedButton(
                onPressed: () {
                  final mins = int.tryParse(ctrl.text.trim());
                  if (mins != null && mins > 0 && mins <= 360) {
                    _resetTimer(mins);
                    Navigator.pop(ctx);
                  }
                },
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.mental),
                child: Text('Set Timer', style: AppTypography.title(size: 13, color: Colors.black)),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAlternativeItem(IconData icon, String title, String subtitle) {
    return Container(
      padding: EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.mental, size: 24),
          SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTypography.title(size: 14)),
                SizedBox(height: 2),
                Text(subtitle, style: AppTypography.body(size: 12, color: AppColors.textMuted)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
