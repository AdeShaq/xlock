import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../theme/app_theme.dart';
import '../models/prayer_log.dart';

class RotatingReminderCard extends StatefulWidget {
  final List<ScriptureVerse> verses;
  final VoidCallback? onLogReflection;

  const RotatingReminderCard({
    Key? key,
    required this.verses,
    this.onLogReflection,
  }) : super(key: key);

  @override
  State<RotatingReminderCard> createState() => _RotatingReminderCardState();
}

class _RotatingReminderCardState extends State<RotatingReminderCard> {
  int _currentIndex = 0;
  bool _isQuestionMode = false;

  void _nextCard() {
    setState(() {
      if (_isQuestionMode) {
        _isQuestionMode = false;
        _currentIndex = (_currentIndex + 1) % widget.verses.length;
      } else {
        _isQuestionMode = true;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final verse = widget.verses[_currentIndex];

    return GestureDetector(
      onTap: _nextCard,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
        padding: EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: _isQuestionMode ? AppColors.spiritual.withOpacity(0.12) : AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(
            color: _isQuestionMode ? AppColors.spiritual.withOpacity(0.4) : AppColors.surfaceElevated,
            width: 1.2,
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
                    Icon(
                      _isQuestionMode ? Icons.psychology_alt_outlined : Icons.auto_stories_outlined,
                      color: _isQuestionMode ? AppColors.spiritual : AppColors.calmRed,
                      size: 18,
                    ),
                    SizedBox(width: 8),
                    Text(
                      _isQuestionMode ? 'DAILY CHECK-IN QUESTION' : verse.category.toUpperCase(),
                      style: AppTypography.mono(
                        size: 11,
                        color: _isQuestionMode ? AppColors.spiritual : AppColors.calmRed,
                      ).copyWith(letterSpacing: 1.2, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceElevated,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'Tap to swap',
                    style: AppTypography.mono(size: 10, color: AppColors.textMuted),
                  ),
                ),
              ],
            ),
            SizedBox(height: 14),
            Text(
              _isQuestionMode
                  ? 'Have you spoken to God today? Have you really connected with him today? He loves you and wants you to know him more.'
                  : '« ${(verse.texts['KJV'] ?? verse.texts.values.first)} »',
              style: AppTypography.body(
                size: _isQuestionMode ? 15 : 14,
                weight: _isQuestionMode ? FontWeight.w600 : FontWeight.w400,
                color: AppColors.textPrimary,
              ).copyWith(height: 1.5, fontStyle: _isQuestionMode ? FontStyle.normal : FontStyle.italic),
            ),
            SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _isQuestionMode ? 'Spiritual Discipline Layer' : verse.reference,
                  style: AppTypography.mono(
                    size: 12,
                    color: _isQuestionMode ? AppColors.spiritual : AppColors.textPrimary,
                  ).copyWith(fontWeight: FontWeight.w700),
                ),
                if (widget.onLogReflection != null)
                  InkWell(
                    onTap: widget.onLogReflection,
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      child: Row(
                        children: [
                          Text(
                            'Log Check-In',
                            style: AppTypography.body(size: 12, weight: FontWeight.w600, color: AppColors.calmRed),
                          ),
                          SizedBox(width: 4),
                          Icon(Icons.arrow_forward, size: 14, color: AppColors.calmRed),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.1, end: 0, curve: Curves.easeOutQuart);
  }
}
