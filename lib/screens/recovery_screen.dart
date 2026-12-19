import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:record/record.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter_tts/flutter_tts.dart';
import '../theme/app_theme.dart';
import '../data/app_repository.dart';

class RecoveryScreen extends StatefulWidget {
  final AppRepository repository;
  final VoidCallback? onClose;

  const RecoveryScreen({Key? key, required this.repository, this.onClose}) : super(key: key);

  @override
  State<RecoveryScreen> createState() => _RecoveryScreenState();
}

class _RecoveryScreenState extends State<RecoveryScreen> {
  final List<String> _selectedTriggers = [];
  final TextEditingController _noteController = TextEditingController();
  bool _isUrgeSurfActive = false;
  String _enteredPin = '';
  bool _pinError = false;
  int _urgeSurfSecondsRemaining = 180; // 3 minutes
  Timer? _urgeTimer;
  final FlutterTts _tts = FlutterTts();
  final AudioRecorder _recorder = AudioRecorder();
  final AudioPlayer _declarationPlayer = AudioPlayer();
  bool _isSpeakingDeclaration = false;
  bool _isRecordingVoice = false;
  bool _isPlayingCustomVoice = false;
  String? _customVoicePath;

  final String _declarationText =
      "I WILL NOT LOOK BACK.\n\n"
      "I will not return to what the Lord has delivered me from.\n\n"
      "I receive the grace to keep pressing forward, steadfast in Christ.\n\n"
      "I will not look back and become like Lot's wife. "
      "My confidence is in the finished work of Christ, and I move forward boldly in all He has accomplished for me.\n\n"
      "I will not return to my vomit. I walk in freedom, and I remain established in it.\n\n"
      "In Jesus' name.\n\n"
      "AMEN!";

  @override
  void initState() {
    super.initState();
    _loadCustomVoicePath();
  }

  Future<void> _loadCustomVoicePath() async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/freedom_declaration_voice.m4a');
    if (await file.exists()) {
      setState(() => _customVoicePath = file.path);
    }
  }

  Future<void> _toggleRecordPersonalVoice(StateSetter setModalState) async {
    if (_isRecordingVoice) {
      final path = await _recorder.stop();
      setModalState(() {
        _isRecordingVoice = false;
        if (path != null) _customVoicePath = path;
      });
      if (mounted) setState(() {});
      return;
    }

    if (await _recorder.hasPermission()) {
      final dir = await getApplicationDocumentsDirectory();
      final filePath = '${dir.path}/freedom_declaration_voice.m4a';
      await _recorder.start(const RecordConfig(), path: filePath);
      setModalState(() {
        _isRecordingVoice = true;
      });
      if (mounted) setState(() {});
    }
  }

  Future<void> _togglePlayCustomVoice(StateSetter setModalState) async {
    if (_isPlayingCustomVoice) {
      await _declarationPlayer.stop();
      setModalState(() => _isPlayingCustomVoice = false);
      if (mounted) setState(() {});
      return;
    }

    if (_customVoicePath != null && File(_customVoicePath!).existsSync()) {
      setModalState(() => _isPlayingCustomVoice = true);
      if (mounted) setState(() {});
      _declarationPlayer.onPlayerComplete.listen((_) {
        setModalState(() => _isPlayingCustomVoice = false);
        if (mounted) setState(() {});
      });
      await _declarationPlayer.play(DeviceFileSource(_customVoicePath!));
    }
  }

  Future<void> _toggleSpeakDeclaration() async {
    if (_isSpeakingDeclaration) {
      await _tts.stop();
      if (mounted) setState(() => _isSpeakingDeclaration = false);
      return;
    }
    setState(() => _isSpeakingDeclaration = true);
    await _tts.setLanguage("en-US");
    await _tts.setSpeechRate(0.38); // Calm, majestic pacing
    await _tts.setPitch(0.85); // Deep, calm male voice pitch

    try {
      final voices = await _tts.getVoices;
      if (voices is List) {
        for (var v in voices) {
          final name = (v['name'] ?? '').toString().toLowerCase();
          final locale = (v['locale'] ?? '').toString().toLowerCase();
          if (locale.contains('en') && (name.contains('male') || name.contains('guy') || name.contains('sfg') || name.contains('iom'))) {
            await _tts.setVoice({"name": v['name'], "locale": v['locale']});
            break;
          }
        }
      }
    } catch (_) {}

    _tts.setCompletionHandler(() {
      if (mounted) setState(() => _isSpeakingDeclaration = false);
    });

    await _tts.speak(_declarationText);
  }

  void _showFreedomDeclarationModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF14141C),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 24, right: 24, top: 24,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.spiritual.withOpacity(0.5),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.local_fire_department, color: AppColors.spiritual, size: 24),
                        SizedBox(width: 8),
                        Text('FREEDOM DECLARATION & PRAYER', style: AppTypography.mono(size: 12, color: AppColors.spiritual).copyWith(fontWeight: FontWeight.bold)),
                      ],
                    ),
                    SizedBox(height: 20),
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.spiritual.withOpacity(0.3), width: 1.5),
                      ),
                      child: SelectableText(
                        _declarationText,
                        textAlign: TextAlign.center,
                        style: AppTypography.title(size: 16).copyWith(
                          height: 1.7,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () async {
                              await _toggleRecordPersonalVoice(setModalState);
                            },
                            icon: Icon(_isRecordingVoice ? Icons.stop : Icons.mic, color: _isRecordingVoice ? Colors.white : Colors.black, size: 20),
                            label: Text(
                              _isRecordingVoice ? 'STOP RECORDING' : (_customVoicePath != null ? 'RE-RECORD MY VOICE' : '🎙️ RECORD MY DECLARATION VOICE'),
                              style: AppTypography.mono(size: 11, color: _isRecordingVoice ? Colors.white : Colors.black).copyWith(fontWeight: FontWeight.bold),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _isRecordingVoice ? AppColors.recoveryRed : AppColors.spiritual,
                              padding: EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            ),
                          ),
                        ),
                        if (_customVoicePath != null && File(_customVoicePath!).existsSync()) ...[
                          SizedBox(width: 10),
                          ElevatedButton.icon(
                            onPressed: () async {
                              await _togglePlayCustomVoice(setModalState);
                            },
                            icon: Icon(_isPlayingCustomVoice ? Icons.pause : Icons.play_arrow, color: Colors.white, size: 20),
                            label: Text(
                              _isPlayingCustomVoice ? 'PAUSE' : '▶️ PLAY MY VOICE',
                              style: AppTypography.mono(size: 11, color: Colors.white).copyWith(fontWeight: FontWeight.bold),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.calmOrange,
                              padding: EdgeInsets.symmetric(vertical: 16, horizontal: 16),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            ),
                          ),
                        ],
                      ],
                    ),
                    SizedBox(height: 12),
                    TextButton(
                      onPressed: () {
                        _tts.stop();
                        if (mounted) setState(() => _isSpeakingDeclaration = false);
                        Navigator.pop(ctx);
                      },
                      child: Text('Close Declaration', style: AppTypography.mono(size: 12, color: AppColors.textMuted)),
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

  void _toggleTrigger(String trigger) {
    setState(() {
      if (_selectedTriggers.contains(trigger)) {
        _selectedTriggers.remove(trigger);
      } else {
        _selectedTriggers.add(trigger);
      }
    });
  }

  void _startUrgeSurf() {
    setState(() {
      _isUrgeSurfActive = true;
      _urgeSurfSecondsRemaining = 180;
    });
    _urgeTimer?.cancel();
    _urgeTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_urgeSurfSecondsRemaining > 0) {
        setState(() => _urgeSurfSecondsRemaining--);
      } else {
        _urgeTimer?.cancel();
        setState(() => _isUrgeSurfActive = false);
        widget.repository.triggerUrgeSurf();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Urge-Surf Wave Completed! The craving wave has passed.')),
        );
      }
    });
  }

  void _stopUrgeSurf() {
    _urgeTimer?.cancel();
    setState(() => _isUrgeSurfActive = false);
  }

  @override
  void dispose() {
    _urgeTimer?.cancel();
    super.dispose();
  }

  Future<void> _callAccountability() async {
    final phone = widget.repository.schedule.accountabilityContactPhone;
    final uri = Uri.parse('tel:$phone');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not launch call to $phone')));
    }
  }

  Future<void> _smsAccountability() async {
    final phone = widget.repository.schedule.accountabilityContactPhone;
    final uri = Uri.parse('sms:$phone?body=Hey, I am experiencing a strong urge right now and locking in. Need quick accountability.');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not launch SMS to $phone')));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.repository.recoveryLockedWithPin && !widget.repository.isRecoveryUnlockedSession) {
      return _buildPinLockScreen();
    }

    final cleanStreak = widget.repository.recoveryCleanStreak;

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.recoveryRed.withOpacity(0.18),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(Icons.shield, color: AppColors.recoveryRed, size: 24),
                      ),
                      SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'PRIVATE RECOVERY LAYER',
                            style: AppTypography.mono(size: 11, color: AppColors.recoveryRed).copyWith(
                              letterSpacing: 1.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text('Abstinence & Urge Surfing', style: AppTypography.displayBold(size: 20)),
                        ],
                      ),
                    ],
                  ),
                  IconButton(
                    onPressed: () {
                      if (widget.onClose != null) {
                        widget.onClose!();
                      } else if (Navigator.canPop(context)) {
                        Navigator.pop(context);
                      }
                    },
                    icon: Icon(Icons.close, color: AppColors.textPrimary),
                    style: IconButton.styleFrom(backgroundColor: AppColors.surfaceElevated),
                  ),
                ],
              ),
              SizedBox(height: 24),

              // Private Recovery Streak Card
              Container(
                padding: EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.hero),
                  border: Border.all(color: AppColors.recoveryRed.withOpacity(0.4), width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.recoveryRed.withOpacity(0.12),
                      blurRadius: 36,
                      offset: const Offset(0, 14),
                    ),
                  ],
                  gradient: LinearGradient(
                    colors: [AppColors.surface, AppColors.recoveryRed.withOpacity(0.08)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('PRIVATE RECOVERY STREAK', style: AppTypography.mono(size: 12, color: AppColors.recoveryRed).copyWith(fontWeight: FontWeight.w700)),
                        SizedBox(height: 8),
                        Text('$cleanStreak', style: AppTypography.displayBlack(size: 56, color: AppColors.textPrimary)),
                        Text('CONSECUTIVE CLEAN DAYS', style: AppTypography.mono(size: 12, color: AppColors.textMuted)),
                      ],
                    ),
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        color: AppColors.recoveryRed.withOpacity(0.15),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.shield, color: AppColors.recoveryRed, size: 44),
                    ).animate(onPlay: (c) => c.repeat(reverse: true)).scaleXY(begin: 0.95, end: 1.08, duration: 1400.ms),
                  ],
                ),
              ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.08, end: 0),
              SizedBox(height: 16),

              // HALT Trigger Distribution & Analytics Card
              Builder(builder: (context) {
                final history = widget.repository.recoveryHistory;
                final Map<String, int> tagCounts = {
                  'Hungry': 0,
                  'Angry': 0,
                  'Lonely': 0,
                  'Tired': 0,
                  'Stressed': 0,
                  'Bored': 0,
                };
                int totalClean = 0;
                int totalSlips = 0;

                for (var log in history) {
                  if (log.isCleanDay) {
                    totalClean++;
                  } else {
                    totalSlips++;
                  }
                  for (var t in log.haltTriggers) {
                    if (tagCounts.containsKey(t)) {
                      tagCounts[t] = (tagCounts[t] ?? 0) + 1;
                    }
                  }
                }

                final maxCount = tagCounts.values.fold(1, (a, b) => a > b ? a : b);

                return Container(
                  padding: EdgeInsets.all(20),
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
                          Text('HALT TRIGGER DISTRIBUTION & ANALYTICS', style: AppTypography.mono(size: 11, color: AppColors.recoveryRed).copyWith(fontWeight: FontWeight.w700)),
                          Text('${history.length} LOGS TOTAL', style: AppTypography.mono(size: 10, color: AppColors.textMuted)),
                        ],
                      ),
                      SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: Container(
                              padding: EdgeInsets.all(10),
                              decoration: BoxDecoration(color: AppColors.physical.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
                              child: Column(
                                children: [
                                  Text('$totalClean', style: AppTypography.title(size: 18, color: AppColors.physical)),
                                  Text('Clean Days', style: AppTypography.mono(size: 10, color: AppColors.textMuted)),
                                ],
                              ),
                            ),
                          ),
                          SizedBox(width: 8),
                          Expanded(
                            child: Container(
                              padding: EdgeInsets.all(10),
                              decoration: BoxDecoration(color: AppColors.recoveryRed.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
                              child: Column(
                                children: [
                                  Text('$totalSlips', style: AppTypography.title(size: 18, color: AppColors.recoveryRed)),
                                  Text('Reframed Slips', style: AppTypography.mono(size: 10, color: AppColors.textMuted)),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 14),
                      Text('Frequency of Trigger Tags:', style: AppTypography.mono(size: 11, color: AppColors.textMuted)),
                      SizedBox(height: 8),
                      ...tagCounts.entries.map((entry) {
                        final ratio = entry.value / maxCount;
                        return Padding(
                          padding: EdgeInsets.symmetric(vertical: 3),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 70,
                                child: Text(entry.key, style: AppTypography.mono(size: 11, color: AppColors.textPrimary)),
                              ),
                              SizedBox(width: 8),
                              Expanded(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(4),
                                  child: LinearProgressIndicator(
                                    value: ratio,
                                    minHeight: 8,
                                    backgroundColor: AppColors.surfaceElevated,
                                    valueColor: AlwaysStoppedAnimation<Color>(entry.value > 0 ? AppColors.recoveryRed : AppColors.surfaceElevated),
                                  ),
                                ),
                              ),
                              SizedBox(width: 8),
                              SizedBox(
                                width: 24,
                                child: Text('${entry.value}', textAlign: TextAlign.end, style: AppTypography.mono(size: 11, color: AppColors.textMuted)),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ],
                  ),
                );
              }),
              SizedBox(height: 16),

              // Recovery Protocol Documentation & Principles Card
              Container(
                padding: EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.card),
                  border: Border.all(color: AppColors.work.withValues(alpha: 0.35), width: 1.2),
                ),
                child: Theme(
                  data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(
                    initiallyExpanded: false,
                    leading: Icon(Icons.menu_book, color: AppColors.work, size: 22),
                    title: Text('RECOVERY SYSTEM PROTOCOL DOCUMENTATION', style: AppTypography.title(size: 14).copyWith(fontWeight: FontWeight.bold)),
                    subtitle: Text('Understand urge-surfing, HALT tags, and encryption privacy', style: AppTypography.body(size: 11, color: AppColors.textMuted)),
                    children: [
                      Padding(
                        padding: EdgeInsets.only(top: 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '• 🌊 3-Minute Urge Surfing: Brain cravings peak and decline within 180 seconds. The breathing wave guides 4s inhales & 6s exhales to ride out the urge physically.\n\n'
                              '• 🏷️ HALT Trigger Diagnostics: Relapses rarely happen without precursor states (Hungry, Angry, Lonely, Tired, Stressed, Bored). Logging these tags identifies your vulnerability patterns.\n\n'
                              '• 🔐 100% Offline Encryption: All recovery history logs, private notes, and custom voice recordings are stored locally in your encrypted app database.\n\n'
                              '• ✝️ Grace Reframe: Relapses are logged as data, not verdicts. Moral shame leads to full relapse cycles, whereas self-compassionate data logging builds long-term victory.',
                              style: AppTypography.body(size: 12, color: AppColors.textPrimary).copyWith(height: 1.5),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 20),

              // Coping Toolkit Card (Urge Surf / Flee Alarm)
              Builder(
                builder: (context) {
                  final moodColor = AppTheme.getPrimaryColor(widget.repository.todayLog.mood);
                  final isFleeActive = widget.repository.isFleeAlarmActive;

                  return Container(
                    padding: EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppRadius.card),
                      border: Border.all(color: moodColor.withOpacity(0.5), width: 1.5),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('COPING TOOLKIT & EMERGENCY FLEE', style: AppTypography.mono(size: 11, color: moodColor).copyWith(fontWeight: FontWeight.w700)),
                            Container(
                              padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(color: moodColor.withOpacity(0.18), borderRadius: BorderRadius.circular(8)),
                              child: Text('MOOD THEME MATCHED', style: AppTypography.mono(size: 9, color: moodColor).copyWith(fontWeight: FontWeight.bold)),
                            ),
                          ],
                        ),
                        SizedBox(height: 14),
                        Text('Treat every craving like a wave: drop your phone, hit the flee alarm, and breathe through 3 minutes.', style: AppTypography.body(size: 14, color: AppColors.textPrimary).copyWith(height: 1.5)),
                        SizedBox(height: 18),

                        // FLEE ALARM EMERGENCY BUTTON
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: () {
                              final nextState = !isFleeActive;
                              widget.repository.triggerFleeAlarm(nextState);
                              if (nextState) {
                                _startUrgeSurf();
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('🚨 FLEE ALARM TRIGGERED! Get away from triggers & start breathing!'),
                                    backgroundColor: moodColor,
                                    duration: const Duration(seconds: 4),
                                  ),
                                );
                              } else {
                                _stopUrgeSurf();
                              }
                              setState(() {});
                            },
                            icon: Icon(isFleeActive ? Icons.notifications_off : Icons.warning_amber_rounded, color: isFleeActive ? Colors.white : Colors.black, size: 20),
                            label: Text(
                              isFleeActive ? 'DISARM FLEE ALARM' : '🚨 TRIGGER FLEE ALARM (EMERGENCY ESCAPE)',
                              style: AppTypography.title(size: 13, color: isFleeActive ? Colors.white : Colors.black).copyWith(fontWeight: FontWeight.bold),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: isFleeActive ? AppColors.recoveryRed : moodColor,
                              padding: EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                        ),
                        SizedBox(height: 24),

                    // Urge Surf Timer Display / Wave
                    if (_isUrgeSurfActive) ...[
                      Center(
                        child: Column(
                          children: [
                            SizedBox(
                              width: 180,
                              height: 180,
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  AnimatedContainer(
                                    duration: const Duration(seconds: 4),
                                    curve: Curves.easeInOutSine,
                                    width: (_urgeSurfSecondsRemaining % 8 < 4) ? 170 : 130,
                                    height: (_urgeSurfSecondsRemaining % 8 < 4) ? 170 : 130,
                                    decoration: BoxDecoration(
                                      color: AppColors.recoveryRed.withOpacity(0.2),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        '${(_urgeSurfSecondsRemaining ~/ 60).toString().padLeft(2, '0')}:${(_urgeSurfSecondsRemaining % 60).toString().padLeft(2, '0')}',
                                        style: AppTypography.displayBlack(size: 38, color: AppColors.recoveryRed),
                                      ),
                                      Text(
                                        (_urgeSurfSecondsRemaining % 8 < 4) ? 'INHALE 4s...' : 'EXHALE 6s...',
                                        style: AppTypography.mono(size: 11, color: AppColors.textPrimary),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(height: 16),
                            OutlinedButton.icon(
                              onPressed: _stopUrgeSurf,
                              icon: Icon(Icons.stop, color: AppColors.textMuted),
                              label: Text('Stop Wave Timer', style: AppTypography.title(size: 13, color: AppColors.textMuted)),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: 20),
                    ] else ...[
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _startUrgeSurf,
                          icon: Icon(Icons.waves, color: Colors.white),
                          label: Text('Start 3-Minute Urge-Surf Breathing Wave', style: AppTypography.title(size: 14, color: Colors.white)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.recoveryRed,
                            padding: EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.button)),
                          ),
                        ),
                      ),
                      SizedBox(height: 14),
                    ],

                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _callAccountability,
                            icon: Icon(Icons.phone, color: AppColors.recoveryRed, size: 18),
                            label: Text('Call Contact', style: AppTypography.title(size: 13, color: AppColors.recoveryRed)),
                            style: OutlinedButton.styleFrom(
                              padding: EdgeInsets.symmetric(vertical: 14),
                              side: BorderSide(color: AppColors.recoveryRed),
                            ),
                          ),
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _smsAccountability,
                            icon: Icon(Icons.sms, color: AppColors.recoveryRed, size: 18),
                            label: Text('Text Contact', style: AppTypography.title(size: 13, color: AppColors.recoveryRed)),
                            style: OutlinedButton.styleFrom(
                              padding: EdgeInsets.symmetric(vertical: 14),
                              side: BorderSide(color: AppColors.recoveryRed),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ).animate().fadeIn(duration: 450.ms).slideY(begin: 0.1, end: 0),
              SizedBox(height: 20),

              // 🔥 FREEDOM DECLARATION & PRAYER CARD
              Container(
                padding: EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.card),
                  border: Border.all(color: AppColors.spiritual.withOpacity(0.5), width: 1.5),
                  gradient: LinearGradient(
                    colors: [AppColors.surface, AppColors.spiritual.withOpacity(0.08)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.local_fire_department, color: AppColors.spiritual, size: 22),
                            SizedBox(width: 8),
                            Text('FREEDOM DECLARATION & PRAYER', style: AppTypography.mono(size: 11, color: AppColors.spiritual).copyWith(fontWeight: FontWeight.bold)),
                          ],
                        ),
                        Container(
                          padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(color: AppColors.spiritual.withOpacity(0.18), borderRadius: BorderRadius.circular(6)),
                          child: Text('FAITH ANCHOR', style: AppTypography.mono(size: 9, color: AppColors.spiritual).copyWith(fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                    SizedBox(height: 12),
                    Text('"I will not look back. I will not return to what the Lord has delivered me from..."', style: AppTypography.title(size: 15).copyWith(height: 1.4, fontStyle: FontStyle.italic)),
                    SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _showFreedomDeclarationModal,
                        icon: Icon(Icons.auto_awesome, color: Colors.black, size: 18),
                        label: Text('OPEN DECLARATION & LISTEN OUT LOUD', style: AppTypography.mono(size: 11, color: Colors.black).copyWith(fontWeight: FontWeight.bold)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.spiritual,
                          padding: EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                  ],
                ),
              ).animate().fadeIn(duration: 450.ms).slideY(begin: 0.1, end: 0),
              SizedBox(height: 20),

              // Daily Check-In & HALT Triggers Card
              Container(
                padding: EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.card),
                  border: Border.all(color: AppColors.surfaceElevated, width: 1.2),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('DAILY RECOVERY LOG & HALT TRIGGERS', style: AppTypography.mono(size: 11, color: AppColors.recoveryRed).copyWith(fontWeight: FontWeight.w700)),
                    SizedBox(height: 14),
                    Text('Log Today\'s Status:', style: AppTypography.title(size: 16)),
                    SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () {
                              widget.repository.logRecoveryDay(clean: true, triggers: _selectedTriggers, note: _noteController.text);
                              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Clean Day Logged! +1 to Private Recovery Streak.')));
                              setState(() {});
                            },
                            icon: Icon(Icons.check_circle, color: AppColors.bg),
                            label: Text('Log Clean Day', style: AppTypography.title(size: 14, color: AppColors.bg)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.physical,
                              padding: EdgeInsets.symmetric(vertical: 14),
                            ),
                          ),
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {
                              widget.repository.logRecoveryDay(clean: false, triggers: _selectedTriggers, note: _noteController.text);
                              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Slip logged as data, not verdict. Grace abounds.')));
                              setState(() {});
                            },
                            icon: Icon(Icons.restart_alt, color: AppColors.textMuted),
                            label: Text('Log Slip (Data)', style: AppTypography.title(size: 14, color: AppColors.textMuted)),
                            style: OutlinedButton.styleFrom(
                              padding: EdgeInsets.symmetric(vertical: 14),
                              side: BorderSide(color: AppColors.textMuted),
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 22),
                    Text('HALT Trigger Tags (Hungry, Angry, Lonely, Tired, Stressed, Bored):', style: AppTypography.mono(size: 12, color: AppColors.textMuted)),
                    SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: ['Hungry', 'Angry', 'Lonely', 'Tired', 'Stressed', 'Bored'].map((tag) {
                        final sel = _selectedTriggers.contains(tag);
                        return FilterChip(
                          label: Text(tag, style: AppTypography.mono(size: 12, color: sel ? Colors.white : AppColors.textPrimary)),
                          selected: sel,
                          selectedColor: AppColors.recoveryRed,
                          backgroundColor: AppColors.surfaceElevated,
                          onSelected: (val) => _toggleTrigger(tag),
                        );
                      }).toList(),
                    ),
                    SizedBox(height: 18),
                    TextField(
                      controller: _noteController,
                      maxLines: 2,
                      style: AppTypography.body(size: 14),
                      decoration: InputDecoration(
                        hintText: 'Private encrypted note: What triggered the urge? What coping tool helped?',
                        hintStyle: AppTypography.body(size: 13, color: AppColors.textMuted),
                        filled: true,
                        fillColor: AppColors.surfaceElevated,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 20),

              // Self-Compassion Reframe Card (Section 5 & 6.5)
              Container(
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
                      children: [
                        Icon(Icons.favorite, color: AppColors.recoveryRed, size: 20),
                        SizedBox(width: 8),
                        Text('THEOLOGY & PSYCHOLOGY REFRAME', style: AppTypography.mono(size: 11, color: AppColors.recoveryRed).copyWith(fontWeight: FontWeight.w700)),
                      ],
                    ),
                    SizedBox(height: 14),
                    Text('Abstinence Violation Effect & Grace', style: AppTypography.title(size: 16)),
                    SizedBox(height: 8),
                    Text(
                      'Research proves that all-or-nothing shame is what turns a minor lapse into a full relapse. A slip is logged purely as data, not a moral verdict.\n\n'
                      '« If we confess our sins, he is faithful and just to forgive us our sins, and to cleanse us from all unrighteousness. » (1 John 1:9)\n\n'
                      '« There is therefore now no condemnation to them which are in Christ Jesus. » (Romans 8:1)',
                      style: AppTypography.body(size: 13, color: AppColors.textPrimary).copyWith(height: 1.6),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 32),

              // History Logs
              Text('PRIVATE LOGGING HISTORY', style: AppTypography.mono(size: 12, color: AppColors.textMuted).copyWith(fontWeight: FontWeight.w700)),
              SizedBox(height: 16),
              if (widget.repository.recoveryHistory.isEmpty)
                Text('No logs yet. Your journey starts today.', style: AppTypography.body(size: 14, color: AppColors.textMuted))
              else
                ...widget.repository.recoveryHistory.reversed.take(10).map((log) {
                  return Container(
                    margin: EdgeInsets.only(bottom: 12),
                    padding: EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceElevated,
                      borderRadius: BorderRadius.circular(12),
                      border: Border(left: BorderSide(color: log.isCleanDay ? AppColors.physical : AppColors.recoveryRed, width: 4)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(log.dateString, style: AppTypography.title(size: 15)),
                            Container(
                              padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: log.isCleanDay ? AppColors.physical.withOpacity(0.2) : AppColors.recoveryRed.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                log.isCleanDay ? 'CLEAN' : 'SLIP',
                                style: AppTypography.mono(size: 10, color: log.isCleanDay ? AppColors.physical : AppColors.recoveryRed),
                              ),
                            ),
                          ],
                        ),
                        if (log.haltTriggers.isNotEmpty) ...[
                          SizedBox(height: 12),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: log.haltTriggers.map((t) => Container(
                              padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(6)),
                              child: Text(t, style: AppTypography.mono(size: 10, color: AppColors.textMuted)),
                            )).toList(),
                          ),
                        ],
                        if (log.encryptedNote != null && log.encryptedNote!.isNotEmpty) ...[
                          SizedBox(height: 12),
                          Text('"${log.encryptedNote}"', style: AppTypography.body(size: 13, color: AppColors.textMuted).copyWith(fontStyle: FontStyle.italic)),
                        ],
                      ],
                    ),
                  );
                }).toList(),
              SizedBox(height: 100),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPinLockScreen() {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            children: [
              Align(
                alignment: Alignment.topRight,
                child: IconButton(
                  onPressed: () {
                    if (widget.onClose != null) {
                      widget.onClose!();
                    } else if (Navigator.canPop(context)) {
                      Navigator.pop(context);
                    }
                  },
                  icon: const Icon(Icons.close, color: AppColors.textPrimary),
                  style: IconButton.styleFrom(backgroundColor: AppColors.surfaceElevated),
                ),
              ),
              const Spacer(),
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: AppColors.recoveryRed.withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.lock_outline, color: AppColors.recoveryRed, size: 36),
              ),
              const SizedBox(height: 20),
              Text(
                'RECOVERY LAYER LOCKED',
                style: AppTypography.mono(size: 11, color: AppColors.recoveryRed).copyWith(
                  letterSpacing: 1.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Enter 4-Digit PIN',
                style: AppTypography.displayBold(size: 22),
              ),
              const SizedBox(height: 8),
              Text(
                _pinError ? 'Incorrect PIN. Please try again.' : 'This section is private and protected.',
                style: AppTypography.body(
                  size: 13,
                  color: _pinError ? const Color(0xFFFF5252) : AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 32),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(4, (index) {
                  final isFilled = index < _enteredPin.length;
                  return Container(
                    margin: const EdgeInsets.symmetric(horizontal: 10),
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isFilled ? Colors.white : Colors.transparent,
                      border: Border.all(
                        color: _pinError
                            ? const Color(0xFFFF5252)
                            : (isFilled ? Colors.white : Colors.white30),
                        width: 2,
                      ),
                    ),
                  );
                }),
              ),
              const Spacer(),
              _buildPinKeypad(),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPinKeypad() {
    return Column(
      children: [
        for (var row in [
          ['1', '2', '3'],
          ['4', '5', '6'],
          ['7', '8', '9'],
          ['C', '0', '<'],
        ])
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: row.map((key) {
                return GestureDetector(
                  onTap: () => _handleKeyPress(key),
                  child: Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: const Color(0xFF1A1A22),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white12),
                    ),
                    alignment: Alignment.center,
                    child: key == '<'
                        ? const Icon(Icons.backspace_outlined, color: Colors.white, size: 22)
                        : Text(
                            key,
                            style: AppTypography.title(size: 22, color: Colors.white),
                          ),
                  ),
                );
              }).toList(),
            ),
          ),
      ],
    );
  }

  void _handleKeyPress(String key) {
    if (key == 'C') {
      setState(() {
        _enteredPin = '';
        _pinError = false;
      });
      return;
    }
    if (key == '<') {
      if (_enteredPin.isNotEmpty) {
        setState(() {
          _enteredPin = _enteredPin.substring(0, _enteredPin.length - 1);
          _pinError = false;
        });
      }
      return;
    }
    if (_enteredPin.length < 4) {
      setState(() {
        _enteredPin += key;
        _pinError = false;
      });
      if (_enteredPin.length == 4) {
        final success = widget.repository.unlockRecovery(_enteredPin);
        if (success) {
          setState(() {
            _enteredPin = '';
            _pinError = false;
          });
        } else {
          setState(() {
            _pinError = true;
            _enteredPin = '';
          });
        }
      }
    }
  }
}
