import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:audioplayers/audioplayers.dart';
import '../theme/app_theme.dart';
import '../engine/milestone_engine.dart';

class BadgeUnlockedModal extends StatefulWidget {
  final MilestoneBadge badge;
  final String gender;
  final String userName;
  final VoidCallback onViewRewards;

  const BadgeUnlockedModal({
    Key? key,
    required this.badge,
    required this.gender,
    required this.userName,
    required this.onViewRewards,
  }) : super(key: key);

  static Future<void> show(
    BuildContext context, {
    required MilestoneBadge badge,
    required String gender,
    required String userName,
    required VoidCallback onViewRewards,
  }) async {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => BadgeUnlockedModal(
        badge: badge,
        gender: gender,
        userName: userName,
        onViewRewards: onViewRewards,
      ),
    );
  }

  @override
  State<BadgeUnlockedModal> createState() => _BadgeUnlockedModalState();
}

class _BadgeUnlockedModalState extends State<BadgeUnlockedModal> {
  final AudioPlayer _audioPlayer = AudioPlayer();

  @override
  void initState() {
    super.initState();
    _playTriumphantSound();
  }

  Future<void> _playTriumphantSound() async {
    try {
      await _audioPlayer.play(AssetSource('sounds/badge_unlocked.wav'));
    } catch (_) {}
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final badgeName = widget.badge.getName(widget.gender);
    final quote = widget.badge.getQuote(widget.gender, widget.userName);
    const accentColor = Color(0xFFA855F7); // Vibrant purple accent from media_1788561304012.jpg

    return Dialog(
      backgroundColor: const Color(0xFF16161E),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(28),
        side: BorderSide(color: accentColor.withOpacity(0.35), width: 1.5),
      ),
      child: Stack(
        children: [
          // Close button at top right
          Positioned(
            top: 16,
            right: 16,
            child: InkWell(
              onTap: () => Navigator.of(context).pop(),
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.08),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.close, color: Colors.white70, size: 18),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(24, 32, 24, 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Top Header: "NEW ACHIEVEMENT UNLOCKED" (Matching media_1788561304012.jpg)
                Text(
                  'NEW ACHIEVEMENT',
                  style: AppTypography.displayBold(size: 20, color: Colors.white)
                      .copyWith(letterSpacing: 1.2),
                ).animate().fadeIn(duration: 300.ms).slideY(begin: -0.1),
                Text(
                  'UNLOCKED',
                  style: AppTypography.displayBold(size: 20, color: Colors.white)
                      .copyWith(letterSpacing: 1.2),
                ).animate().fadeIn(delay: 100.ms, duration: 300.ms),

                const SizedBox(height: 12),

                // Badge Title (e.g. "GOLD BEGINNER")
                Text(
                  badgeName.toUpperCase(),
                  style: AppTypography.title(size: 15, color: accentColor)
                      .copyWith(fontWeight: FontWeight.w900, letterSpacing: 1.5),
                  textAlign: TextAlign.center,
                ).animate().fadeIn(delay: 200.ms),

                const SizedBox(height: 20),

                // Center Trophy / Badge with sunburst radial glow
                Stack(
                  alignment: Alignment.center,
                  children: [
                    // Sunburst glow
                    Container(
                      width: 170,
                      height: 170,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            accentColor.withOpacity(0.35),
                            accentColor.withOpacity(0.08),
                            Colors.transparent,
                          ],
                          stops: const [0.0, 0.55, 1.0],
                        ),
                      ),
                    ),
                    // Badge / Trophy image
                    Container(
                      height: 150,
                      width: 150,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.5),
                            blurRadius: 16,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: Image.asset(
                          widget.badge.assetPath,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => Container(
                            color: const Color(0xFF22222E),
                            child: const Icon(Icons.emoji_events_rounded, size: 70, color: Color(0xFFFFB800)),
                          ),
                        ),
                      ),
                    ).animate().scale(delay: 250.ms, duration: 600.ms, curve: Curves.elasticOut),
                  ],
                ),

                const SizedBox(height: 20),

                // Pill Badge: "EARNED +250 XP" (Matching media_1788561304012.jpg)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(100),
                    border: Border.all(color: Colors.white.withOpacity(0.15)),
                  ),
                  child: Text(
                    'EARNED +250 XP',
                    style: AppTypography.mono(size: 11, color: Colors.white)
                        .copyWith(fontWeight: FontWeight.w900, letterSpacing: 1.2),
                  ),
                ).animate().fadeIn(delay: 400.ms),

                const SizedBox(height: 14),

                // Subtitle / Quote
                Text(
                  quote.isNotEmpty ? quote : "Congratulations! You've crushed this milestone and unlocked new discipline XP!",
                  style: AppTypography.body(size: 13, color: AppColors.textMuted),
                  textAlign: TextAlign.center,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ).animate().fadeIn(delay: 500.ms),

                const SizedBox(height: 26),

                // Large Pill Button: "CONTINUE" (Matching media_1788561304012.jpg with Black Text)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                      widget.onViewRewards();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: accentColor,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                      elevation: 8,
                    ),
                    child: const Text(
                      'CONTINUE',
                      style: TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ),
                ).animate().fadeIn(delay: 600.ms).slideY(begin: 0.15),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
