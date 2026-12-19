import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:audioplayers/audioplayers.dart';
import '../theme/app_theme.dart';
import '../data/app_repository.dart';
import '../models/daily_log.dart';
import '../engine/milestone_engine.dart';

class RewardsScreen extends StatelessWidget {
  final AppRepository repository;

  const RewardsScreen({Key? key, required this.repository}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final gender = repository.profile.gender;
    final userName = repository.profile.firstName;
    final streak = repository.currentStreak;
    final allMilestones = MilestoneEngine.getAllMilestones();
    final unlocked = MilestoneEngine.getUnlockedBadges(streak);
    final locked = MilestoneEngine.getLockedBadges(streak);

    // Orange theme for streak & rewards per user design spec & reference image
    const accentOrange = Color(0xFFFF7A00);
    const darkCardBg = Color(0xFF161618);

    // Calculate next reward milestone
    int nextMilestoneDays = 7;
    int nextRewardXP = 50;
    if (streak < 7) {
      nextMilestoneDays = 7;
      nextRewardXP = 50;
    } else if (streak < 14) {
      nextMilestoneDays = 14;
      nextRewardXP = 200;
    } else if (streak < 21) {
      nextMilestoneDays = 21;
      nextRewardXP = 500;
    } else {
      nextMilestoneDays = 28;
      nextRewardXP = 1000;
    }

    return Scaffold(
      backgroundColor: const Color(0xFF0D0D0E),
      body: SafeArea(
        child: Column(
          children: [
            // Top Navigation Bar (< Home)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  InkWell(
                    onTap: () => Navigator.pop(context),
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                      child: Row(
                        children: [
                          const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 16),
                          const SizedBox(width: 6),
                          Text(
                            'Home',
                            style: AppTypography.title(size: 15, color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: accentOrange.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(100),
                      border: Border.all(color: accentOrange.withOpacity(0.3)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.bolt, color: accentOrange, size: 16),
                        const SizedBox(width: 4),
                        Text(
                          '${streak * 50} XP',
                          style: AppTypography.mono(size: 12, color: accentOrange)
                              .copyWith(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Scrollable Content
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  children: [
                    const SizedBox(height: 12),

                    // Radiant Glowing Flame Hero Section (Matching media_1788561313655.jpg)
                    Center(
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          // Radiant background halo
                          Container(
                            width: 140,
                            height: 140,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [
                                  accentOrange.withOpacity(0.35),
                                  accentOrange.withOpacity(0.12),
                                  Colors.transparent,
                                ],
                                stops: const [0.0, 0.5, 1.0],
                              ),
                            ),
                          ),
                          // Subtle particle ring
                          Container(
                            width: 110,
                            height: 110,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: accentOrange.withOpacity(0.25),
                                width: 1.5,
                              ),
                            ),
                          ),
                          // Glowing flame icon
                          Icon(
                            Icons.local_fire_department_rounded,
                            size: 68,
                            color: accentOrange,
                          ).animate(onPlay: (c) => c.repeat(reverse: true))
                              .scale(begin: const Offset(1.0, 1.0), end: const Offset(1.06, 1.06), duration: 1500.ms),
                        ],
                      ),
                    ),

                    const SizedBox(height: 8),

                    // Streak Number
                    Text(
                      '$streak',
                      style: AppTypography.displayBold(size: 48, color: Colors.white),
                    ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.1),

                    Text(
                      'days streak',
                      style: AppTypography.title(size: 16, color: Colors.white70),
                    ),

                    const SizedBox(height: 6),

                    Text(
                      'Keep disciplined daily to increase your rewards.',
                      style: AppTypography.body(size: 13, color: AppColors.textMuted),
                      textAlign: TextAlign.center,
                    ),

                    const SizedBox(height: 24),

                    // 7-Day Week Card (Matching media_1788561313655.jpg)
                    _build7DayWeekCard(streak, accentOrange, darkCardBg),

                    const SizedBox(height: 18),

                    // Next Reward Milestone Card (Matching media_1788561313655.jpg)
                    _buildMilestoneRewardCard(streak, nextMilestoneDays, nextRewardXP, accentOrange, darkCardBg),

                    const SizedBox(height: 28),

                    // Badges Grid Section
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'ACHIEVEMENTS & BADGES',
                            style: AppTypography.mono(size: 12, color: accentOrange)
                                .copyWith(fontWeight: FontWeight.w800, letterSpacing: 1.5),
                          ),
                          Text(
                            '${unlocked.length}/${allMilestones.length} Unlocked',
                            style: AppTypography.body(size: 12, color: AppColors.textMuted),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Badges Grid
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: allMilestones.length,
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisSpacing: 14,
                        crossAxisSpacing: 14,
                        childAspectRatio: 0.74,
                      ),
                      itemBuilder: (context, index) {
                        final badge = allMilestones[index];
                        final isUnlocked = streak >= badge.dayRequired;
                        if (isUnlocked) {
                          return _UnlockedBadgeCard(
                            badge: badge,
                            gender: gender,
                            userName: userName,
                            index: index,
                            accentColor: accentOrange,
                          );
                        } else {
                          return _LockedBadgeCard(
                            badge: badge,
                            gender: gender,
                            currentStreak: streak,
                          );
                        }
                      },
                    ),

                    const SizedBox(height: 30),

                    // Bottom Continue Button (Rounded capsule, Vibrant Orange, Black Text)
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () => Navigator.pop(context),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: accentOrange,
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(vertical: 18),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                          ),
                          elevation: 6,
                        ),
                        child: const Text(
                          'Continue',
                          style: TextStyle(
                            color: Colors.black,
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 30),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _build7DayWeekCard(int streak, Color accentOrange, Color darkCardBg) {
    const days = ['Sun', 'Mon', 'Tue', 'Wed', 'Thur', 'Fri', 'Sat'];
    final now = DateTime.now();
    // Sunday as 0
    final currentDayOfWeek = now.weekday % 7; 

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      decoration: BoxDecoration(
        color: darkCardBg,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(7, (i) {
              final isToday = i == currentDayOfWeek;
              return Text(
                days[i],
                style: AppTypography.title(
                  size: 11,
                  color: isToday ? accentOrange : AppColors.textMuted,
                ).copyWith(fontWeight: isToday ? FontWeight.bold : FontWeight.normal),
              );
            }),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(7, (i) {
              final isToday = i == currentDayOfWeek;
              final isPast = i < currentDayOfWeek;
              final dayDate = now.subtract(Duration(days: currentDayOfWeek - i));
              final dateStr = '${dayDate.year.toString().padLeft(4, '0')}-${dayDate.month.toString().padLeft(2, '0')}-${dayDate.day.toString().padLeft(2, '0')}';

              bool isDone = false;
              if (isToday) {
                final recoveryClean = repository.recoveryHistory.any((r) => r.dateString == dateStr && r.isCleanDay);
                isDone = repository.todayLog.isPillarsCompleted(repository.enabledPillars, recoveryClean: recoveryClean);
              } else if (isPast) {
                final pastLog = repository.getDailyLogForDate(dateStr);
                final recoveryClean = repository.recoveryHistory.any((r) => r.dateString == dateStr && r.isCleanDay);
                isDone = pastLog.isPillarsCompleted(repository.enabledPillars, recoveryClean: recoveryClean);
              }
              final dayNumber = dayDate.day;

              if (isDone) {
                return Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: isToday
                          ? [accentOrange, const Color(0xFFFF9500)]
                          : [accentOrange.withOpacity(0.85), accentOrange],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    boxShadow: isToday
                        ? [
                            BoxShadow(
                              color: accentOrange.withOpacity(0.5),
                              blurRadius: 10,
                              spreadRadius: 1,
                            ),
                          ]
                        : null,
                  ),
                  child: Icon(
                    isToday ? Icons.local_fire_department : Icons.check,
                    color: Colors.black,
                    size: 18,
                  ),
                );
              } else {
                return Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withOpacity(0.04),
                  ),
                  child: Text(
                    '$dayNumber',
                    style: AppTypography.mono(size: 12, color: AppColors.textMuted),
                  ),
                );
              }
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildMilestoneRewardCard(
    int streak,
    int nextMilestoneDays,
    int nextRewardXP,
    Color accentOrange,
    Color darkCardBg,
  ) {
    final milestones = [
      {'days': 7, 'label': '7 Days', 'reward': '+50 SP'},
      {'days': 14, 'label': '14 Days', 'reward': '+200 SP'},
      {'days': 21, 'label': '21 Days', 'reward': '+500 SP'},
      {'days': 28, 'label': '28 Days', 'reward': 'Special'},
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: darkCardBg,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Text(
              'NEXT REWARD: +$nextRewardXP SP',
              style: AppTypography.mono(size: 11, color: Colors.white70)
                  .copyWith(fontWeight: FontWeight.w700, letterSpacing: 1.2),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: milestones.map((m) {
              final d = m['days'] as int;
              final isUnlocked = streak >= d;
              final isNextTarget = d == nextMilestoneDays;

              return Expanded(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
                  decoration: BoxDecoration(
                    color: isNextTarget
                        ? accentOrange.withOpacity(0.12)
                        : (isUnlocked ? Colors.white.withOpacity(0.04) : Colors.transparent),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isNextTarget
                          ? accentOrange
                          : (isUnlocked ? Colors.white24 : Colors.white10),
                      width: isNextTarget ? 1.5 : 1.0,
                    ),
                  ),
                  child: Column(
                    children: [
                      Text(
                        m['label'] as String,
                        style: AppTypography.body(
                          size: 11,
                          color: isNextTarget ? Colors.white : AppColors.textMuted,
                        ).copyWith(
                          decoration: isUnlocked ? TextDecoration.lineThrough : null,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        m['reward'] as String,
                        style: AppTypography.title(
                          size: 12,
                          color: isNextTarget ? accentOrange : (isUnlocked ? Colors.white54 : Colors.white),
                        ).copyWith(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _UnlockedBadgeCard extends StatelessWidget {
  final MilestoneBadge badge;
  final String gender;
  final String userName;
  final int index;
  final Color accentColor;

  const _UnlockedBadgeCard({
    required this.badge,
    required this.gender,
    required this.userName,
    required this.index,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _showBadgeDetail(context),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF161618),
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(color: accentColor.withOpacity(0.4), width: 1.2),
          boxShadow: [
            BoxShadow(
              color: accentColor.withOpacity(0.15),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            Expanded(
              flex: 3,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.asset(
                    badge.assetPath,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => Container(
                      color: const Color(0xFF222226),
                      child: Icon(Icons.emoji_events, size: 48, color: accentColor),
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              flex: 2,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                child: Column(
                  children: [
                    Text(
                      badge.getName(gender),
                      style: AppTypography.title(size: 12, color: Colors.white),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Day ${badge.dayRequired} • +250 XP',
                      style: AppTypography.mono(size: 10, color: accentColor)
                          .copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _ActionIcon(
                          icon: Icons.download,
                          onTap: () => _downloadBadge(context),
                        ),
                        const SizedBox(width: 12),
                        _ActionIcon(
                          icon: Icons.share,
                          onTap: () => _shareBadge(context),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ).animate().fadeIn(duration: 400.ms, delay: (index * 80).ms).scale(begin: const Offset(0.95, 0.95)),
    );
  }

  void _showBadgeDetail(BuildContext context) {
    try {
      final player = AudioPlayer();
      player.play(AssetSource('sounds/badge_unlocked.wav'));
    } catch (_) {}

    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: const Color(0xFF161618),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.hero)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: 150,
                child: Image.asset(
                  badge.assetPath,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => Icon(Icons.emoji_events, size: 70, color: accentColor),
                ),
              ),
              const SizedBox(height: 16),
              Text(badge.getName(gender), style: AppTypography.displayBold(size: 20, color: Colors.white)),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: accentColor.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text('Day ${badge.dayRequired} Milestone • +250 XP',
                    style: AppTypography.mono(size: 11, color: accentColor)),
              ),
              const SizedBox(height: 16),
              Text(
                badge.getQuote(gender, userName),
                style: AppTypography.body(size: 13, color: AppColors.textMuted),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ElevatedButton.icon(
                    onPressed: () => _downloadBadge(context),
                    icon: const Icon(Icons.download, size: 16, color: Colors.black),
                    label: const Text('Save', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: accentColor,
                      foregroundColor: Colors.black,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.button)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton.icon(
                    onPressed: () => _shareBadge(context),
                    icon: const Icon(Icons.share, size: 16, color: Colors.black),
                    label: const Text('Share', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.black,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.button)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _downloadBadge(BuildContext context) async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final badgeDir = Directory('${dir.path}/badges');
      if (!badgeDir.existsSync()) badgeDir.createSync(recursive: true);

      final byteData = await DefaultAssetBundle.of(context).load(badge.assetPath);
      final file = File('${badgeDir.path}/${badge.id}.jpg');
      await file.writeAsBytes(byteData.buffer.asUint8List());

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('✅ Badge saved to ${file.path}'),
            backgroundColor: accentColor,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving badge: $e'), backgroundColor: AppColors.recoveryRed),
        );
      }
    }
  }

  Future<void> _shareBadge(BuildContext context) async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final byteData = await DefaultAssetBundle.of(context).load(badge.assetPath);
      final file = File('${dir.path}/xlock_badge_${badge.id}.jpg');
      await file.writeAsBytes(byteData.buffer.asUint8List());

      final box = context.findRenderObject() as RenderBox?;
      final origin = box != null ? (box.localToGlobal(Offset.zero) & box.size) : null;

      await Share.shareXFiles(
        [XFile(file.path)],
        text: '🏆 ${badge.getName(gender)} — ${badge.getQuote(gender, userName)}\n\nEarned on XLOCK App!',
        sharePositionOrigin: origin,
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error sharing badge: $e'), backgroundColor: AppColors.recoveryRed),
        );
      }
    }
  }
}

class _LockedBadgeCard extends StatelessWidget {
  final MilestoneBadge badge;
  final String gender;
  final int currentStreak;

  const _LockedBadgeCard({
    required this.badge,
    required this.gender,
    required this.currentStreak,
  });

  @override
  Widget build(BuildContext context) {
    final daysRemaining = (badge.dayRequired - currentStreak).clamp(0, 999);

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF131315),
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Column(
        children: [
          Expanded(
            flex: 3,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Opacity(
                opacity: 0.2,
                child: Image.asset(
                  badge.assetPath,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => Container(
                    color: Colors.transparent,
                    child: const Icon(Icons.lock_outline, size: 44, color: AppColors.textMuted),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              child: Column(
                children: [
                  Text(
                    badge.getName(gender),
                    style: AppTypography.title(size: 12, color: AppColors.textMuted),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.06),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'Day ${badge.dayRequired} Milestone',
                      style: AppTypography.mono(size: 10, color: AppColors.textMuted),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$daysRemaining days to unlock',
                    style: AppTypography.body(size: 10, color: AppColors.textMuted),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionIcon extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _ActionIcon({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.08),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: 14, color: Colors.white70),
      ),
    );
  }
}
