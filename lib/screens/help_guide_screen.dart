import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../theme/app_theme.dart';
import '../data/app_repository.dart';

class HelpGuideScreen extends StatefulWidget {
  final AppRepository repository;

  const HelpGuideScreen({Key? key, required this.repository}) : super(key: key);

  @override
  State<HelpGuideScreen> createState() => _HelpGuideScreenState();
}

class _HelpGuideScreenState extends State<HelpGuideScreen> {
  final Map<int, bool> _expandedSections = {0: true};

  @override
  Widget build(BuildContext context) {
    final guideItems = [
      {
        'icon': Icons.fitness_center,
        'color': AppColors.physical,
        'title': 'Gym Mode & Progressive Overload',
        'subtitle': 'Custom Splits, Exercise GIFs & Overload Tracking',
        'content':
            '• Access Gym Mode: Tap "GYM MODE" on the Physical page to view and run your workout splits.\n'
            '• 160+ Animated Exercise GIFs: View animated form guides offline without needing internet.\n'
            '• Rest Timer: Choose rest periods (30s, 1m, 2m, 3m, 5m) that alert you when your next set begins.\n'
            '• Automatic Overload: When you log sets, reps, and weights, XLOCK automatically records your volume, marks your Physical check-in for the day, and auto-saves your progress.',
      },
      {
        'icon': Icons.flash_on,
        'color': AppColors.physical,
        'title': 'Pushups, Handgrips & Custom Trackers',
        'subtitle': 'One-Tap Logging & 30-Day Historical Trends',
        'content':
            '• One-Tap Rep Logging: Use quick +10, +25, or custom number buttons to log pushups and handgrips immediately.\n'
            '• Custom Trackers: Create your own daily metrics (e.g. Pullups, Cold Showers, Running, Pages Read) with customized targets and units.\n'
            '• 30-Day Modal Analysis: Tap on any tracker card to open the 30-day review modal showing your total volume, daily average, completion percentage, and streak consistency.\n'
            '• Real User Data: All charts and statistics reflect your actual logged activities with zero hardcoded placeholders.',
      },
      {
        'icon': Icons.circle_outlined,
        'color': AppColors.ember,
        'title': 'Composite Streak Ring & Dynamic Pillars',
        'subtitle': 'Your Custom Disciplines Powering the Ember Ring',
        'content':
            '• Dynamic Active Pillars: You choose what you track. In Settings > Core Pillars Configuration, toggle Physical, Focus, Faith, or Recovery to match your lifestyle.\n'
            '• Streak Ring Completion: The Ember Ring on Home only fills and the day counter only advances when ALL of your enabled pillars are completed for the day.\n'
            '• 30-Day Consistency Heatmap: View your trailing 30-day discipline calendar on Home. Intensity scales dynamically with your active completion ratio.\n'
            '• Auto-Saved Streaks: Your unbroken consistency is tracked and preserved daily across device restarts.',
      },
      {
        'icon': Icons.menu_book,
        'color': const Color(0xFF64B5F6),
        'title': 'Focus Pomodoro & Reading Tracker',
        'subtitle': 'Distraction-Free Deep Work & Book Mastery',
        'content':
            '• Focus Pomodoro: Set focused session intervals with background ambient audio and Kiosk lockout to eliminate notification distractions.\n'
            '• Inline Reading Logger: In the Focus tab, track your current book, minutes read, and pages read directly on the card without extra steps.\n'
            '• Dedicated Reading Timer: Tap "Start Reading Timer" when you open your physical or digital book, and tap stop to automatically log the time.\n'
            '• Library Archive: Complete books to build an encrypted archive of finished readings and insights.',
      },
      {
        'icon': Icons.church,
        'color': AppColors.spiritual,
        'title': 'Faith & Spiritual Consecration',
        'subtitle': 'Prayer Discipline, Scripture Bank & Gratitude',
        'content':
            '• Daily Scripture & Question: Meditate on the rotating biblical scripture and intentional question shown directly on the Home dashboard.\n'
            '• Spiritual Check-In: Log your daily prayer, Scripture reading, and gratitude reflection to mark the Faith pillar complete.\n'
            '• Consecration Alarms: Set dedicated anchor alarms for Morning Consecration and Night Prayer in the Alarms Hub.',
      },
      {
        'icon': Icons.security,
        'color': const Color(0xFFFF5252),
        'title': 'Recovery Screen & 4-Digit PIN Security',
        'subtitle': 'Private Layer, Clean Streaks & Emergency Flee',
        'content':
            '• 4-Digit Recovery PIN: Keep your recovery declarations and clean streaks private. Set or update your 4-digit PIN in Settings.\n'
            '• Clean Day Tracking: Log clean days to maintain your recovery streak, which feeds into your composite daily completion.\n'
            '• Emergency Flee Alarm: Instant siren and strobe override challenge designed to break negative dopamine loops and intrusive urges.\n'
            '• Accountability Contact: Configure a trusted partner in Settings for immediate phone or WhatsApp communication during critical moments.',
      },
      {
        'icon': Icons.alarm,
        'color': AppColors.spiritual,
        'title': 'Alarms & Custom Reminders Hub',
        'subtitle': 'Anchor Alarms, High-Frequency Audio & Native Pings',
        'content':
            '• Native Alarm Engine: Alarms sound with full volume enforcement even when the phone is on Do-Not-Disturb or Silent mode.\n'
            '• High-Frequency Audio: Choose from piercing high-frequency tones (Sharp Ping, Crystal Alert, Bright Chime, Electric Pulse, Focus Tone) to ensure immediate wakefulness.\n'
            '• Custom Reminders: Schedule recurring habit reminders (Daily, Weekdays, Weekly, or every X hours/minutes) with device notifications.\n'
            '• Quiet Windows: Set quiet start and end hours so non-critical habit reminders stay silent while you sleep.',
      },
      {
        'icon': Icons.view_timeline,
        'color': const Color(0xFF81C784),
        'title': 'Schedule Timeline (12-Hour Blocks & Now Laser)',
        'subtitle': '12-Hour AM/PM Timeblocks & Dynamic Live Laser',
        'content':
            '• 12-Hour Timeline: Every activity, alarm, habit, and to-do is arranged cleanly along a 12-hour AM/PM spine.\n'
            '• Live "Now" Laser: A dynamic glowing indicator displays your exact current time and current scheduled block.\n'
            '• Editable Schedules: Tap any scheduled block to edit its time, title, notes, or frequency. Create custom recurring blocks anytime.\n'
            '• Synchronized Routines: Morning consecration items and anchor alarms automatically align to your daily timeline.',
      },
      {
        'icon': Icons.download_done,
        'color': const Color(0xFF4DD0E1),
        'title': 'Data Portability & Downloads Export / Restore',
        'subtitle': 'Offline-First JSON Backup to Device Storage',
        'content':
            '• 100% Offline & Private: Your data is never sent to external servers or cloud databases. Everything lives on your device.\n'
            '• Export JSON to Downloads: In Settings, tap "Export JSON" and choose a passphrase to generate a complete encrypted backup file saved directly to your Downloads folder and open the native save/share sheet.\n'
            '• Keep Your Passphrase Safe: A lost passphrase cannot be recovered, and the backup cannot be opened without it.\n'
            '• Restore from Backup: Tap "Restore JSON" to pick any previous backup file and enter its passphrase. Older unencrypted backups still work. XLOCK will parse, verify, and restore all your streak logs, history, custom alarms, and routines.\n'
            '• Automatic Daily Auto-Save: Every action auto-saves immediately and whenever the app is closed or placed in the background.',
      },
      {
        'icon': Icons.nightlight_round,
        'color': AppColors.calmOrange,
        'title': '8 PM–10 PM Nightly Planning & End of Day Logs',
        'subtitle': 'Automatic Evening Modals & Home To-Do Integration',
        'content':
            '• Evening Focus Modals: Opening XLOCK between 8:00 PM and 10:00 PM automatically presents the Nightly To-Do and Daily Reflection prompts.\n'
            '• Home Screen To-Do Card: Positioned directly above the Streak Ring on Home, view tomorrow\'s priorities, check them off inline, or add new items on the fly.\n'
            '• Plan Tonight: Tap "Plan Tonight" anytime to open the evening goal-setting modal and establish your top 1–3 priorities for the next day.',
      },
    ];

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                AppColors.bg,
                AppColors.bg.withValues(alpha: 0.8),
                Colors.transparent,
              ],
            ),
          ),
        ),
        elevation: 0,
        title: Text('TIPS & APP GUIDE', style: AppTypography.displayBold(size: 18).copyWith(letterSpacing: 1)),
        centerTitle: true,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: AppColors.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      extendBodyBehindAppBar: true,
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppColors.bg,
              const Color(0xFF14141C),
              AppColors.bg,
            ],
          ),
        ),
        child: SafeArea(
          child: ListView(
            padding: EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          children: [
            Container(
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.ember.withValues(alpha: 0.35), width: 1.2),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.lightbulb_outline, color: AppColors.ember, size: 24),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('XLOCK OPERATING SYSTEM GUIDE', style: AppTypography.mono(size: 11, color: AppColors.ember).copyWith(fontWeight: FontWeight.bold)),
                            SizedBox(height: 4),
                            Text(
                              'Tap any section below for detailed feature tips or run the interactive feature tour.',
                              style: AppTypography.body(size: 13, color: AppColors.textMuted),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                ],
              ),
            ),
            SizedBox(height: 16),
            ...List.generate(guideItems.length, (index) {
              final item = guideItems[index];
              final isExpanded = _expandedSections[index] ?? false;
              final iconColor = item['color'] as Color;

              return Container(
                margin: EdgeInsets.only(bottom: 16),
                decoration: isExpanded 
                  ? AppTheme.innerGlowDecoration(
                      glowColor: iconColor,
                      borderRadius: AppRadius.card,
                      bgColor: const Color(0xFF181822),
                    )
                  : BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppRadius.card),
                      border: Border.all(color: AppColors.surfaceElevated, width: 1.0),
                    ),
                clipBehavior: Clip.antiAlias,
                child: Theme(
                  data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(
                    initiallyExpanded: isExpanded,
                    tilePadding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    onExpansionChanged: (val) {
                      setState(() {
                        _expandedSections[index] = val;
                      });
                    },
                    leading: Container(
                      padding: EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: iconColor.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                        border: Border.all(color: iconColor.withValues(alpha: 0.3)),
                      ),
                      child: Icon(item['icon'] as IconData, color: iconColor, size: 24),
                    ),
                    title: Text(
                      item['title'] as String,
                      style: AppTypography.title(size: 16).copyWith(fontWeight: FontWeight.bold, letterSpacing: 0.3),
                    ),
                    subtitle: Padding(
                      padding: EdgeInsets.only(top: 4.0),
                      child: Text(
                        item['subtitle'] as String,
                        style: AppTypography.mono(size: 11, color: isExpanded ? iconColor.withValues(alpha: 0.9) : AppColors.textMuted),
                      ),
                    ),
                    trailing: Icon(
                      isExpanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                      color: isExpanded ? iconColor : AppColors.textMuted,
                    ),
                    children: [
                      Container(
                        width: double.infinity,
                        padding: EdgeInsets.fromLTRB(20, 0, 20, 20),
                        child: Text(
                          item['content'] as String,
                          style: AppTypography.body(size: 14, color: AppColors.textPrimary).copyWith(height: 1.6),
                        ),
                      ).animate().fadeIn(duration: 300.ms).slideY(begin: 0.1, end: 0, curve: Curves.easeOutQuad),
                    ],
                  ),
                ),
              ).animate(delay: (index * 50).ms).fadeIn(duration: 400.ms).slideX(begin: 0.1, end: 0, curve: Curves.easeOutQuad);
            }),
          ],
        ),
        ),
      ),
    );
  }
}
