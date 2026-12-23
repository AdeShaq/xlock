import 'package:flutter/material.dart';
import 'package:alarm/alarm.dart';
import 'package:alarm/model/alarm_settings.dart';
import 'package:alarm/model/volume_settings.dart';
import 'package:alarm/model/notification_settings.dart';
import 'package:file_picker/file_picker.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:permission_handler/permission_handler.dart';
import 'dart:io';
import '../utils/platform_info.dart';
import '../data/app_repository.dart';
import '../theme/app_theme.dart';

class AlarmsScreen extends StatefulWidget {
  final AppRepository repository;
  const AlarmsScreen({Key? key, required this.repository}) : super(key: key);

  @override
  State<AlarmsScreen> createState() => _AlarmsScreenState();
}

class _AlarmsScreenState extends State<AlarmsScreen> {
  List<AlarmSettings> activeAlarms = [];
  final AudioPlayer _audioPlayer = AudioPlayer();
  int? _playingAlarmId;

  @override
  void initState() {
    super.initState();
    _checkPermissions();
    _loadAlarms();

    _audioPlayer.onPlayerComplete.listen((_) {
      if (mounted) {
        setState(() {
          _playingAlarmId = null;
        });
      }
    });
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    super.dispose();
  }

  final List<Map<String, String>> _presetSounds = [
    {'name': 'Flee Alarm', 'path': 'assets/sounds/flee_alarm.wav'},
    {'name': 'Sharp Ping', 'path': 'assets/sounds/sharp_ping.wav'},
    {'name': 'Crystal Alert', 'path': 'assets/sounds/crystal_alert.wav'},
    {'name': 'Bright Chime', 'path': 'assets/sounds/bright_chime.wav'},
    {'name': 'Electric Pulse', 'path': 'assets/sounds/electric_pulse.wav'},
    {'name': 'Zen Bell', 'path': 'assets/sounds/zen_bell.wav'},
    {'name': 'Focus Tone', 'path': 'assets/sounds/focus_tone.wav'},
  ];

  Future<void> _checkPermissions() async {
    if (isAndroidDevice || isIOSDevice) {
      await Permission.notification.request();
      if (isAndroidDevice) {
        await Permission.scheduleExactAlarm.request();
      }
    }
  }

  Future<void> _loadAlarms() async {
    final fetched = await Alarm.getAlarms();
    setState(() {
      activeAlarms = fetched;
      activeAlarms.sort((a, b) => a.dateTime.compareTo(b.dateTime));
    });
  }

  Future<void> _testAlarmSound(int id, String? path) async {
    if (path == null || path.isEmpty) return;
    try {
      if (_playingAlarmId == id) {
        await _audioPlayer.stop();
        setState(() => _playingAlarmId = null);
      } else {
        await _audioPlayer.stop();
        if (path.startsWith('assets/')) {
          final cleanPath = path.replaceFirst('assets/', '');
          await _audioPlayer.play(AssetSource(cleanPath));
        } else {
          await _audioPlayer.play(DeviceFileSource(path));
        }
        setState(() => _playingAlarmId = id);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error testing sound: $e'), duration: const Duration(milliseconds: 1800)),
        );
      }
    }
  }

  Future<void> _editScheduleTime(String title, String currentVal, Function(String) onSave) async {
    TimeOfDay initial = TimeOfDay.now();
    try {
      final parts = currentVal.split(' ');
      final hm = parts[0].split(':');
      int h = int.parse(hm[0]);
      int m = int.parse(hm[1]);
      if (parts.length > 1 && parts[1].toUpperCase() == 'PM' && h != 12) h += 12;
      if (parts.length > 1 && parts[1].toUpperCase() == 'AM' && h == 12) h = 0;
      initial = TimeOfDay(hour: h, minute: m);
    } catch (_) {}

    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: initial,
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: false),
          child: child!,
        );
      },
    );

    if (picked != null) {
      final now = DateTime.now();
      final dt = DateTime(now.year, now.month, now.day, picked.hour, picked.minute);
      int hour = dt.hour;
      final period = hour >= 12 ? 'PM' : 'AM';
      if (hour == 0) hour = 12;
      else if (hour > 12) hour -= 12;
      final newTimeStr = '$hour:${dt.minute.toString().padLeft(2, '0')} $period';

      onSave(newTimeStr);
      await widget.repository.updateScheduleAnchors();
      await _loadAlarms();
      setState(() {});

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Updated $title to $newTimeStr'),
            duration: const Duration(milliseconds: 1800),
          ),
        );
      }
    }
  }

  Future<void> _addCustomAlarm() async {
    final titleController = TextEditingController(text: 'Custom Focus Alarm');
    final startOffsetCtrl = TextEditingController(text: '0');
    final endOffsetCtrl = TextEditingController(text: '30');
    String audioPath = 'assets/sounds/flee_alarm.wav';
    bool isCutSegment = false;
    String selectedFrequency = 'Daily';
    List<String> selectedCustomDays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri'];

    final TimeOfDay? time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: false),
          child: child!,
        );
      },
    );

    if (time == null) return;
    if (!mounted) return;

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDState) {
            return AlertDialog(
              backgroundColor: AppColors.surface,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: Text('Create Custom Alarm', style: AppTypography.title(size: 16)),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: titleController,
                      style: AppTypography.body(size: 14),
                      decoration: const InputDecoration(labelText: 'Alarm Title / Label'),
                    ),
                    SizedBox(height: 14),
                    Text('REPEAT FREQUENCY:', style: AppTypography.mono(size: 10, color: AppColors.spiritual).copyWith(fontWeight: FontWeight.bold)),
                    SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: ['Daily', 'Weekdays', 'Weekends', 'Weekly', 'Custom Days'].map((freq) {
                        final sel = selectedFrequency == freq;
                        return ChoiceChip(
                          label: Text(freq, style: TextStyle(fontSize: 11, color: sel ? Colors.black : Colors.white)),
                          selected: sel,
                          selectedColor: AppColors.spiritual,
                          onSelected: (s) {
                            if (s) setDState(() => selectedFrequency = freq);
                          },
                        );
                      }).toList(),
                    ),
                    if (selectedFrequency == 'Custom Days') ...[
                      SizedBox(height: 10),
                      Text('SELECT DAYS:', style: AppTypography.mono(size: 10, color: AppColors.textMuted)),
                      SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        children: ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'].map((day) {
                          final isSel = selectedCustomDays.contains(day);
                          return FilterChip(
                            label: Text(day, style: TextStyle(fontSize: 11, color: isSel ? Colors.black : Colors.white)),
                            selected: isSel,
                            selectedColor: AppColors.spiritual,
                            onSelected: (val) {
                              setDState(() {
                                if (val) {
                                  selectedCustomDays.add(day);
                                } else {
                                  selectedCustomDays.remove(day);
                                }
                              });
                            },
                          );
                        }).toList(),
                      ),
                    ],
                    SizedBox(height: 14),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('ALARM SOUND:', style: AppTypography.mono(size: 10, color: AppColors.spiritual).copyWith(fontWeight: FontWeight.bold)),
                        SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: Container(
                                padding: EdgeInsets.symmetric(horizontal: 12),
                                decoration: BoxDecoration(
                                  border: Border.all(color: AppColors.surfaceElevated),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<String>(
                                    isExpanded: true,
                                    value: _presetSounds.any((s) => s['path'] == audioPath) ? audioPath : 'custom',
                                    items: [
                                      ..._presetSounds.map((s) => DropdownMenuItem(
                                        value: s['path']!,
                                        child: Text(s['name']!, style: TextStyle(fontSize: 13, color: Colors.white)),
                                      )),
                                      DropdownMenuItem(
                                        value: 'custom',
                                        child: Text('Custom Audio File...', style: TextStyle(fontSize: 13, color: AppColors.spiritual)),
                                      ),
                                    ],
                                    onChanged: (val) async {
                                      if (val == 'custom') {
                                        FilePickerResult? res = await FilePicker.platform.pickFiles(type: FileType.audio);
                                        if (res != null && res.files.single.path != null) {
                                          setDState(() => audioPath = res.files.single.path!);
                                        }
                                      } else if (val != null) {
                                        setDState(() => audioPath = val);
                                      }
                                    },
                                    dropdownColor: AppColors.surface,
                                    icon: Icon(Icons.arrow_drop_down, color: AppColors.spiritual),
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(width: 8),
                            IconButton(
                              icon: Icon(_playingAlarmId == 8888 ? Icons.stop_circle : Icons.play_circle_fill, color: AppColors.spiritual),
                              onPressed: () async {
                            if (_playingAlarmId == 8888) {
                              await _audioPlayer.stop();
                              setDState(() => _playingAlarmId = null);
                            } else {
                              try {
                                if (audioPath.startsWith('assets/')) {
                                  await _audioPlayer.play(AssetSource(audioPath.replaceFirst('assets/', '')));
                                } else {
                                  await _audioPlayer.play(DeviceFileSource(audioPath));
                                }
                                setDState(() => _playingAlarmId = 8888);
                              } catch (_) {}
                            }
                          },
                        ),
                      ],
                    ),
                  ],
                ),
                SizedBox(height: 14),
                Text('AUDIO PLAYBACK OPTION:', style: AppTypography.mono(size: 10, color: AppColors.spiritual).copyWith(fontWeight: FontWeight.bold)),
                    RadioListTile<bool>(
                      title: Text('Use Entire Track', style: TextStyle(fontSize: 13)),
                      value: false,
                      groupValue: isCutSegment,
                      onChanged: (val) => setDState(() => isCutSegment = val!),
                    ),
                    RadioListTile<bool>(
                      title: Text('Cut & Use Specific Segment', style: TextStyle(fontSize: 13)),
                      value: true,
                      groupValue: isCutSegment,
                      onChanged: (val) => setDState(() => isCutSegment = val!),
                    ),
                    if (isCutSegment) ...[
                      SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: startOffsetCtrl,
                              keyboardType: TextInputType.number,
                              style: AppTypography.body(size: 13),
                              decoration: const InputDecoration(labelText: 'Start Sec'),
                            ),
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            child: TextField(
                              controller: endOffsetCtrl,
                              keyboardType: TextInputType.number,
                              style: AppTypography.body(size: 13),
                              decoration: const InputDecoration(labelText: 'End Sec'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(ctx), child: Text('CANCEL')),
                ElevatedButton(
                  onPressed: () async {
                    int hour = time.hour;
                    final period = hour >= 12 ? 'PM' : 'AM';
                    if (hour == 0) hour = 12; else if (hour > 12) hour -= 12;
                    final timeStr = '$hour:${time.minute.toString().padLeft(2, '0')} $period';

                    await widget.repository.addCustomAlarm(
                      title: titleController.text,
                      timeString: timeStr,
                      frequency: selectedFrequency,
                      customDays: List<String>.from(selectedCustomDays),
                      soundPath: audioPath.isNotEmpty ? audioPath : 'assets/sounds/flee_alarm.wav',
                      isCutSegment: isCutSegment,
                      startOffsetSeconds: int.tryParse(startOffsetCtrl.text) ?? 0,
                      endOffsetSeconds: int.tryParse(endOffsetCtrl.text) ?? 30,
                    );

                    if (mounted) {
                      Navigator.pop(ctx);
                      await _loadAlarms();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('✅ Custom Alarm "${titleController.text}" created for $timeStr ($selectedFrequency)!'),
                          backgroundColor: AppColors.spiritual,
                        ),
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.spiritual),
                  child: Text('SAVE ALARM', style: TextStyle(color: Colors.black)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showAddCustomReminderDialog() {
    final titleCtrl = TextEditingController(text: 'Hydration & Check-In');
    bool isIntervalMode = true;
    int intervalMins = 60;
    final minutesCtrl = TextEditingController(text: '60');
    TimeOfDay selectedTime = const TimeOfDay(hour: 14, minute: 0);
    String selectedFrequency = 'Daily';
    List<String> selectedCustomDays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri'];
    String audioPath = 'assets/sounds/flee_alarm.wav';

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDState) {
            return AlertDialog(
              backgroundColor: AppColors.surface,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: Text('Create Custom Reminder', style: AppTypography.title(size: 16)),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: titleCtrl,
                      style: AppTypography.body(size: 14),
                      decoration: const InputDecoration(labelText: 'Reminder Title / Label'),
                    ),
                    SizedBox(height: 14),
                    Text('REMINDER TYPE:', style: AppTypography.mono(size: 10, color: AppColors.spiritual).copyWith(fontWeight: FontWeight.bold)),
                    Row(
                      children: [
                        Expanded(
                          child: ChoiceChip(
                            label: Text('Interval Repeat', style: TextStyle(fontSize: 12)),
                            selected: isIntervalMode,
                            selectedColor: AppColors.spiritual,
                            onSelected: (val) {
                              if (val) setDState(() => isIntervalMode = true);
                            },
                          ),
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: ChoiceChip(
                            label: Text('Specific Time', style: TextStyle(fontSize: 12)),
                            selected: !isIntervalMode,
                            selectedColor: AppColors.spiritual,
                            onSelected: (val) {
                              if (val) setDState(() => isIntervalMode = false);
                            },
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 14),
                    if (isIntervalMode) ...[
                      Text('REPEAT INTERVAL:', style: AppTypography.mono(size: 10, color: AppColors.spiritual).copyWith(fontWeight: FontWeight.bold)),
                      SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: [15, 30, 60, 120].map((m) {
                          final sel = intervalMins == m;
                          return ChoiceChip(
                            label: Text('${m}m'),
                            selected: sel,
                            selectedColor: AppColors.spiritual,
                            onSelected: (s) {
                              setDState(() {
                                intervalMins = m;
                                minutesCtrl.text = m.toString();
                              });
                            },
                          );
                        }).toList(),
                      ),
                      SizedBox(height: 8),
                      TextField(
                        controller: minutesCtrl,
                        keyboardType: TextInputType.number,
                        style: AppTypography.body(size: 14),
                        decoration: const InputDecoration(labelText: 'Interval Minutes'),
                        onChanged: (val) {
                          final parsed = int.tryParse(val);
                          if (parsed != null && parsed > 0) intervalMins = parsed;
                        },
                      ),
                    ] else ...[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('TARGET TIME: ${selectedTime.format(context)}', style: AppTypography.title(size: 13)),
                          TextButton.icon(
                            onPressed: () async {
                              final picked = await showTimePicker(
                                context: context, 
                                initialTime: selectedTime,
                                builder: (context, child) {
                                  return MediaQuery(
                                    data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: false),
                                    child: child!,
                                  );
                                },
                              );
                              if (picked != null) setDState(() => selectedTime = picked);
                            },
                            icon: Icon(Icons.access_time, size: 16),
                            label: Text('Change'),
                          ),
                        ],
                      ),
                    ],
                    SizedBox(height: 14),
                    Text('REPEAT FREQUENCY:', style: AppTypography.mono(size: 10, color: AppColors.spiritual).copyWith(fontWeight: FontWeight.bold)),
                    SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: ['Daily', 'Weekdays', 'Weekends', 'Weekly', 'Custom Days'].map((freq) {
                        final sel = selectedFrequency == freq;
                        return ChoiceChip(
                          label: Text(freq, style: TextStyle(fontSize: 11, color: sel ? Colors.black : Colors.white)),
                          selected: sel,
                          selectedColor: AppColors.spiritual,
                          onSelected: (s) {
                            if (s) setDState(() => selectedFrequency = freq);
                          },
                        );
                      }).toList(),
                    ),
                    if (selectedFrequency == 'Custom Days') ...[
                      SizedBox(height: 10),
                      Text('SELECT DAYS:', style: AppTypography.mono(size: 10, color: AppColors.textMuted)),
                      SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        children: ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'].map((day) {
                          final isSel = selectedCustomDays.contains(day);
                          return FilterChip(
                            label: Text(day, style: TextStyle(fontSize: 11, color: isSel ? Colors.black : Colors.white)),
                            selected: isSel,
                            selectedColor: AppColors.spiritual,
                            onSelected: (val) {
                              setDState(() {
                                if (val) {
                                  selectedCustomDays.add(day);
                                } else {
                                  selectedCustomDays.remove(day);
                                }
                              });
                            },
                          );
                        }).toList(),
                      ),
                    ],
                    SizedBox(height: 14),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('ALARM SOUND:', style: AppTypography.mono(size: 10, color: AppColors.spiritual).copyWith(fontWeight: FontWeight.bold)),
                        SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: Container(
                                padding: EdgeInsets.symmetric(horizontal: 12),
                                decoration: BoxDecoration(
                                  border: Border.all(color: AppColors.surfaceElevated),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<String>(
                                    isExpanded: true,
                                    value: _presetSounds.any((s) => s['path'] == audioPath) ? audioPath : 'custom',
                                    items: [
                                      ..._presetSounds.map((s) => DropdownMenuItem(
                                        value: s['path']!,
                                        child: Text(s['name']!, style: TextStyle(fontSize: 13, color: Colors.white)),
                                      )),
                                      DropdownMenuItem(
                                        value: 'custom',
                                        child: Text('Custom Audio File...', style: TextStyle(fontSize: 13, color: AppColors.spiritual)),
                                      ),
                                    ],
                                    onChanged: (val) async {
                                      if (val == 'custom') {
                                        FilePickerResult? res = await FilePicker.platform.pickFiles(type: FileType.audio);
                                        if (res != null && res.files.single.path != null) {
                                          setDState(() => audioPath = res.files.single.path!);
                                        }
                                      } else if (val != null) {
                                        setDState(() => audioPath = val);
                                      }
                                    },
                                    dropdownColor: AppColors.surface,
                                    icon: Icon(Icons.arrow_drop_down, color: AppColors.spiritual),
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(width: 8),
                            IconButton(
                              icon: Icon(_playingAlarmId == 7777 ? Icons.stop_circle : Icons.play_circle_fill, color: AppColors.spiritual),
                              onPressed: () async {
                            if (_playingAlarmId == 7777) {
                              await _audioPlayer.stop();
                              setDState(() => _playingAlarmId = null);
                            } else {
                              try {
                                if (audioPath.startsWith('assets/')) {
                                  await _audioPlayer.play(AssetSource(audioPath.replaceFirst('assets/', '')));
                                } else {
                                  await _audioPlayer.play(DeviceFileSource(audioPath));
                                }
                                setDState(() => _playingAlarmId = 7777);
                              } catch (_) {}
                            }
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
                TextButton(onPressed: () => Navigator.pop(ctx), child: Text('CANCEL')),
                ElevatedButton(
                  onPressed: () async {
                    String timeStr = '${intervalMins}m Interval';
                    int intervalValue = intervalMins;
                    if (!isIntervalMode) {
                      intervalValue = 0;
                      int h = selectedTime.hour;
                      final period = h >= 12 ? 'PM' : 'AM';
                      if (h == 0) h = 12; else if (h > 12) h -= 12;
                      timeStr = '$h:${selectedTime.minute.toString().padLeft(2, '0')} $period';
                    }

                    await widget.repository.addCustomReminder(
                      title: titleCtrl.text,
                      timeString: timeStr,
                      intervalMinutes: intervalValue,
                      frequency: selectedFrequency,
                      customDays: List<String>.from(selectedCustomDays),
                      soundPath: audioPath,
                    );
                    if (mounted) {
                      Navigator.pop(ctx);
                      await _loadAlarms();
                      setState(() {});
                    }
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.spiritual),
                  child: Text('CREATE REMINDER', style: TextStyle(color: Colors.black)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final sched = widget.repository.schedule;

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: Text('Alarms & Reminders Hub', style: AppTypography.title(size: 18)),
        actions: [
          IconButton(
            icon: Icon(Icons.shield_outlined, color: AppColors.calmOrange),
            tooltip: 'Test 30-Min Morning Lockout',
            onPressed: () {
              widget.repository.triggerMorningLockout(true, durationMinutes: 30);
              if (widget.repository.isMorningLockoutActive) {
                Navigator.popUntil(context, (route) => route.isFirst);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Morning routine is already logged today, so the lockout will not start.')),
                );
              }
            },
          ),
          IconButton(
            icon: Icon(Icons.refresh, color: AppColors.spiritual),
            onPressed: () async {
              await widget.repository.updateScheduleAnchors();
              await _loadAlarms();
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('All anchors & alarms re-synced!'), duration: Duration(milliseconds: 1800)),
                );
              }
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Volume Management Card
            Container(
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.surfaceElevated),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.volume_up, color: AppColors.spiritual, size: 20),
                      SizedBox(width: 8),
                      Text('ALARM VOLUME & SOUND CONTROL', style: AppTypography.mono(size: 11, color: AppColors.spiritual).copyWith(fontWeight: FontWeight.bold)),
                    ],
                  ),
                  SizedBox(height: 10),
                  Row(
                    children: [
                      Text('Volume Level: ${(sched.customAlarmVolume * 100).toInt()}%', style: AppTypography.title(size: 13)),
                    ],
                  ),
                  Slider(
                    value: sched.customAlarmVolume,
                    min: 0.1,
                    max: 1.0,
                    divisions: 9,
                    activeColor: AppColors.spiritual,
                    onChanged: (val) {
                      setState(() {
                        sched.customAlarmVolume = val;
                        widget.repository.saveAll();
                      });
                    },
                  ),
                ],
              ),
            ),

            // ─── TEST ALARM BUTTON ────────────────────────────────────────────
            SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () async {
                  final testTime = DateTime.now().add(const Duration(seconds: 10));
                  try {
                    await Alarm.stop(9999);
                  } catch (_) {}
                  try {
                    await Alarm.set(
                      alarmSettings: AlarmSettings(
                        id: 9999,
                        dateTime: testTime,
                        assetAudioPath: 'assets/sounds/flee_alarm.wav',
                        volumeSettings: VolumeSettings.fade(
                          volume: widget.repository.schedule.customAlarmVolume,
                          fadeDuration: const Duration(seconds: 2),
                          volumeEnforced: true,
                        ),
                        notificationSettings: const NotificationSettings(
                          title: '🔔 XLOCK Test Alarm',
                          body: 'Your alarm system is WORKING. Tap STOP to dismiss.',
                          stopButton: 'STOP',
                        ),
                        loopAudio: true,
                        vibrate: true,
                        warningNotificationOnKill: false,
                      ),
                    );
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('⏰ TEST ALARM will ring in 10 seconds!'),
                          backgroundColor: Color(0xFF1DE9B6),
                          duration: Duration(seconds: 5),
                        ),
                      );
                    }
                  } catch (e) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
                      );
                    }
                  }
                },
                icon: Icon(Icons.alarm_add, color: Colors.black, size: 18),
                label: Text('TEST ALARM (RINGS IN 10 SECONDS)', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 13)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.spiritual,
                  padding: EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),

            SizedBox(height: 20),
            Text('CORE SCHEDULE ANCHOR ALARMS:', style: AppTypography.mono(size: 11, color: AppColors.textMuted)),
            SizedBox(height: 4),
            Text('Toggle each to enable/disable its alarm. Tap the clock icon to change the time.', style: AppTypography.body(size: 11, color: AppColors.textMuted)),
            SizedBox(height: 10),

            // 1. Wake & Consecration
            if (sched.wakeTime.isNotEmpty) _buildAnchorCard(
              title: 'Wake & Consecration',
              timeVal: sched.wakeTime,
              icon: Icons.wb_sunny,
              color: AppColors.spiritual,
              isEnabled: sched.wakeAlarmEnabled,
              onToggle: (val) async {
                setState(() => sched.wakeAlarmEnabled = val);
                await widget.repository.updateScheduleAnchors();
                await _loadAlarms();
              },
              onEdit: () => _editScheduleTime('Wake & Consecration', sched.wakeTime, (val) => sched.wakeTime = val),
            ),

            // 4. Check-in with Family & Friends
            if (sched.familyCheckInTime.isNotEmpty) _buildAnchorCard(
              title: 'Family & Friends Check-In',
              timeVal: sched.familyCheckInTime,
              icon: Icons.people,
              color: AppColors.mental,
              isEnabled: sched.familyAlarmEnabled,
              onToggle: (val) async {
                setState(() => sched.familyAlarmEnabled = val);
                await widget.repository.updateScheduleAnchors();
                await _loadAlarms();
              },
              onEdit: () => _editScheduleTime('Family Check-in', sched.familyCheckInTime, (val) => sched.familyCheckInTime = val),
            ),

            // 5. Check-in with Babe
            if (sched.babeCheckInTime.isNotEmpty) _buildAnchorCard(
              title: 'Check-in with Babe',
              timeVal: sched.babeCheckInTime,
              icon: Icons.favorite,
              color: const Color(0xFFFF007A),
              isEnabled: sched.babeAlarmEnabled,
              onToggle: (val) async {
                setState(() => sched.babeAlarmEnabled = val);
                await widget.repository.updateScheduleAnchors();
                await _loadAlarms();
              },
              onEdit: () => _editScheduleTime('Check-in with Babe', sched.babeCheckInTime, (val) => sched.babeCheckInTime = val),
            ),

            // 6. Night Prayer Window
            if (sched.sleepTime.isNotEmpty) _buildAnchorCard(
              title: 'Night Prayer Window',
              timeVal: sched.sleepTime,
              icon: Icons.nightlight_round,
              color: AppColors.spiritual,
              isEnabled: sched.prayerAlarmEnabled,
              onToggle: (val) async {
                setState(() => sched.prayerAlarmEnabled = val);
                await widget.repository.updateScheduleAnchors();
                await _loadAlarms();
              },
              onEdit: () => _editScheduleTime('Night Prayer', sched.sleepTime, (val) => sched.sleepTime = val),
            ),

            // 7. Water & Hourly Lock-In Pulses (notification-based, always shown)
            _buildAnchorCard(
              title: 'Hourly Water & Lock-In Pulses',
              timeVal: 'Every Hour (8 AM - 9 PM)',
              icon: Icons.water_drop,
              color: const Color(0xFF00E5FF),
              isEnabled: sched.waterRemindersEnabled || sched.hourlyPulsesEnabled,
              onToggle: (val) async {
                setState(() {
                  sched.waterRemindersEnabled = val;
                  sched.hourlyPulsesEnabled = val;
                });
                await widget.repository.saveAll();
                await widget.repository.scheduleHydrationReminders();
                await widget.repository.scheduleHourlyPulses();
                await _loadAlarms();
              },
              onEdit: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Hourly Water reminders run from 8 AM to 9 PM. Toggle to enable/disable.'), duration: Duration(milliseconds: 2000)),
                );
              },
            ),

            SizedBox(height: 24),
            // Quiet Hours Window Section
            Container(
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.recoveryRed.withOpacity(0.4)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.do_not_disturb_on, color: AppColors.recoveryRed, size: 20),
                      SizedBox(width: 8),
                      Text('QUIET HOURS WINDOW', style: AppTypography.mono(size: 11, color: AppColors.recoveryRed).copyWith(fontWeight: FontWeight.bold)),
                    ],
                  ),
                  SizedBox(height: 8),
                  Text('Non-critical background pulses are silenced during quiet hours:', style: AppTypography.body(size: 12, color: AppColors.textMuted)),
                  SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      ElevatedButton.icon(
                        onPressed: () => _editScheduleTime('Quiet Hours Start', sched.quietHoursStart, (val) => sched.quietHoursStart = val),
                        icon: const Icon(Icons.nightlight_round, size: 14, color: Colors.black),
                        label: Text('Start: ${sched.quietHoursStart}', style: AppTypography.mono(size: 12, color: Colors.black).copyWith(fontWeight: FontWeight.bold)),
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: Colors.black, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10)),
                      ),
                      ElevatedButton.icon(
                        onPressed: () => _editScheduleTime('Quiet Hours End', sched.quietHoursEnd, (val) => sched.quietHoursEnd = val),
                        icon: const Icon(Icons.wb_sunny, size: 14, color: Colors.black),
                        label: Text('End: ${sched.quietHoursEnd}', style: AppTypography.mono(size: 12, color: Colors.black).copyWith(fontWeight: FontWeight.bold)),
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: Colors.black, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10)),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('CUSTOM USER ALARMS:', style: AppTypography.mono(size: 11, color: AppColors.textMuted).copyWith(fontWeight: FontWeight.bold)),
                ElevatedButton.icon(
                  onPressed: _addCustomAlarm,
                  icon: Icon(Icons.add_alarm, size: 14, color: Colors.black),
                  label: Text('Add Alarm', style: TextStyle(fontSize: 11, color: Colors.black, fontWeight: FontWeight.bold)),
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.spiritual),
                ),
              ],
            ),
            SizedBox(height: 10),
            if (widget.repository.customAlarms.isEmpty)
              Padding(
                padding: EdgeInsets.symmetric(vertical: 10),
                child: Text('No custom user alarms created yet.', style: AppTypography.body(size: 12, color: AppColors.textMuted)),
              )
            else
              ...widget.repository.customAlarms.map((alarm) {
                final soundLabel = (alarm.soundPath == null || alarm.soundPath!.startsWith('assets/')) ? 'Default Sound' : 'Custom Sound';
                final daysStr = alarm.frequency == 'Custom Days' && alarm.customDays.isNotEmpty ? ' (${alarm.customDays.join(",")})' : '';
                return Container(
                  margin: EdgeInsets.only(bottom: 8),
                  padding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceElevated,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.spiritual.withOpacity(0.3)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.alarm_on, color: AppColors.spiritual, size: 22),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(alarm.title, style: AppTypography.title(size: 14)),
                                SizedBox(width: 8),
                                Container(
                                  padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(color: AppColors.spiritual.withOpacity(0.2), borderRadius: BorderRadius.circular(4)),
                                  child: Text('${alarm.frequency}$daysStr', style: TextStyle(fontSize: 10, color: AppColors.spiritual, fontWeight: FontWeight.bold)),
                                ),
                              ],
                            ),
                            SizedBox(height: 2),
                            Text('Time: ${alarm.timeString} · Sound: $soundLabel', style: AppTypography.mono(size: 11, color: AppColors.textMuted)),
                          ],
                        ),
                      ),
                      Switch(
                        value: alarm.isEnabled,
                        activeColor: AppColors.spiritual,
                        onChanged: (val) async {
                          await widget.repository.toggleCustomAlarm(alarm.id);
                          await _loadAlarms();
                          setState(() {});
                        },
                      ),
                      IconButton(
                        icon: Icon(Icons.delete_outline, color: AppColors.recoveryRed, size: 18),
                        onPressed: () async {
                          await widget.repository.deleteCustomAlarm(alarm.id);
                          await _loadAlarms();
                          setState(() {});
                        },
                      ),
                    ],
                  ),
                );
              }).toList(),

            SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('CUSTOM RECURRING REMINDERS:', style: AppTypography.mono(size: 11, color: AppColors.textMuted).copyWith(fontWeight: FontWeight.bold)),
                ElevatedButton.icon(
                  onPressed: _showAddCustomReminderDialog,
                  icon: Icon(Icons.add_alert, size: 14, color: Colors.black),
                  label: Text('Add Reminder', style: TextStyle(fontSize: 11, color: Colors.black, fontWeight: FontWeight.bold)),
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.spiritual),
                ),
              ],
            ),
            SizedBox(height: 10),
            if (widget.repository.customReminders.isEmpty)
              Padding(
                padding: EdgeInsets.symmetric(vertical: 10),
                child: Text('No custom reminders created yet.', style: AppTypography.body(size: 12, color: AppColors.textMuted)),
              )
            else
              ...widget.repository.customReminders.map((rem) {
                final daysStr = rem.frequency == 'Custom Days' && rem.customDays.isNotEmpty ? ' (${rem.customDays.join(",")})' : '';
                return Container(
                  margin: EdgeInsets.only(bottom: 8),
                  padding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceElevated,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.notifications_active, color: AppColors.spiritual, size: 20),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(rem.title, style: AppTypography.title(size: 14)),
                                SizedBox(width: 8),
                                Container(
                                  padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(color: AppColors.spiritual.withOpacity(0.2), borderRadius: BorderRadius.circular(4)),
                                  child: Text('${rem.frequency}$daysStr', style: TextStyle(fontSize: 10, color: AppColors.spiritual, fontWeight: FontWeight.bold)),
                                ),
                              ],
                            ),
                            SizedBox(height: 2),
                            Text('Time / Interval: ${rem.timeString}', style: AppTypography.mono(size: 11, color: AppColors.textMuted)),
                          ],
                        ),
                      ),
                      Switch(
                        value: rem.isEnabled,
                        activeColor: AppColors.spiritual,
                        onChanged: (val) async {
                          await widget.repository.toggleCustomReminder(rem.id);
                          await _loadAlarms();
                          setState(() {});
                        },
                      ),
                      IconButton(
                        icon: Icon(Icons.delete_outline, color: AppColors.recoveryRed, size: 18),
                        onPressed: () async {
                          await widget.repository.deleteCustomReminder(rem.id);
                          await _loadAlarms();
                          setState(() {});
                        },
                      ),
                    ],
                  ),
                );
              }).toList(),

            SizedBox(height: 24),
            Text('ACTIVE PHONE ALARMS:', style: AppTypography.mono(size: 11, color: AppColors.textMuted)),
            SizedBox(height: 10),

            if (activeAlarms.isEmpty)
              Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text('No active system alarms.', style: AppTypography.body(size: 13, color: AppColors.textMuted)),
              )
            else
              ...activeAlarms.map((alarm) {
                final time = TimeOfDay.fromDateTime(alarm.dateTime);
                final isPlaying = _playingAlarmId == alarm.id;
                return Container(
                  margin: EdgeInsets.only(bottom: 10),
                  padding: EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceElevated,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(isPlaying ? Icons.speaker_notes : Icons.alarm, color: AppColors.spiritual, size: 24),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(alarm.notificationSettings.title, style: AppTypography.title(size: 14)),
                            Text(time.format(context), style: AppTypography.mono(size: 12, color: AppColors.spiritual)),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: Icon(isPlaying ? Icons.stop_circle : Icons.play_circle_fill, color: AppColors.spiritual),
                        onPressed: () => _testAlarmSound(alarm.id, alarm.assetAudioPath),
                      ),
                      IconButton(
                        icon: Icon(Icons.delete, color: AppColors.recoveryRed, size: 20),
                        onPressed: () async {
                          await Alarm.stop(alarm.id);
                          _loadAlarms();
                        },
                      ),
                    ],
                  ),
                );
              }).toList(),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addCustomAlarm,
        backgroundColor: AppColors.spiritual,
        icon: Icon(Icons.add, color: AppColors.bg),
        label: Text('New Custom Alarm', style: AppTypography.title(size: 13, color: AppColors.bg)),
      ),
    );
  }

  Widget _buildAnchorCard({
    required String title,
    required String timeVal,
    required IconData icon,
    required Color color,
    required VoidCallback onEdit,
    bool isEnabled = true,
    Function(bool)? onToggle,
  }) {
    return Container(
      margin: EdgeInsets.only(bottom: 10),
      padding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: isEnabled ? AppColors.surface : AppColors.bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isEnabled ? color.withOpacity(0.4) : AppColors.surfaceElevated),
      ),
      child: Row(
        children: [
          Icon(icon, color: isEnabled ? color : AppColors.textMuted, size: 22),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTypography.title(size: 13, color: isEnabled ? AppColors.textPrimary : AppColors.textMuted)),
                Text(timeVal, style: AppTypography.mono(size: 11, color: isEnabled ? color : AppColors.textMuted).copyWith(fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          if (onToggle != null)
            Switch(
              value: isEnabled,
              activeColor: color,
              onChanged: onToggle,
            ),
          IconButton(
            icon: Icon(Icons.access_time, color: AppColors.textMuted, size: 20),
            onPressed: onEdit,
            tooltip: 'Change time',
          ),
        ],
      ),
    );
  }
}

