import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../theme/app_theme.dart';
import '../data/app_repository.dart';
import 'app_shell.dart';
import 'onboarding_screen.dart';

import 'daily_evaluation_screen.dart';

class SplashScreen extends StatefulWidget {
  final AppRepository repository;
  final Future<void> platformServicesReady;

  const SplashScreen({
    Key? key,
    required this.repository,
    required this.platformServicesReady,
  }) : super(key: key);

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _navigateToNext();
  }

  Future<void> _navigateToNext() async {
    bool isNavigating = false;
    
    void proceed() {
      if (isNavigating || !mounted) return;
      isNavigating = true;
      
      Widget nextScreen;
      if (!widget.repository.hasSeenOnboarding) {
        nextScreen = OnboardingScreen(repository: widget.repository);
      } else if (widget.repository.lastEvaluationDate != widget.repository.todayString && !widget.repository.todayLog.dailyEvaluationCompleted) {
        nextScreen = DailyEvaluationScreen(repository: widget.repository);
      } else {
        nextScreen = AppShell(repository: widget.repository);
      }

      try {
        Navigator.of(context).pushReplacement(
          PageRouteBuilder(
            pageBuilder: (context, animation, secondaryAnimation) => nextScreen,
            transitionsBuilder: (context, animation, secondaryAnimation, child) {
              return FadeTransition(opacity: animation, child: child);
            },
            transitionDuration: const Duration(milliseconds: 600),
          ),
        );
      } catch (e) {
        debugPrint("Transition error: $e");
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => nextScreen),
        );
      }
    }

    // Failsafe timer: Force navigation after 6 seconds if init hangs
    Timer(const Duration(seconds: 6), () {
      if (!isNavigating && mounted) {
        proceed();
      }
    });

    try {
      // Pass the platform services future so init() can await it before scheduling
      await widget.repository.init(platformServicesReady: widget.platformServicesReady).timeout(const Duration(seconds: 8));
    } catch (e) {
      debugPrint("Repository init error: $e");
    }

    await Future.delayed(const Duration(milliseconds: 300));
    proceed();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Glowing X
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.calmOrange.withOpacity(0.3),
                    blurRadius: 40,
                    spreadRadius: 10,
                  ),
                ],
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Icon(
                    Icons.lock_outline,
                    size: 40,
                    color: AppColors.textMuted.withOpacity(0.5),
                  ).animate().scale(duration: 800.ms, curve: Curves.easeOutBack),
                  Text(
                    'X',
                    style: AppTypography.displayBlack(size: 64, color: AppColors.calmOrange),
                  ).animate().fadeIn(duration: 600.ms, delay: 300.ms).scale(duration: 500.ms, curve: Curves.easeOut),
                ],
              ),
            ),
            SizedBox(height: 32),
            Text(
              'XLOCK',
              style: AppTypography.displayBold(size: 28, color: AppColors.textPrimary),
            ).animate().fadeIn(duration: 800.ms, delay: 500.ms).slideY(begin: 0.5, end: 0, curve: Curves.easeOutCubic),
            SizedBox(height: 8),
            Text(
              'ELITE PRODUCTIVITY',
              style: AppTypography.mono(size: 12, color: AppColors.textMuted, weight: FontWeight.w700).copyWith(letterSpacing: 2),
            ).animate().fadeIn(duration: 800.ms, delay: 700.ms),
          ],
        ),
      ),
    );
  }
}
