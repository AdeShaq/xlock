import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../theme/app_theme.dart';

import 'package:audioplayers/audioplayers.dart';

class FleeAlarmOverlay extends StatefulWidget {
  final VoidCallback onDismiss;
  final VoidCallback onLaunchUrgeSurf;
  final VoidCallback onCallContact;
  final VoidCallback onDoPushups;

  const FleeAlarmOverlay({
    Key? key,
    required this.onDismiss,
    required this.onLaunchUrgeSurf,
    required this.onCallContact,
    required this.onDoPushups,
  }) : super(key: key);

  @override
  State<FleeAlarmOverlay> createState() => _FleeAlarmOverlayState();
}

class _FleeAlarmOverlayState extends State<FleeAlarmOverlay> {
  final AudioPlayer _audioPlayer = AudioPlayer();

  @override
  void initState() {
    super.initState();
    _playAlarm();
  }

  Future<void> _playAlarm() async {
    await _audioPlayer.setReleaseMode(ReleaseMode.loop);
    await _audioPlayer.play(AssetSource('sounds/flee_alarm.wav'));
  }

  @override
  void dispose() {
    _audioPlayer.stop();
    _audioPlayer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
      child: Container(
        color: AppColors.recoveryRed.withOpacity(0.88),
        padding: EdgeInsets.symmetric(horizontal: 28, vertical: 48),
        child: SafeArea(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.18),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.warning_amber_rounded,
                  color: Colors.white,
                  size: 64,
                ),
              ).animate(onPlay: (c) => c.repeat(reverse: true)).scaleXY(
                begin: 0.9, end: 1.15, duration: 600.ms, curve: Curves.easeInOut,
              ),
              SizedBox(height: 28),
              Text(
                'FLEE YOUTHFUL LUSTS',
                textAlign: TextAlign.center,
                style: AppTypography.displayBlack(size: 32, color: Colors.white).copyWith(
                  letterSpacing: 1.5,
                ),
              ),
              SizedBox(height: 14),
              Text(
                'STAND UP & BREAK THE CYCLE NOW.\nTreat the urge like a wave: rise, peak, and pass without giving in.',
                textAlign: TextAlign.center,
                style: AppTypography.body(size: 16, weight: FontWeight.w600, color: Colors.white.withOpacity(0.95)),
              ),
              SizedBox(height: 40),
              // Action Buttons
              _buildShortcutButton(
                icon: Icons.waves,
                title: 'Start 3-Min Urge-Surf Wave Timer',
                subtitle: 'Breathe through the wave until the craving subsides',
                onTap: () {
                  widget.onDismiss();
                  widget.onLaunchUrgeSurf();
                },
                color: Colors.white,
                textColor: AppColors.recoveryRed,
              ),
              SizedBox(height: 16),
              _buildShortcutButton(
                icon: Icons.phone_in_talk,
                title: 'Call Accountability Contact Now',
                subtitle: 'One tap reach-out to your trusted partner',
                onTap: () {
                  widget.onDismiss();
                  widget.onCallContact();
                },
                color: Colors.black.withOpacity(0.4),
                textColor: Colors.white,
              ),
              SizedBox(height: 16),
              _buildShortcutButton(
                icon: Icons.fitness_center,
                title: 'Stand Up: 20 Pushups Challenge',
                subtitle: 'Redirect physical energy immediately',
                onTap: () {
                  widget.onDismiss();
                  widget.onDoPushups();
                },
                color: Colors.black.withOpacity(0.4),
                textColor: Colors.white,
              ),
              SizedBox(height: 48),
              TextButton(
                onPressed: widget.onDismiss,
                child: Text(
                  'Dismiss Alarm (I have regained control)',
                  style: AppTypography.mono(size: 13, color: Colors.white.withOpacity(0.85)).copyWith(
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ).animate().fadeIn(duration: 300.ms);
  }

  Widget _buildShortcutButton({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    required Color color,
    required Color textColor,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(AppRadius.card),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.25),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            Icon(icon, color: textColor, size: 28),
            SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTypography.title(size: 15, color: textColor),
                  ),
                  SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: AppTypography.body(
                      size: 12,
                      color: textColor == Colors.white ? Colors.white.withOpacity(0.8) : textColor.withOpacity(0.8),
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios, color: textColor, size: 16),
          ],
        ),
      ),
    );
  }
}
