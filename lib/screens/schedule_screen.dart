import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';
import 'package:file_picker/file_picker.dart';
import 'package:audioplayers/audioplayers.dart';
import '../theme/app_theme.dart';
import '../data/app_repository.dart';
import '../widgets/backup_passphrase_dialog.dart';
import 'alarms_screen.dart';

// ─── Unified Timeline Entry ───────────────────────────────────────────────────
class _TimelineEntry {
  final String id;
  final String title;
  final String timeDisplay;
  final String? durationDisplay;
  final String type; // Anchor, Alarm, Reminder, Routine, Schedule, ToDo
  final String frequency;
  final IconData icon;
  final Color blockColor;
  final String? subtitle;
  final int sortMinutes; // minutes-from-midnight for sorting
  bool isCompleted;
  final dynamic rawRef;
  final String? description;
  final String? soundPath;

  _TimelineEntry({
    required this.id,
    required this.title,
    required this.timeDisplay,
    this.durationDisplay,
    required this.type,
    required this.frequency,
    required this.icon,
    required this.blockColor,
    this.subtitle,
    required this.sortMinutes,
    this.isCompleted = false,
    this.rawRef,
    this.description,
    this.soundPath,
  });
}

// ─── Activity Palette matching Reference UI (Vibrant on Dark) ─────────────────
class _BlockPalette {
  static const Color monochrome = Color(0xFFE2E8F0);
  static const Color workoutPink = Color(0xFFFF375F);
  static const Color showerBlue = Color(0xFF0A84FF);
  static const Color coffeeOrange = Color(0xFFFF9F0A);
  static const Color emailPurple = Color(0xFFBF5AF2);
  static const Color deepWorkCyan = Color(0xFF64D2FF);
  static const Color prayerGold = Color(0xFFFFD60A);
  static const Color todoEmerald = Color(0xFF30D158);
  static const Color nowLaserRed = Color(0xFFFF453A);
}

class ScheduleScreen extends StatefulWidget {
  final AppRepository repository;

  const ScheduleScreen({super.key, required this.repository});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;

  final AudioPlayer _audioPlayer = AudioPlayer();

  // Realtime clock for live Now line & End of day countdown
  Timer? _clockTimer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _selectedDay = _focusedDay;

    // Tick every second for live countdown & now-line
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() {
          _now = DateTime.now();
        });
      }
    });
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _audioPlayer.dispose();
    super.dispose();
  }

  // ─── Greeting ───────────────────────────────────────────────────────────────
  String _greeting() {
    final h = _now.hour;
    if (h < 12) return 'Good morning ☀️';
    if (h < 17) return 'Good afternoon 🌤️';
    return 'Good evening 🌙';
  }

  // ─── End of Day Remaining String ───────────────────────────────────────────
  String _endOfDayRemaining() {
    final midnight = DateTime(_now.year, _now.month, _now.day, 23, 59, 59);
    final diff = midnight.difference(_now);
    if (diff.isNegative) return '0 hrs, 0 min, 0 secs';
    final hours = diff.inHours;
    final minutes = diff.inMinutes % 60;
    final seconds = diff.inSeconds % 60;
    return '$hours hrs, $minutes min, $seconds secs';
  }

  // ─── Parse Time String to Minutes ──────────────────────────────────────────
  int _parseTimeToMinutes(String timeStr) {
    final clean = timeStr.trim().toUpperCase();

    // Handle "07:00 - 07:05 AM" style (take first time)
    String firstTime = clean;
    if (clean.contains('-')) {
      firstTime = clean.split('-').first.trim();
    }

    final isPm = firstTime.contains('PM');
    final isAm = firstTime.contains('AM');
    final numOnly = firstTime.replaceAll(RegExp(r'[APM\s]'), '');

    if (numOnly.contains(':')) {
      final parts = numOnly.split(':');
      int h = int.tryParse(parts[0].trim()) ?? 0;
      int m = int.tryParse(parts[1].trim()) ?? 0;
      if (isPm && h != 12) h += 12;
      if (isAm && h == 12) h = 0;
      return h * 60 + m;
    }

    if (clean.contains('INTERVAL')) return 1430;

    return 0;
  }

  // ─── Frequency Check ──────────────────────────────────────────────────────
  bool _appliesToDay(DateTime date, String frequency, List<String> customDays, [String? targetDateStr]) {
    final isWeekend = date.weekday == DateTime.saturday || date.weekday == DateTime.sunday;
    final dayName = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][date.weekday - 1];

    if (frequency == 'Daily') return true;
    if (frequency == 'Weekdays' && !isWeekend) return true;
    if (frequency == 'Weekends' && isWeekend) return true;
    if (frequency == 'Custom Days' && customDays.contains(dayName)) return true;
    if (frequency == 'Weekly') {
      if (customDays.isNotEmpty) {
        return customDays.contains(dayName);
      }
      return false;
    }
    if (frequency == 'Once') {
      if (targetDateStr != null && targetDateStr.isNotEmpty) {
        return targetDateStr == DateFormat('yyyy-MM-dd').format(date);
      }
      return isSameDay(date, DateTime.now());
    }
    return false;
  }

  // ─── Build Unified Timeline ────────────────────────────────────────────────
  List<_TimelineEntry> _buildTimelineForDay(DateTime day) {
    final entries = <_TimelineEntry>[];
    final isWeekend = day.weekday == DateTime.saturday || day.weekday == DateTime.sunday;

    // 1. System Anchors
    if (!isWeekend) {
      final sched = widget.repository.schedule;
      if (sched.wakeTime.isNotEmpty) {
        entries.add(_TimelineEntry(
          id: 'anchor_wake',
          title: 'Wake Up Anchor',
          timeDisplay: sched.wakeTime,
          durationDisplay: '15 min',
          type: 'Anchor',
          frequency: 'Weekdays',
          icon: Icons.wb_sunny_outlined,
          blockColor: _BlockPalette.coffeeOrange,
          subtitle: 'Morning wake-up anchor',
          sortMinutes: _parseTimeToMinutes(sched.wakeTime),
        ));
      }
      if (sched.prayerTime.isNotEmpty) {
        entries.add(_TimelineEntry(
          id: 'anchor_prayer',
          title: 'Night Prayer & Review',
          timeDisplay: sched.prayerTime,
          durationDisplay: '30 min',
          type: 'Anchor',
          frequency: 'Daily',
          icon: Icons.nightlight_round_outlined,
          blockColor: _BlockPalette.prayerGold,
          subtitle: 'Evening reflection anchor',
          sortMinutes: _parseTimeToMinutes(sched.prayerTime),
        ));
      }
    }

    // 2. Custom Alarms
    for (var alarm in widget.repository.customAlarms) {
      if (alarm.isEnabled && _appliesToDay(day, alarm.frequency, alarm.customDays)) {
        final freqDisplay = alarm.frequency == 'Custom Days'
            ? 'Custom (${alarm.customDays.join(', ')})'
            : alarm.frequency;
        entries.add(_TimelineEntry(
          id: alarm.id,
          title: alarm.title,
          timeDisplay: alarm.timeString,
          durationDisplay: 'Alarm',
          type: 'Alarm',
          frequency: freqDisplay,
          icon: Icons.alarm_rounded,
          blockColor: _BlockPalette.workoutPink,
          subtitle: alarm.isCutSegment ? 'Cut segment audio' : null,
          sortMinutes: _parseTimeToMinutes(alarm.timeString),
          rawRef: alarm,
          description: alarm.description,
          soundPath: alarm.soundPath,
        ));
      }
    }

    // 3. Custom Reminders
    for (var rem in widget.repository.customReminders) {
      if (rem.isEnabled && _appliesToDay(day, rem.frequency, rem.customDays)) {
        final freqDisplay = rem.frequency == 'Custom Days'
            ? 'Custom (${rem.customDays.join(', ')})'
            : rem.frequency;
        Color c = _BlockPalette.showerBlue;
        if (rem.color == 'monochrome') c = _BlockPalette.monochrome;
        else if (rem.color == 'workoutPink') c = _BlockPalette.workoutPink;
        else if (rem.color == 'showerBlue') c = _BlockPalette.showerBlue;
        else if (rem.color == 'coffeeOrange') c = _BlockPalette.coffeeOrange;
        else if (rem.color == 'emailPurple') c = _BlockPalette.emailPurple;
        else if (rem.color == 'deepWorkCyan') c = _BlockPalette.deepWorkCyan;
        else if (rem.color == 'prayerGold') c = _BlockPalette.prayerGold;
        else if (rem.color == 'todoEmerald') c = _BlockPalette.todoEmerald;
        else if (rem.color == 'nowLaserRed') c = _BlockPalette.nowLaserRed;

        entries.add(_TimelineEntry(
          id: rem.id,
          title: rem.title,
          timeDisplay: rem.timeString,
          durationDisplay: rem.intervalMinutes > 0 ? '${rem.intervalMinutes}m rep' : 'Ping',
          type: 'Reminder',
          frequency: freqDisplay,
          icon: Icons.notifications_active_outlined,
          blockColor: c,
          subtitle: rem.intervalMinutes > 0 ? 'Recurring every ${rem.intervalMinutes}m' : null,
          sortMinutes: _parseTimeToMinutes(rem.timeString),
          rawRef: rem,
          description: rem.description,
          soundPath: rem.soundPath,
        ));
      }
    }

    // 4. Custom Schedule Items
    for (var item in widget.repository.schedule.customScheduleItems) {
      final itemId = item['id'] ?? (item['time'] ?? DateTime.now().toString());
      // Prevent duplicate rendering if already added via customReminders
      if (entries.any((e) => e.id == itemId)) continue;

      final freq = item['frequency'] ?? 'Daily';
      List<String> cDays = [];
      if (item['customDays'] != null) {
        cDays = item['customDays'].toString().split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
      }
      final targetDate = item['dateString']?.toString();
      if (_appliesToDay(day, freq, cDays, targetDate)) {
        Color c = _BlockPalette.monochrome;
        if (item['color'] == 'monochrome') c = _BlockPalette.monochrome;
        else if (item['color'] == 'workoutPink') c = _BlockPalette.workoutPink;
        else if (item['color'] == 'showerBlue') c = _BlockPalette.showerBlue;
        else if (item['color'] == 'coffeeOrange') c = _BlockPalette.coffeeOrange;
        else if (item['color'] == 'emailPurple') c = _BlockPalette.emailPurple;
        else if (item['color'] == 'deepWorkCyan') c = _BlockPalette.deepWorkCyan;
        else if (item['color'] == 'prayerGold') c = _BlockPalette.prayerGold;
        else if (item['color'] == 'todoEmerald') c = _BlockPalette.todoEmerald;
        else if (item['color'] == 'nowLaserRed') c = _BlockPalette.nowLaserRed;

        entries.add(_TimelineEntry(
          id: itemId,
          title: item['title'] ?? 'Custom Item',
          timeDisplay: item['timeString'] ?? item['time'] ?? '12:00 PM',
          durationDisplay: (item['interval'] != null && item['interval'] != '' && item['interval'] != '0') ? "${item['interval']}m" : null,
          type: 'Custom',
          frequency: freq,
          icon: Icons.event_note_outlined,
          blockColor: c,
          subtitle: item['desc'],
          sortMinutes: _parseTimeToMinutes(item['timeString'] ?? item['time'] ?? '12:00 PM'),
          rawRef: item,
          description: item['description'] ?? item['desc'],
          soundPath: item['soundPath'],
        ));
      }
    }

    // 6. Selected Day's To-Do Items
    final dayStr = DateFormat('yyyy-MM-dd').format(day);
    final todoList = widget.repository.getTodoListForDate(dayStr);
    if (todoList != null) {
      for (var todo in todoList.items) {
        final todoEntryId = 'todo_${dayStr}_${todo.id}';
        entries.add(_TimelineEntry(
          id: todoEntryId,
          title: todo.text,
          timeDisplay: isSameDay(day, _now) ? 'Today' : DateFormat('MMM d').format(day),
          durationDisplay: 'To-Do',
          type: 'ToDo',
          frequency: 'Daily Focus',
          icon: Icons.task_alt_outlined,
          blockColor: _BlockPalette.todoEmerald,
          isCompleted: todo.isCompleted,
          sortMinutes: 1420, // End of timeline
          rawRef: todo,
        ));
      }
    }

    final dateStr = DateFormat('yyyy-MM-dd').format(day);
    final customOrder = widget.repository.getScheduleOrderForDate(dateStr);
    if (customOrder.isNotEmpty) {
      entries.sort((a, b) {
        final idxA = customOrder.indexOf(a.id);
        final idxB = customOrder.indexOf(b.id);
        if (idxA != -1 && idxB != -1) return idxA.compareTo(idxB);
        if (idxA != -1) return -1;
        if (idxB != -1) return 1;
        return a.sortMinutes.compareTo(b.sortMinutes);
      });
    } else {
      // Sort chronologically
      entries.sort((a, b) => a.sortMinutes.compareTo(b.sortMinutes));
    }
    return entries.where((e) => !widget.repository.isScheduleItemDeletedForDate(dateStr, e.id)).toList();
  }

  Widget _buildPillToggle(String label, IconData icon, bool selected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: selected ? Colors.white : const Color(0xFF1E1E1E),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: selected ? Colors.black : Colors.white70),
            const SizedBox(width: 8),
            Text(
              label,
              style: AppTypography.mono(
                size: 11,
                color: selected ? Colors.black : Colors.white70,
              ).copyWith(fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Build ─────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final timeline = _selectedDay != null ? _buildTimelineForDay(_selectedDay!) : <_TimelineEntry>[];
    final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDay ?? _now);
    final completedCount = timeline.where((e) => widget.repository.isScheduleItemCompleted(dateStr, e.id)).length;
    final isToday = _selectedDay != null && isSameDay(_selectedDay!, _now);
    final nowMin = _now.hour * 60 + _now.minute;
    final nowFormatted = DateFormat('h:mm a').format(_now);

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ─── Top Header (Greeting + Date Range + JSON Import) ────────
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _greeting(),
                        style: AppTypography.displayBold(size: 26),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Week of ${DateFormat('MMMM d').format(_focusedDay.subtract(Duration(days: _focusedDay.weekday - 1)))}',
                        style: AppTypography.body(size: 13, color: AppColors.textMuted),
                      ),
                    ],
                  ),
                  // Actions: Alarms & Import JSON
                  Row(
                    children: [
                      IconButton(
                        icon: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1C1C1E),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.alarm, color: Colors.white, size: 20),
                        ),
                        tooltip: 'Alarms & Sound Control',
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => AlarmsScreen(repository: widget.repository)),
                          );
                        },
                      ),
                      const SizedBox(width: 4),
                      IconButton(
                        icon: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1C1C1E),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.file_upload_outlined, color: Colors.white, size: 20),
                        ),
                        tooltip: 'Load JSON Profile',
                        onPressed: () async {
                          try {
                            FilePickerResult? res = await FilePicker.platform.pickFiles(
                              type: FileType.custom,
                              allowedExtensions: ['json'],
                            );
                            if (res != null && res.files.single.path != null) {
                              final file = File(res.files.single.path!);
                              final content = await file.readAsString();
                              if (!context.mounted) return;
                              final success = await restoreBackupContent(context, widget.repository, content);
                              if (success == true) {
                                widget.repository.saveAll();
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('Schedule profile loaded successfully.')),
                                  );
                                  setState(() {});
                                }
                              }
                            }
                          } catch (e) {
                            if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
                          }
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // ─── Horizontal 7-Day Week Carousel (Mon - Sun) ───────────────
            SizedBox(
              height: 74,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: 7,
                itemBuilder: (context, index) {
                  final monday = _focusedDay.subtract(Duration(days: _focusedDay.weekday - 1));
                  final day = monday.add(Duration(days: index));
                  final isSelected = _selectedDay != null && isSameDay(day, _selectedDay!);
                  final isTodayDay = isSameDay(day, _now);
                  final dayLabel = DateFormat('E').format(day).substring(0, 3);
                  final dayNum = day.day.toString();

                  return GestureDetector(
                    onTap: () => setState(() {
                      _selectedDay = day;
                      _focusedDay = day;
                    }),
                    child: Container(
                      width: 48,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        color: isSelected ? Colors.white : const Color(0xFF181818),
                        borderRadius: BorderRadius.circular(16),
                        border: isTodayDay && !isSelected
                            ? Border.all(color: Colors.white38, width: 1.2)
                            : null,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            dayLabel,
                            style: AppTypography.mono(
                              size: 10,
                              color: isSelected ? Colors.black : Colors.white60,
                            ).copyWith(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            dayNum,
                            style: AppTypography.title(
                              size: 18,
                              color: isSelected ? Colors.black : Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 18),

            // ─── Section Header (Today + Activity Completion Progress) ────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _selectedDay != null ? DateFormat('EEEE').format(_selectedDay!) : 'Today',
                        style: AppTypography.title(size: 18),
                      ),
                      const SizedBox(height: 2),
                      RichText(
                        text: TextSpan(
                          style: AppTypography.body(size: 13, color: AppColors.textMuted),
                          children: [
                            const TextSpan(text: 'You completed '),
                            TextSpan(
                              text: '$completedCount/${timeline.length}',
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                            ),
                            const TextSpan(text: ' activities scheduled'),
                          ],
                        ),
                      ),
                    ],
                  ),
                  // Completion Pill
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E1E1E),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: Text(
                      '${timeline.length} BLOCKS',
                      style: AppTypography.mono(size: 11, color: Colors.white70)
                          .copyWith(fontWeight: FontWeight.w700, letterSpacing: 0.5),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // ─── Vertical Timeline Spine (Image 1 & 2 Design) ────────────
            Expanded(
              child: timeline.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.calendar_today_outlined, color: Colors.white24, size: 48),
                          const SizedBox(height: 14),
                          Text('No activities scheduled for this day',
                              style: AppTypography.title(size: 15, color: Colors.white60)),
                          const SizedBox(height: 6),
                          Text('Tap "+ Create event" to add time blocks',
                              style: AppTypography.body(size: 13, color: Colors.white30)),
                        ],
                      ),
                    )
                  : ReorderableListView.builder(
                      buildDefaultDragHandles: false,
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                      itemCount: timeline.length,
                      onReorder: (oldIndex, newIndex) {
                        setState(() {
                          if (oldIndex < newIndex) {
                            newIndex -= 1;
                          }
                          final item = timeline.removeAt(oldIndex);
                          timeline.insert(newIndex, item);
                          final reorderedIds = timeline.map((e) => e.id).toList();
                          widget.repository.setScheduleOrderForDate(dateStr, reorderedIds);
                        });
                      },
                      footer: Padding(
                        padding: const EdgeInsets.only(top: 24, bottom: 20),
                        child: Column(
                          children: [
                            if (isToday) ...[
                              Text(
                                'End of day: ${_endOfDayRemaining()}',
                                style: AppTypography.mono(size: 12, color: Colors.white60),
                              ),
                              const SizedBox(height: 14),
                            ],
                            OutlinedButton.icon(
                              onPressed: () => _showActivitySheet(),
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: Colors.white24, width: 1),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                                backgroundColor: const Color(0xFF181818),
                              ),
                              icon: const Icon(Icons.add, size: 16, color: Colors.white),
                              label: Text(
                                'Create event',
                                style: AppTypography.title(size: 13, color: Colors.white),
                              ),
                            ),
                          ],
                        ),
                      ),
                      itemBuilder: (context, index) {
                        final entry = timeline[index];
                        final isCompleted = widget.repository.isScheduleItemCompleted(dateStr, entry.id);

                        // Check if live "Now" red line sits before this block
                        bool showNowBefore = false;
                        if (isToday && entry.sortMinutes >= nowMin) {
                          if (index == 0 || timeline[index - 1].sortMinutes < nowMin) {
                            showNowBefore = true;
                          }
                        }

                        return Column(
                          key: ValueKey(entry.id),
                          children: [
                            // ─── Real-Time "Now" Red Laser Line (Image 1) ──
                            if (showNowBefore)
                              Padding(
                                padding: const EdgeInsets.only(top: 4, bottom: 8),
                                child: Row(
                                  children: [
                                    // Timestamp
                                    Text(
                                      nowFormatted,
                                      style: AppTypography.mono(
                                        size: 10,
                                        color: _BlockPalette.nowLaserRed,
                                      ).copyWith(fontWeight: FontWeight.w700),
                                    ),
                                    const SizedBox(width: 8),
                                    // Red Laser Line
                                    Expanded(
                                      child: Container(
                                        height: 1.5,
                                        decoration: BoxDecoration(
                                          color: _BlockPalette.nowLaserRed,
                                          boxShadow: [
                                            BoxShadow(
                                              color: _BlockPalette.nowLaserRed.withValues(alpha: 0.6),
                                              blurRadius: 4,
                                              spreadRadius: 1,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                            // ─── Time Block Row ──────────────────────────
                            GestureDetector(
                              onLongPress: () {
                                if (entry.type == 'Custom' && entry.rawRef != null) {
                                  _showActivitySheet(editItem: entry.rawRef as Map<String, dynamic>);
                                }
                              },
                              child: IntrinsicHeight(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  // Left 1: Hour Label
                                  SizedBox(
                                    width: 44,
                                    child: Align(
                                      alignment: Alignment.topRight,
                                      child: Padding(
                                        padding: const EdgeInsets.only(top: 14, right: 6),
                                        child: Text(
                                          entry.sortMinutes < 1440
                                              ? (() {
                                                  final h24 = entry.sortMinutes ~/ 60;
                                                  final h12 = h24 == 0 ? 12 : (h24 > 12 ? h24 - 12 : h24);
                                                  final period = h24 >= 12 ? 'PM' : 'AM';
                                                  return '$h12\n$period';
                                                })()
                                              : '••',
                                          textAlign: TextAlign.right,
                                          style: AppTypography.mono(
                                            size: 11,
                                            color: Colors.white38,
                                          ).copyWith(fontWeight: FontWeight.w700, height: 1.1),
                                        ),
                                      ),
                                    ),
                                  ),

                                  // Left 2: Spine with Icon Capsule (Image 1)
                                  SizedBox(
                                    width: 44,
                                    child: Stack(
                                      alignment: Alignment.topCenter,
                                      children: [
                                        // Continuous Spine Line
                                        Positioned(
                                          top: 0,
                                          bottom: 0,
                                          child: Container(
                                            width: 2,
                                            color: const Color(0xFF262626),
                                          ),
                                        ),
                                        // Colored Icon Capsule
                                        Padding(
                                          padding: const EdgeInsets.symmetric(vertical: 4),
                                          child: GestureDetector(
                                            onTap: () => _showActivityActionSheet(entry, dateStr),
                                            child: Container(
                                              width: 36,
                                              height: 48,
                                              decoration: BoxDecoration(
                                                color: entry.blockColor,
                                                borderRadius: BorderRadius.circular(10),
                                                boxShadow: [
                                                  BoxShadow(
                                                    color: entry.blockColor.withValues(alpha: 0.3),
                                                    blurRadius: 8,
                                                    offset: const Offset(0, 2),
                                                  ),
                                                ],
                                              ),
                                              child: Icon(
                                                entry.icon,
                                                color: Colors.black,
                                                size: 20,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 10),

                                  // Right: Activity Card (Dark Slate Container)
                                  Expanded(
                                    child: Container(
                                      margin: const EdgeInsets.only(bottom: 12),
                                      padding: const EdgeInsets.all(14),
                                      decoration: BoxDecoration(
                                        color: isCompleted
                                            ? const Color(0xFF141414)
                                            : const Color(0xFF1F1F1F),
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                          color: isCompleted
                                              ? Colors.white10
                                              : const Color(0xFF2E2E2E),
                                          width: 1,
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          // Content
                                          Expanded(
                                            child: InkWell(
                                              borderRadius: BorderRadius.circular(10),
                                              onTap: () => _showActivityActionSheet(entry, dateStr),
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    entry.title,
                                                    style: AppTypography.title(
                                                      size: 15,
                                                      color: isCompleted
                                                          ? AppColors.textMuted
                                                          : AppColors.textPrimary,
                                                    ).copyWith(
                                                      decoration: isCompleted
                                                          ? TextDecoration.lineThrough
                                                          : null,
                                                    ),
                                                    maxLines: 2,
                                                    overflow: TextOverflow.ellipsis,
                                                  ),
                                                  const SizedBox(height: 4),
                                                  Row(
                                                    children: [
                                                      Text(
                                                        entry.timeDisplay,
                                                        style: AppTypography.mono(
                                                          size: 11,
                                                          color: Colors.white70,
                                                        ),
                                                      ),
                                                      if (entry.durationDisplay != null) ...[
                                                        const SizedBox(width: 6),
                                                        Text(
                                                          '(${entry.durationDisplay})',
                                                          style: AppTypography.mono(
                                                            size: 11,
                                                            color: Colors.white38,
                                                          ),
                                                        ),
                                                      ],
                                                    ],
                                                  ),
                                                  const SizedBox(height: 6),
                                                  // Frequency Badge
                                                  Container(
                                                    padding: const EdgeInsets.symmetric(
                                                        horizontal: 8, vertical: 3),
                                                    decoration: BoxDecoration(
                                                      color: const Color(0xFF161616),
                                                      borderRadius: BorderRadius.circular(6),
                                                      border: Border.all(color: Colors.white10),
                                                    ),
                                                    child: Text(
                                                      entry.frequency.toUpperCase(),
                                                      style: AppTypography.mono(
                                                        size: 8,
                                                        color: entry.blockColor,
                                                      ).copyWith(fontWeight: FontWeight.w700),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),

                                          const SizedBox(width: 8),

                                          // Reorder Drag Handle
                                          ReorderableDragStartListener(
                                            index: index,
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                                              child: const Icon(
                                                Icons.drag_indicator,
                                                size: 20,
                                                color: Colors.white30,
                                              ),
                                            ),
                                          ),

                                          const SizedBox(width: 6),

                                          // Completion Checkbox (Colored Border/Fill per Image 1 & 3)
                                          GestureDetector(
                                            onTap: () {
                                              widget.repository.toggleScheduleItemCompleted(dateStr, entry.id);
                                              final isNowDone = widget.repository.isScheduleItemCompleted(dateStr, entry.id);

                                              // Sync routine completion if on today's view
                                              if (entry.type == 'Routine' && isToday) {
                                                final routineIdx = widget.repository.morningRoutine
                                                    .indexWhere((r) => r.id == entry.id);
                                                if (routineIdx != -1) {
                                                  widget.repository.morningRoutine[routineIdx].isCompleted = isNowDone;
                                                  widget.repository.saveAll();
                                                }
                                              }

                                              // Sync todo completion for the active date
                                              if (entry.type == 'ToDo') {
                                                final todoList = widget.repository.getTodoListForDate(dateStr);
                                                if (todoList != null) {
                                                  final realId = entry.id.replaceFirst('todo_${dateStr}_', '').replaceFirst('todo_', '');
                                                  final todoIdx = todoList.items
                                                      .indexWhere((t) => t.id == realId);
                                                  if (todoIdx != -1) {
                                                    todoList.items[todoIdx].isCompleted = isNowDone;
                                                    widget.repository.saveAll();
                                                  }
                                                }
                                              }

                                              setState(() {});
                                            },
                                            child: Container(
                                              width: 26,
                                              height: 26,
                                              decoration: BoxDecoration(
                                                color: isCompleted
                                                    ? entry.blockColor
                                                    : Colors.transparent,
                                                borderRadius: BorderRadius.circular(6),
                                                border: Border.all(
                                                  color: isCompleted
                                                      ? entry.blockColor
                                                      : entry.blockColor.withValues(alpha: 0.8),
                                                  width: 2,
                                                ),
                                              ),
                                              child: isCompleted
                                                  ? const Icon(Icons.check, size: 16, color: Colors.black)
                                                  : null,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            ),
                          ],
                        );
                      },
                    ),
            ),
          ],
        ),
      ),

      // ─── Floating Action Button ──────────────────────────────────────────
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showActivitySheet(),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: const Icon(Icons.add, size: 28),
      ),
    );
  }

  void _showActivityActionSheet(_TimelineEntry entry, String dateStr) {
    final isCustomOrReminder = entry.type == 'Custom' || entry.type == 'Reminder';
    final isTodo = entry.type == 'ToDo';

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceElevated,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2)),
                  ),
                ),
                const SizedBox(height: 20),

                // Header with icon capsule and title
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: entry.blockColor,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(entry.icon, color: Colors.black, size: 24),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(entry.title, style: AppTypography.title(size: 18), maxLines: 2, overflow: TextOverflow.ellipsis),
                          const SizedBox(height: 4),
                          Text('${entry.timeDisplay} • ${entry.frequency.toUpperCase()} • ${entry.type.toUpperCase()}', style: AppTypography.mono(size: 11, color: AppColors.textMuted)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                if (entry.description != null && entry.description!.isNotEmpty) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('WHAT TO DO / INSTRUCTIONS:', style: AppTypography.mono(size: 10, color: const Color(0xFFFF9500)).copyWith(fontWeight: FontWeight.bold, letterSpacing: 1)),
                        const SizedBox(height: 6),
                        Text(entry.description!, style: AppTypography.body(size: 13, color: Colors.white)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                ],

                // Action 1: Edit Settings (if Custom, Reminder, ToDo)
                if (isCustomOrReminder || isTodo) ...[
                  ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(8)),
                      child: const Icon(Icons.edit_outlined, color: Colors.white, size: 20),
                    ),
                    title: Text('Edit Settings', style: AppTypography.title(size: 15)),
                    subtitle: Text('Modify time, frequency, sound, or title', style: AppTypography.body(size: 12, color: AppColors.textMuted)),
                    contentPadding: EdgeInsets.zero,
                    onTap: () {
                      Navigator.pop(ctx);
                      if (isCustomOrReminder) {
                        if (entry.type == 'Custom' && entry.rawRef is Map) {
                          _showActivitySheet(editItem: Map<String, dynamic>.from(entry.rawRef));
                        } else if (entry.type == 'Reminder' && entry.rawRef != null) {
                          final rem = entry.rawRef;
                          _showActivitySheet(editItem: {
                            'id': rem.id,
                            'title': rem.title,
                            'time': rem.timeString,
                            'interval': rem.intervalMinutes > 0 ? rem.intervalMinutes.toString() : '0',
                            'frequency': rem.frequency,
                            'customDays': rem.customDays.join(','),
                            'soundPath': rem.soundPath,
                            'color': rem.color ?? 'showerBlue',
                            'description': rem.description ?? '',
                          });
                        }
                      } else if (isTodo) {
                        _showEditTodoDialog(entry, dateStr);
                      }
                    },
                  ),
                  const Divider(color: Colors.white12, height: 16),
                ],

                // Action 2: Delete Just for This Day
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: Colors.amber.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(8)),
                    child: const Icon(Icons.event_busy_outlined, color: Colors.amber, size: 20),
                  ),
                  title: Text('Delete Just for This Day ($dateStr)', style: AppTypography.title(size: 15, color: Colors.amber)),
                  subtitle: Text('Removes from today\'s schedule only. Will remain on other days.', style: AppTypography.body(size: 12, color: AppColors.textMuted)),
                  contentPadding: EdgeInsets.zero,
                  onTap: () {
                    widget.repository.deleteScheduleItemForDate(dateStr, entry.id);
                    Navigator.pop(ctx);
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Removed "${entry.title}" for $dateStr.'),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                      setState(() {});
                    }
                  },
                ),
                const Divider(color: Colors.white12, height: 16),

                // Action 3: Delete Completely
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: Colors.redAccent.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(8)),
                    child: const Icon(Icons.delete_forever_outlined, color: Colors.redAccent, size: 20),
                  ),
                  title: Text('Delete Completely from Schedule', style: AppTypography.title(size: 15, color: Colors.redAccent)),
                  subtitle: Text('Permanently deletes across all days and stops alarms', style: AppTypography.body(size: 12, color: AppColors.textMuted)),
                  contentPadding: EdgeInsets.zero,
                  onTap: () async {
                    await widget.repository.deleteScheduleItemCompletely(entry.id, entry.type);
                    if (ctx.mounted) Navigator.pop(ctx);
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Deleted "${entry.title}" permanently.'),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                      setState(() {});
                    }
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showEditTodoDialog(_TimelineEntry entry, String dateStr) {
    final todoList = widget.repository.getTodoListForDate(dateStr);
    if (todoList == null) return;
    final cleanId = entry.id.replaceFirst(RegExp(r'^todo_\d{4}-\d{2}-\d{2}_'), '').replaceFirst('todo_', '');
    final itemIdx = todoList.items.indexWhere((i) => i.id == cleanId || i.id == entry.id);
    if (itemIdx == -1) return;
    final item = todoList.items[itemIdx];

    final ctrl = TextEditingController(text: item.text);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceElevated,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Edit To-Do', style: AppTypography.title(size: 18)),
        content: TextField(
          controller: ctrl,
          style: AppTypography.body(size: 15),
          decoration: const InputDecoration(
            hintText: 'To-do item text...',
            filled: true,
            fillColor: Color(0xFF1E1E1E),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('CANCEL')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: Colors.black),
            onPressed: () {
              if (ctrl.text.trim().isNotEmpty) {
                item.text = ctrl.text.trim();
                widget.repository.saveAll();
                Navigator.pop(ctx);
                setState(() {});
              }
            },
            child: const Text('SAVE', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _showActivitySheet({Map<String, dynamic>? editItem}) {
    final bool isEdit = editItem != null;
    final titleCtrl = TextEditingController(text: isEdit ? (editItem['title'] ?? '') : '');
    final descCtrl = TextEditingController(text: isEdit ? (editItem['description'] ?? editItem['desc'] ?? '') : '');
    bool isIntervalMode = isEdit ? (editItem['interval'] != null && editItem['interval'] != '' && editItem['interval'] != '0') : false;
    int intervalMins = isIntervalMode ? (int.tryParse(editItem['interval'] ?? '30') ?? 30) : 30;
    final minutesCtrl = TextEditingController(text: intervalMins.toString());
    
    TimeOfDay selectedTime = TimeOfDay(hour: DateTime.now().hour + 1, minute: 0);
    if (isEdit && editItem['time'] != null && !isIntervalMode) {
      try {
        final tParts = editItem['time'].toString().split(' ');
        final hm = tParts[0].split(':');
        int h = int.parse(hm[0]);
        int m = int.parse(hm[1]);
        if (tParts.length > 1) {
            if (tParts[1] == 'PM' && h != 12) h += 12;
            if (tParts[1] == 'AM' && h == 12) h = 0;
        }
        selectedTime = TimeOfDay(hour: h, minute: m);
      } catch (_) {}
    }
    
    String selectedFrequency = isEdit ? (editItem['frequency'] ?? 'Daily') : 'Daily';
    List<String> selectedCustomDays = isEdit && editItem['customDays'] != null && editItem['customDays'].toString().isNotEmpty
        ? editItem['customDays'].toString().split(',').where((e) => e.isNotEmpty).toList() 
        : ['Mon', 'Tue', 'Wed', 'Thu', 'Fri'];
    String audioPath = isEdit ? (editItem['soundPath'] ?? 'assets/sounds/reminder_ping.wav') : 'assets/sounds/reminder_ping.wav';
    if (audioPath.isEmpty) audioPath = 'assets/sounds/reminder_ping.wav';
    String selectedColor = isEdit ? (editItem['color'] ?? 'monochrome') : 'monochrome';
    bool isAudioPlaying = false;

    final List<Map<String, String>> soundOptions = [
      {'name': 'Reminder Ping', 'path': 'assets/sounds/reminder_ping.wav'},
      {'name': 'Sharp Ping', 'path': 'assets/sounds/sharp_ping.wav'},
      {'name': 'Crystal Alert', 'path': 'assets/sounds/crystal_alert.wav'},
      {'name': 'Bright Chime', 'path': 'assets/sounds/bright_chime.wav'},
      {'name': 'Electric Pulse', 'path': 'assets/sounds/electric_pulse.wav'},
      {'name': 'Zen Bell', 'path': 'assets/sounds/zen_bell.wav'},
      {'name': 'Focus Tone', 'path': 'assets/sounds/focus_tone.wav'},
      {'name': 'Water Reminder', 'path': 'assets/sounds/water_reminder.wav'},
      {'name': 'Workout Reminder', 'path': 'assets/sounds/workout_reminder.wav'},
    ];
    
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceElevated,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDState) {
            return Padding(
              padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
              child: SizedBox(
                height: MediaQuery.of(context).size.height * 0.85,
                child: Stack(
                  children: [
                    SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(24, 20, 24, 100),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Center(
                            child: Container(
                              width: 44,
                              height: 4,
                              decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2)),
                            ),
                          ),
                          const SizedBox(height: 24),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(isEdit ? 'Edit Event' : 'Create Event', style: AppTypography.displayBold(size: 24)),
                                  const SizedBox(height: 4),
                                  Text('Schedule a new time block, reminder, or routine',
                                      style: AppTypography.body(size: 13, color: AppColors.textMuted)),
                                ],
                              )),
                              if (isEdit)
                                IconButton(
                                  icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                                  onPressed: () async {
                                    await widget.repository.deleteScheduleItemCompletely(editItem['id'], 'Reminder');
                                    if (ctx.mounted) Navigator.pop(ctx);
                                    if (mounted) setState(() {});
                                  },
                                ),
                            ],
                          ),
                          const SizedBox(height: 28),
                          Text('ACTIVITY NAME', style: AppTypography.mono(size: 10, color: AppColors.textMuted).copyWith(letterSpacing: 1.5, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 8),
                          TextField(
                            controller: titleCtrl,
                            style: AppTypography.body(size: 15),
                            decoration: InputDecoration(
                              hintText: 'e.g. Bicep & Pushup Split...',
                              hintStyle: AppTypography.body(size: 14, color: AppColors.textDisabled),
                              filled: true,
                              fillColor: const Color(0xFF1E1E1E),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                            ),
                          ),
                          const SizedBox(height: 20),
                          Text('ACTIVITY DESCRIPTION (WHAT TO DO)', style: AppTypography.mono(size: 10, color: AppColors.textMuted).copyWith(letterSpacing: 1.5, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 8),
                          TextField(
                            controller: descCtrl,
                            maxLines: 3,
                            style: AppTypography.body(size: 14),
                            decoration: InputDecoration(
                              hintText: 'Add instructions or details for what to do when this alarm sounds...',
                              hintStyle: AppTypography.body(size: 13, color: AppColors.textDisabled),
                              filled: true,
                              fillColor: const Color(0xFF1E1E1E),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                            ),
                          ),
                          const SizedBox(height: 24),
                          Text('COLOR THEME', style: AppTypography.mono(size: 10, color: AppColors.textMuted).copyWith(letterSpacing: 1.5, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 10),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                {'name': 'monochrome', 'color': const Color(0xFFE2E8F0)},
                                {'name': 'emailPurple', 'color': const Color(0xFFBF5AF2)},
                                {'name': 'workoutPink', 'color': const Color(0xFFFF375F)},
                                {'name': 'showerBlue', 'color': const Color(0xFF0A84FF)},
                                {'name': 'coffeeOrange', 'color': const Color(0xFFFF9F0A)},
                                {'name': 'deepWorkCyan', 'color': const Color(0xFF64D2FF)},
                                {'name': 'prayerGold', 'color': const Color(0xFFFFD60A)},
                                {'name': 'todoEmerald', 'color': const Color(0xFF30D158)},
                                {'name': 'nowLaserRed', 'color': const Color(0xFFFF453A)},
                              ].map((item) {
                                final isSel = selectedColor == item['name'];
                                return GestureDetector(
                                  onTap: () => setDState(() => selectedColor = item['name'] as String),
                                  child: Container(
                                    margin: const EdgeInsets.only(right: 12),
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(color: isSel ? Colors.white : Colors.transparent, width: 2),
                                    ),
                                    child: CircleAvatar(
                                      radius: 16,
                                      backgroundColor: item['color'] as Color,
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                          const SizedBox(height: 24),
                          Text('ALARM SOUND', style: AppTypography.mono(size: 10, color: AppColors.textMuted).copyWith(letterSpacing: 1.5, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1E1E1E),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.music_note, color: Colors.white70, size: 20),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: DropdownButtonHideUnderline(
                                    child: DropdownButton<String>(
                                      value: soundOptions.any((s) => s['path'] == audioPath) ? audioPath : soundOptions.first['path'],
                                      dropdownColor: const Color(0xFF252525),
                                      isExpanded: true,
                                      style: AppTypography.body(size: 14),
                                      items: soundOptions.map((s) {
                                        return DropdownMenuItem<String>(
                                          value: s['path'],
                                          child: Text(s['name'] ?? 'Sound', style: const TextStyle(color: Colors.white)),
                                        );
                                      }).toList(),
                                      onChanged: (val) async {
                                        if (val != null) {
                                          setDState(() => audioPath = val);
                                          if (isAudioPlaying) {
                                            await _audioPlayer.stop();
                                            setDState(() => isAudioPlaying = false);
                                          }
                                        }
                                      },
                                    ),
                                  ),
                                ),
                                IconButton(
                                  tooltip: isAudioPlaying ? 'Stop Preview' : 'Play Preview',
                                  icon: Icon(
                                    isAudioPlaying ? Icons.stop_circle : Icons.play_circle_fill,
                                    color: isAudioPlaying ? Colors.redAccent : Colors.white,
                                    size: 28,
                                  ),
                                  onPressed: () async {
                                    if (isAudioPlaying) {
                                      await _audioPlayer.stop();
                                      setDState(() => isAudioPlaying = false);
                                    } else {
                                      try {
                                        await _audioPlayer.stop();
                                        final cleanPath = audioPath.startsWith('assets/')
                                            ? audioPath.replaceFirst('assets/', '')
                                            : audioPath;
                                        await _audioPlayer.play(AssetSource(cleanPath));
                                        setDState(() => isAudioPlaying = true);
                                        _audioPlayer.onPlayerComplete.first.then((_) {
                                          if (ctx.mounted) {
                                            setDState(() => isAudioPlaying = false);
                                          }
                                        }).catchError((_) {});
                                      } catch (e) {
                                        debugPrint('Sound preview error: $e');
                                        setDState(() => isAudioPlaying = false);
                                      }
                                    }
                                  },
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 24),
                          Text('TRIGGER TYPE', style: AppTypography.mono(size: 10, color: AppColors.textMuted).copyWith(letterSpacing: 1.5, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(child: _buildPillToggle('Specific Time', Icons.access_time_filled, !isIntervalMode, () => setDState(() => isIntervalMode = false))),
                              const SizedBox(width: 12),
                              Expanded(child: _buildPillToggle('Time Interval', Icons.timelapse, isIntervalMode, () => setDState(() => isIntervalMode = true))),
                            ],
                          ),
                          const SizedBox(height: 24),
                          if (isIntervalMode) ...[
                            Text('INTERVAL DURATION', style: AppTypography.mono(size: 10, color: AppColors.textMuted).copyWith(letterSpacing: 1.5, fontWeight: FontWeight.w700)),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 12,
                              runSpacing: 12,
                              children: [15, 30, 45, 60, 90, 120].map((m) {
                                final sel = intervalMins == m;
                                return GestureDetector(
                                  onTap: () => setDState(() {
                                    intervalMins = m;
                                    minutesCtrl.text = m.toString();
                                  }),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                    decoration: BoxDecoration(
                                      color: sel ? Colors.white : const Color(0xFF1E1E1E),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      "${m}m",
                                      style: AppTypography.mono(size: 14, color: sel ? Colors.black : Colors.white).copyWith(fontWeight: FontWeight.w600),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ] else ...[
                            Text('START TIME', style: AppTypography.mono(size: 10, color: AppColors.textMuted).copyWith(letterSpacing: 1.5, fontWeight: FontWeight.w700)),
                            const SizedBox(height: 8),
                            GestureDetector(
                              onTap: () async {
                                final picked = await showTimePicker(
                                  context: context, 
                                  initialTime: selectedTime,
                                  builder: (context, child) => MediaQuery(
                                    data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: false),
                                    child: child!,
                                  ),
                                );
                                if (picked != null) setDState(() => selectedTime = picked);
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                                decoration: BoxDecoration(color: const Color(0xFF1E1E1E), borderRadius: BorderRadius.circular(14)),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(selectedTime.format(context), style: AppTypography.title(size: 20)),
                                    const Icon(Icons.access_time_outlined, color: Colors.white70, size: 22),
                                  ],
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 24),
                          Text('FREQUENCY', style: AppTypography.mono(size: 10, color: AppColors.textMuted).copyWith(letterSpacing: 1.5, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: ['Daily', 'Weekdays', 'Weekends', 'Weekly', 'Custom Days', 'Once'].map((freq) {
                              final sel = selectedFrequency == freq;
                              return GestureDetector(
                                onTap: () => setDState(() => selectedFrequency = freq),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                  decoration: BoxDecoration(
                                    color: sel ? Colors.white : const Color(0xFF1E1E1E),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    freq,
                                    style: AppTypography.mono(size: 11, color: sel ? Colors.black : Colors.white).copyWith(fontWeight: FontWeight.w600),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                          if (selectedFrequency == 'Custom Days') ...[
                            const SizedBox(height: 14),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'].map((d) {
                                final isSel = selectedCustomDays.contains(d);
                                return GestureDetector(
                                  onTap: () => setDState(() {
                                    if (isSel) selectedCustomDays.remove(d);
                                    else selectedCustomDays.add(d);
                                  }),
                                  child: Container(
                                    width: 42,
                                    height: 42,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(color: isSel ? Colors.white : const Color(0xFF1E1E1E), shape: BoxShape.circle),
                                    child: Text(
                                      d.substring(0, 2),
                                      style: AppTypography.mono(size: 11, color: isSel ? Colors.black : Colors.white70).copyWith(fontWeight: FontWeight.w700),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
                    Positioned(
                      bottom: 0, left: 0, right: 0,
                      child: Container(
                        padding: const EdgeInsets.all(24),
                        decoration: const BoxDecoration(
                          color: AppColors.surfaceElevated,
                          border: Border(top: BorderSide(color: Colors.white10)),
                        ),
                        child: SizedBox(
                          width: double.infinity,
                          height: 56,
                          child: ElevatedButton(
                            onPressed: () async {
                              if (titleCtrl.text.trim().isEmpty) return;
                              String timeStr = "${intervalMins}m Interval";
                              int intervalValue = intervalMins;
                              if (!isIntervalMode) {
                                intervalValue = 0;
                                int h = selectedTime.hour;
                                final period = h >= 12 ? 'PM' : 'AM';
                                if (h == 0) h = 12;
                                else if (h > 12) h -= 12;
                                timeStr = "${h}:${selectedTime.minute.toString().padLeft(2, '0')} ${period}";
                                
                              } else {
                                
                              }
                              
                              if (selectedFrequency == 'Weekly' && selectedCustomDays.isEmpty) {
                                final dayName = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][(_selectedDay ?? DateTime.now()).weekday - 1];
                                selectedCustomDays.add(dayName);
                              }

                              if (isAudioPlaying) {
                                await _audioPlayer.stop();
                              }

                              if (isEdit) {
                                await widget.repository.updateCustomReminder(
                                  editItem['id'],
                                  title: titleCtrl.text.trim(),
                                  description: descCtrl.text.trim(),
                                  timeString: timeStr,
                                  intervalMinutes: intervalValue,
                                  frequency: selectedFrequency,
                                  customDays: List<String>.from(selectedCustomDays),
                                  soundPath: audioPath,
                                  color: selectedColor,
                                );
                              } else {
                                await widget.repository.addCustomReminder(
                                  title: titleCtrl.text.trim(),
                                  description: descCtrl.text.trim(),
                                  timeString: timeStr,
                                  intervalMinutes: intervalValue,
                                  frequency: selectedFrequency,
                                  customDays: List<String>.from(selectedCustomDays),
                                  soundPath: audioPath,
                                  color: selectedColor,
                                );
                              }
                              
                              if (mounted) {
                                Navigator.pop(ctx);
                                setState(() {});
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: Colors.black,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            ),
                            child: Text(
                              isEdit ? 'Save Changes' : 'Create Event',
                              style: AppTypography.title(size: 16, color: Colors.black).copyWith(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    ).whenComplete(() => _audioPlayer.stop());
  }
}


