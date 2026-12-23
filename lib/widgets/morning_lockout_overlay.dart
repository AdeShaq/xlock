import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:audioplayers/audioplayers.dart';
import '../data/app_repository.dart';
import '../theme/app_theme.dart';
import '../screens/schedule_screen.dart';

class MorningLockoutOverlay extends StatefulWidget {
  final AppRepository repository;

  const MorningLockoutOverlay({Key? key, required this.repository}) : super(key: key);

  @override
  State<MorningLockoutOverlay> createState() => _MorningLockoutOverlayState();
}

class _MorningLockoutOverlayState extends State<MorningLockoutOverlay> {
  Timer? _timer;
  int _secondsRemaining = 30 * 60;
  final AudioPlayer _audioPlayer = AudioPlayer();

  @override
  void initState() {
    super.initState();
    _calculateRemainingTime();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      _calculateRemainingTime();
    });
  }

  void _calculateRemainingTime() {
    if (widget.repository.todayLog.morningRoutineLogged) {
      _timer?.cancel();
      widget.repository.triggerMorningLockout(false);
      return;
    }

    final endTimeStr = widget.repository.morningLockoutEndTimeStr;
    if (endTimeStr != null) {
      final endTime = DateTime.tryParse(endTimeStr);
      if (endTime != null) {
        final remaining = endTime.difference(DateTime.now()).inSeconds;
        if (remaining <= 0) {
          _timer?.cancel();
          _finishLockout();
          return;
        }
        if (mounted) {
          setState(() {
            _secondsRemaining = remaining;
          });
        }
      }
    }
  }

  Future<void> _finishLockout() async {
    try {
      await _audioPlayer.play(AssetSource('sounds/timer_beep.wav'));
    } catch (_) {}
    if (!widget.repository.todayLog.morningRoutineLogged) {
      widget.repository.toggleMorningRoutineLogged();
    }
    widget.repository.triggerMorningLockout(false);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _audioPlayer.dispose();
    super.dispose();
  }

  Future<void> _makeCall() async {
    final Uri uri = Uri.parse('tel:');
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      }
    } catch (_) {}
  }

  Future<void> _sendSms() async {
    final Uri uri = Uri.parse('sms:');
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      }
    } catch (_) {}
  }

  void _showEmergencyOverrideDialog() {
    final pinCtrl = TextEditingController();
    // Users who never set a PIN choose one here, so nobody is stuck behind the lockout.
    final isNewPin = !widget.repository.hasMorningUnlockPin;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF161620),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(Icons.shield, color: AppColors.calmOrange, size: 22),
            SizedBox(width: 8),
            Text(isNewPin ? 'SET MORNING UNLOCK PIN' : 'EMERGENCY PIN OVERRIDE', style: AppTypography.title(size: 15)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isNewPin
                  ? 'You have not set a PIN yet. Choose a 4-digit PIN to disarm Morning Phone Lockout now. You will need it next time.'
                  : 'Enter your 4-digit Morning Unlock PIN to disarm Morning Phone Lockout early.',
              style: AppTypography.body(size: 13, color: AppColors.textMuted),
            ),
            SizedBox(height: 16),
            TextField(
              controller: pinCtrl,
              obscureText: true,
              keyboardType: TextInputType.number,
              maxLength: 4,
              autofocus: true,
              style: AppTypography.mono(size: 24).copyWith(letterSpacing: 8),
              textAlign: TextAlign.center,
              decoration: InputDecoration(
                hintText: '••••',
                counterText: '',
                filled: true,
                fillColor: AppColors.surfaceElevated,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel', style: AppTypography.body(size: 14, color: AppColors.textMuted)),
          ),
          ElevatedButton(
            onPressed: () {
              final pin = pinCtrl.text.trim();
              if (isNewPin && AppRepository.isValidPin(pin)) {
                widget.repository.setMorningUnlockPin(pin);
              }
              if (widget.repository.checkMorningUnlockPin(pin)) {
                Navigator.pop(ctx);
                widget.repository.triggerMorningLockout(false);
              } else {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  SnackBar(content: Text(isNewPin ? 'PIN must be exactly 4 digits' : 'Incorrect Morning Unlock PIN')),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.calmOrange),
            child: Text(isNewPin ? 'Save & Disarm' : 'Disarm Lockout', style: AppTypography.title(size: 14, color: Colors.black)),
          ),
        ],
      ),
    );
  }

  String _formatTimer(int totalSecs) {
    final m = (totalSecs ~/ 60).toString().padLeft(2, '0');
    final s = (totalSecs % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: const Color(0xFF0A0A0E),
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              padding: EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight - 40),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Header
                    Column(
                      children: [
                        Container(
                          padding: EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppColors.calmOrange.withOpacity(0.18),
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.calmOrange.withOpacity(0.3),
                                blurRadius: 20,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                          child: Icon(Icons.wb_sunny_outlined, color: AppColors.calmOrange, size: 36),
                        ),
                        SizedBox(height: 16),
                        Text(
                          '🌅 MORNING PHONE LOCKOUT',
                          style: AppTypography.mono(size: 12, color: AppColors.calmOrange).copyWith(fontWeight: FontWeight.bold, letterSpacing: 1.5),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Disconnect from screen distractions for 30 minutes. Consecrate your morning.',
                          style: AppTypography.body(size: 14, color: AppColors.textMuted),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),

                    // Countdown Timer Display
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 32, vertical: 28),
                      decoration: AppTheme.innerGlowDecoration(
                        glowColor: AppColors.calmOrange,
                        borderRadius: 24,
                        bgColor: const Color(0xFF14141E),
                        borderWidth: 2,
                      ),
                      child: Column(
                        children: [
                          Text(
                            _formatTimer(_secondsRemaining),
                            style: AppTypography.mono(size: 48, color: AppColors.calmOrange).copyWith(fontWeight: FontWeight.bold, letterSpacing: 4),
                          ),
                          SizedBox(height: 8),
                          Text(
                            'LOCKOUT TIMER REMAINING',
                            style: AppTypography.mono(size: 10, color: AppColors.textMuted).copyWith(letterSpacing: 1.2),
                          ),
                        ],
                      ),
                    ).animate(onPlay: (c) => c.repeat(reverse: true)).shimmer(duration: 2000.ms, color: AppColors.calmOrange.withOpacity(0.15)),

                    // Morning Consecration Guidance Checklist
                    Container(
                      padding: EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: const Color(0xFF14141E),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.surfaceElevated),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('MORNING CONSECRATION CHECKLIST', style: AppTypography.mono(size: 11, color: AppColors.calmOrange).copyWith(fontWeight: FontWeight.bold)),
                          SizedBox(height: 12),
                          _buildCheckItem('💧 Drink a full glass of salt water'),
                          _buildCheckItem('🧘 5 minutes of quiet prayer & scripture'),
                          _buildCheckItem('🏋️ Complete your pushup & hand grip reps'),
                          _buildCheckItem('🌅 Step outside for natural light & fresh air'),
                          SizedBox(height: 16),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (ctx) => ScheduleScreen(repository: widget.repository)),
                                );
                              },
                              icon: Icon(Icons.calendar_today, color: Colors.black, size: 18),
                              label: Text('Start Routine', style: AppTypography.title(size: 13, color: Colors.black)),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.calmOrange,
                                padding: EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Action Buttons: Phone Call, SMS, Emergency Override
                    Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: _makeCall,
                                icon: Icon(Icons.phone, color: Colors.black, size: 20),
                                label: Text('Phone Call', style: AppTypography.title(size: 13, color: Colors.black)),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.calmOrange,
                                  padding: EdgeInsets.symmetric(vertical: 14),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                              ),
                            ),
                            SizedBox(width: 12),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _sendSms,
                                icon: Icon(Icons.message, color: AppColors.calmOrange, size: 20),
                                label: Text('Send SMS', style: AppTypography.title(size: 13, color: AppColors.calmOrange)),
                                style: OutlinedButton.styleFrom(
                                  side: BorderSide(color: AppColors.calmOrange, width: 1.5),
                                  padding: EdgeInsets.symmetric(vertical: 14),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 10),
                        TextButton.icon(
                          onPressed: _showEmergencyOverrideDialog,
                          icon: Icon(Icons.lock_open, color: AppColors.textMuted, size: 16),
                          label: Text('Emergency PIN Override', style: AppTypography.mono(size: 11, color: AppColors.textMuted)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCheckItem(String text) {
    return Padding(
      padding: EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(Icons.check_circle_outline, color: AppColors.calmOrange, size: 18),
          SizedBox(width: 10),
          Expanded(child: Text(text, style: AppTypography.body(size: 13))),
        ],
      ),
    );
  }
}
