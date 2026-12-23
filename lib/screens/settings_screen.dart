import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import '../theme/app_theme.dart';
import '../data/app_repository.dart';
import 'alarms_screen.dart';
import 'help_guide_screen.dart';
import 'onboarding_screen.dart';

class SettingsScreen extends StatefulWidget {
  final AppRepository repository;
  final VoidCallback onRestartOnboarding;

  const SettingsScreen({
    Key? key,
    required this.repository,
    required this.onRestartOnboarding,
  }) : super(key: key);

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  Future<void> _exportBackup() async {
    try {
      final jsonStr = widget.repository.exportEncryptedBackup();
      final dateStr = widget.repository.todayString.replaceAll('-', '_');
      final fileName = 'xlock_backup_$dateStr.json';
      final bytes = Uint8List.fromList(utf8.encode(jsonStr));

      // 1. Try native FilePicker.platform.saveFile so user directly chooses Downloads or device folder
      String? savedPath;
      try {
        savedPath = await FilePicker.platform.saveFile(
          dialogTitle: 'Save XLOCK Backup JSON',
          fileName: fileName,
          type: FileType.custom,
          allowedExtensions: ['json'],
          bytes: bytes,
        );
      } catch (e) {
        debugPrint('FilePicker saveFile fallback: $e');
      }

      // 2. Also write a local file in app documents / cache to ensure sharing always succeeds
      final tempDir = await getTemporaryDirectory();
      final tempFile = File('${tempDir.path}/$fileName');
      await tempFile.writeAsBytes(bytes);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(savedPath != null
                ? 'Backup saved to device: $fileName'
                : 'Backup created: $fileName'),
            duration: const Duration(seconds: 4),
            backgroundColor: AppColors.surfaceElevated,
            action: SnackBarAction(
              label: 'Share',
              textColor: const Color(0xFF00E5FF),
              onPressed: () {
                final box = context.findRenderObject() as RenderBox?;
                final origin = box != null ? (box.localToGlobal(Offset.zero) & box.size) : null;
                Share.shareXFiles(
                  [XFile(tempFile.path, mimeType: 'application/json', name: fileName)],
                  subject: 'XLOCK Backup ($dateStr)',
                  text: 'XLOCK Encrypted Backup ($dateStr)',
                  sharePositionOrigin: origin,
                );
              },
            ),
          ),
        );
      }

      // If user cancelled the picker dialog, also present share sheet to allow saving to Drive/Files
      if (savedPath == null) {
        final box = context.findRenderObject() as RenderBox?;
        final origin = box != null ? (box.localToGlobal(Offset.zero) & box.size) : null;
        await Share.shareXFiles(
          [XFile(tempFile.path, mimeType: 'application/json', name: fileName)],
          subject: 'XLOCK Backup ($dateStr)',
          text: 'XLOCK Encrypted Backup ($dateStr)',
          sharePositionOrigin: origin,
        );
      }
    } catch (e) {
      final jsonStr = widget.repository.exportEncryptedBackup();
      final box = context.findRenderObject() as RenderBox?;
      final origin = box != null ? (box.localToGlobal(Offset.zero) & box.size) : null;
      await Share.share(jsonStr, subject: 'XLOCK Backup', sharePositionOrigin: origin);
    }
  }

  void _showResetAppDataDialog() {
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: AppColors.surfaceElevated,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('RESET ALL APP DATA', style: TextStyle(color: Color(0xFFFF5252), fontWeight: FontWeight.bold, fontSize: 16)),
        content: const Text(
          'Are you sure you want to completely clear all logs, streak counters, custom tracking, and profile information? This action cannot be undone.',
          style: TextStyle(color: Colors.white70, fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('CANCEL', style: TextStyle(color: Colors.white60)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFF5252)),
            onPressed: () async {
              await widget.repository.resetAppData();
              Navigator.pop(c);
              widget.onRestartOnboarding();
              if (mounted) Navigator.pop(context);
            },
            child: const Text('RESET EVERYTHING', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Future<void> _restoreBackup() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
        withData: true,
      );
      if (result != null && result.files.isNotEmpty) {
        final pickedFile = result.files.first;
        String content = '';
        if (pickedFile.bytes != null) {
          content = utf8.decode(pickedFile.bytes!);
        } else if (pickedFile.path != null) {
          content = await File(pickedFile.path!).readAsString();
        }

        if (content.trim().isNotEmpty) {
          final success = await widget.repository.restoreFromBackupJson(content);
          if (mounted) {
            if (success) {
              showDialog(
                context: context,
                builder: (c) => AlertDialog(
                  backgroundColor: AppColors.surfaceElevated,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  title: Row(
                    children: [
                      const Icon(Icons.check_circle, color: Colors.green, size: 22),
                      const SizedBox(width: 8),
                      Text('RESTORE COMPLETE', style: AppTypography.title(size: 16)),
                    ],
                  ),
                  content: Text(
                    'All your daily history, recovery streaks, alarms, custom logs, and profile have been successfully restored.',
                    style: AppTypography.body(size: 13, color: Colors.white70),
                  ),
                  actions: [
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: Colors.black,
                      ),
                      onPressed: () {
                        Navigator.pop(c);
                        setState(() {});
                      },
                      child: const Text('OK', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              );
            } else {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Invalid backup file or corrupt data format.')),
              );
            }
          }
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to restore backup: $e')),
        );
      }
    }
  }

  void _showChangePinDialog({
    required String title,
    required String description,
    required String savedMessage,
    required void Function(String pin) onSave,
    String initialPin = '',
  }) {
    final pinController = TextEditingController(text: initialPin);
    String? errorText;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            backgroundColor: AppColors.surfaceElevated,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Text(title, style: AppTypography.mono(size: 15, color: Colors.white).copyWith(fontWeight: FontWeight.bold)),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  description,
                  style: AppTypography.body(size: 13, color: AppColors.textMuted),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: pinController,
                  keyboardType: TextInputType.number,
                  maxLength: 4,
                  obscureText: true,
                  textAlign: TextAlign.center,
                  style: AppTypography.mono(size: 24, color: Colors.white).copyWith(letterSpacing: 10),
                  decoration: InputDecoration(
                    counterText: '',
                    filled: true,
                    fillColor: AppColors.surface,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                    errorText: errorText,
                  ),
                  onChanged: (val) {
                    if (errorText != null) setDialogState(() => errorText = null);
                  },
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text('CANCEL', style: AppTypography.title(size: 13, color: Colors.white60)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                onPressed: () {
                  final pin = pinController.text.trim();
                  if (!AppRepository.isValidPin(pin)) {
                    setDialogState(() => errorText = 'PIN must be exactly 4 digits');
                    return;
                  }
                  onSave(pin);
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(savedMessage)),
                  );
                  setState(() {});
                },
                child: Text('SAVE PIN', style: AppTypography.title(size: 13, color: Colors.black)),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showRecoveryPinDialog() => _showChangePinDialog(
        title: 'SET RECOVERY 4-DIGIT PIN',
        description: 'Enter a 4-digit code required to unlock and access the private recovery layer.',
        savedMessage: 'Recovery PIN updated successfully',
        onSave: widget.repository.setRecoveryPin,
        initialPin: widget.repository.recoveryPin,
      );

  void _showMorningPinDialog() => _showChangePinDialog(
        title: 'SET MORNING UNLOCK PIN',
        description: 'Enter a 4-digit code required to end the Morning Phone Lockout early.',
        savedMessage: 'Morning unlock PIN updated successfully',
        onSave: widget.repository.setMorningUnlockPin,
      );

  @override
  Widget build(BuildContext context) {
    final sched = widget.repository.schedule;

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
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
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.textPrimary.withOpacity(0.12),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.settings, color: AppColors.textPrimary, size: 24),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('SYSTEM CONFIGURATION', style: AppTypography.mono(size: 11, color: AppColors.textMuted).copyWith(letterSpacing: 1.5, fontWeight: FontWeight.w700)),
                          Text('Settings & Schedule', style: AppTypography.displayBold(size: 22)),
                        ],
                      ),
                    ],
                  ),
                  IconButton(
                    onPressed: () {
                      widget.repository.saveAll();
                      Navigator.pop(context);
                    },
                    icon: const Icon(Icons.close, color: AppColors.textPrimary),
                    style: IconButton.styleFrom(backgroundColor: AppColors.surfaceElevated),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Core Pillars Configuration Card
              _buildSectionHeader('CORE PILLARS CONFIGURATION'),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.card),
                  border: Border.all(color: AppColors.surfaceElevated),
                ),
                child: Column(
                  children: [
                    _buildToggleRow(
                      'Focus Pillar (Mental)',
                      'Daily Pomodoro, deep work tracker & reading log',
                      widget.repository.isPillarEnabled('focus'),
                      (val) {
                        widget.repository.setPillarEnabled('focus', val);
                        setState(() {});
                      },
                    ),
                    Divider(color: AppColors.surfaceElevated),
                    _buildToggleRow(
                      'Faith Pillar (Spiritual)',
                      'Daily scriptures, prayer records & fasting tracker',
                      widget.repository.isPillarEnabled('faith'),
                      (val) {
                        widget.repository.setPillarEnabled('faith', val);
                        setState(() {});
                      },
                    ),
                    Divider(color: AppColors.surfaceElevated),
                    _buildToggleRow(
                      'Body Pillar (Physical)',
                      'Rep counting, gym modes & water tracking',
                      widget.repository.isPillarEnabled('body'),
                      (val) {
                        widget.repository.setPillarEnabled('body', val);
                        setState(() {});
                      },
                    ),
                    Divider(color: AppColors.surfaceElevated),
                    _buildToggleRow(
                      'Recovery Pillar (Sobriety & Accountability)',
                      'Emergency flee button, clean streak tracker & check-ins',
                      widget.repository.isPillarEnabled('recovery'),
                      (val) {
                        widget.repository.setPillarEnabled('recovery', val);
                        setState(() {});
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Alarms & Schedules Navigation Button
              _buildSectionHeader('ALARMS & TIMERS MANAGEMENT'),
              InkWell(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => AlarmsScreen(repository: widget.repository)),
                  );
                },
                borderRadius: BorderRadius.circular(AppRadius.card),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppRadius.card),
                    border: Border.all(color: AppColors.surfaceElevated),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.alarm, color: AppColors.ember, size: 20),
                          const SizedBox(width: 12),
                          Text('Manage Alarms & Sounds', style: AppTypography.title(size: 15)),
                        ],
                      ),
                      const Icon(Icons.arrow_forward_ios, color: AppColors.textMuted, size: 14),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Reminders & Notifications
              _buildSectionHeader('INTELLIGENT SYSTEM ALERTS & REMINDERS'),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.card),
                  border: Border.all(color: AppColors.surfaceElevated),
                ),
                child: Column(
                  children: [
                    _buildToggleRow('Daily Push Notifications', 'Master control for system push banners', sched.masterNotificationsEnabled, (val) {
                      setState(() => sched.masterNotificationsEnabled = val);
                      widget.repository.saveAll();
                    }),
                    Divider(color: AppColors.surfaceElevated),
                    _buildToggleRow('Hourly Pulses (~7AM – 1AM)', 'Rotates exact question check-in list', sched.hourlyPulsesEnabled, (val) {
                      setState(() => sched.hourlyPulsesEnabled = val);
                      widget.repository.saveAll();
                      widget.repository.scheduleHourlyPulses();
                    }),
                    Divider(color: AppColors.surfaceElevated),
                    _buildToggleRow('Water Hydration Reminders', 'Pulses every 2 hours during active hours', sched.waterRemindersEnabled, (val) {
                      setState(() => sched.waterRemindersEnabled = val);
                      widget.repository.saveAll();
                      widget.repository.scheduleHydrationReminders();
                    }),
                    Divider(color: AppColors.surfaceElevated),
                    _buildToggleRow('Prayer & Wake Window Alarms', '11:00 PM evening prayer and wake alerts', sched.prayerRemindersEnabled, (val) {
                      setState(() => sched.prayerRemindersEnabled = val);
                      widget.repository.saveAll();
                    }),
                    Divider(color: AppColors.surfaceElevated),
                    _buildToggleRow('App Startup Chime', 'Play welcome sound on launch', sched.startupSoundEnabled, (val) {
                      setState(() => sched.startupSoundEnabled = val);
                      widget.repository.saveAll();
                    }),
                    Divider(color: AppColors.surfaceElevated),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Vibration Intensity Tier', style: AppTypography.title(size: 14)),
                            Text('Select vibration channel strength', style: AppTypography.body(size: 12, color: AppColors.textMuted)),
                          ],
                        ),
                        DropdownButton<String>(
                          value: sched.vibrationTier,
                          dropdownColor: AppColors.surfaceElevated,
                          style: AppTypography.mono(size: 13, color: AppColors.ember),
                          underline: const SizedBox(),
                          onChanged: (val) {
                            if (val != null) setState(() => sched.vibrationTier = val);
                          },
                          items: ['Strong', 'Standard'].map((t) => DropdownMenuItem(value: t, child: Text(t == 'Strong' ? 'Strong (MAX Urgency)' : 'Standard [250ms]'))).toList(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Quiet Hours Window:', style: AppTypography.title(size: 14)),
                        Text('${sched.quietHoursStart} – ${sched.quietHoursEnd}', style: AppTypography.mono(size: 13, color: AppColors.textMuted)),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Schedule Anchors Card
              _buildSectionHeader('DAILY SCHEDULE ANCHORS (SECTION 4.2)'),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.card),
                  border: Border.all(color: AppColors.surfaceElevated),
                ),
                child: Column(
                  children: [
                    _buildTimeRow('Morning Wake Anchor', sched.wakeTime, (newTime) => setState(() => sched.wakeTime = newTime)),
                    Divider(color: AppColors.surfaceElevated),
                    _buildTimeRow('Evening Prayer Window Start', sched.prayerTime, (newTime) => setState(() => sched.prayerTime = newTime)),
                    Divider(color: AppColors.surfaceElevated),
                    _buildPinRow('Morning Unlock PIN', widget.repository.hasMorningUnlockPin, _showMorningPinDialog),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Recovery & Accountability Settings Card
              _buildSectionHeader('RECOVERY LAYER CONFIGURATION'),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.card),
                  border: Border.all(color: AppColors.surfaceElevated),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildToggleRow(
                      'Lock Recovery with PIN',
                      'Require 4-digit PIN to access Recovery screen',
                      widget.repository.recoveryLockedWithPin,
                      (val) => setState(() => widget.repository.setRecoveryLockedWithPin(val)),
                    ),
                    if (widget.repository.recoveryLockedWithPin) ...[
                      Divider(color: AppColors.surfaceElevated),
                      _buildPinRow('Security PIN Protection', true, _showRecoveryPinDialog),
                    ],
                    Divider(color: AppColors.surfaceElevated),
                    const SizedBox(height: 6),
                    Text('Accountability Contact Name:', style: AppTypography.body(size: 12, color: AppColors.textMuted)),
                    const SizedBox(height: 4),
                    TextField(
                      controller: TextEditingController(text: sched.accountabilityContactName),
                      style: AppTypography.body(size: 14),
                      onChanged: (val) => sched.accountabilityContactName = val,
                      decoration: InputDecoration(filled: true, fillColor: AppColors.surfaceElevated, border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none)),
                    ),
                    const SizedBox(height: 12),
                    Text('Accountability Phone / WhatsApp:', style: AppTypography.body(size: 12, color: AppColors.textMuted)),
                    const SizedBox(height: 4),
                    TextField(
                      controller: TextEditingController(text: sched.accountabilityContactPhone),
                      style: AppTypography.mono(size: 14),
                      onChanged: (val) => sched.accountabilityContactPhone = val,
                      decoration: InputDecoration(filled: true, fillColor: AppColors.surfaceElevated, border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Backup & Portability Card
              _buildSectionHeader('DATA PORTABILITY & BACKUP (SECTION 11)'),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.card),
                  border: Border.all(color: AppColors.surfaceElevated),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Encrypted JSON Export & Restore', style: AppTypography.title(size: 15)),
                    const SizedBox(height: 6),
                    Text('Export all logs, custom routines, vault file metadata, and private recovery data right now to save or share locally.', style: AppTypography.body(size: 13, color: AppColors.textMuted)),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _exportBackup,
                            icon: const Icon(Icons.download, color: Colors.black, size: 18),
                            label: Text('Export JSON', style: AppTypography.title(size: 14, color: Colors.black)),
                            style: ElevatedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: Colors.black, padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.button))),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _restoreBackup,
                            icon: const Icon(Icons.upload, color: Colors.white, size: 18),
                            label: Text('Restore JSON', style: AppTypography.title(size: 14, color: Colors.white)),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              side: const BorderSide(color: Colors.white54, width: 1.5),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.button)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Tips & Guides and Interactive Walkthrough
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => HelpGuideScreen(repository: widget.repository),
                      ),
                    );
                  },
                  icon: const Icon(Icons.menu_book_rounded, color: Colors.black, size: 18),
                  label: Text('Tips & How-To Guides', style: AppTypography.title(size: 14, color: Colors.black).copyWith(fontWeight: FontWeight.bold)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.button)),
                  ),
                ),
              ),
              const SizedBox(height: 12),



              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => OnboardingScreen(repository: widget.repository, isRerun: true),
                      ),
                    );
                  },
                  icon: const Icon(Icons.assignment_ind_outlined, color: AppColors.ember, size: 18),
                  label: Text('Re-Run Onboarding & Profile Setup', style: AppTypography.title(size: 14, color: AppColors.ember)),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.ember),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.button)),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _showResetAppDataDialog,
                  icon: const Icon(Icons.delete_forever, color: Color(0xFFFF5252), size: 18),
                  label: Text('Reset All App Data', style: AppTypography.title(size: 14, color: const Color(0xFFFF5252))),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    side: const BorderSide(color: Color(0xFFFF5252)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.button)),
                  ),
                ),
              ),
              const SizedBox(height: 36),
              Center(
                child: Text(
                  '© 2026 Shadrach (XENO) · All Rights Reserved',
                  style: AppTypography.mono(size: 11, color: AppColors.textMuted).copyWith(letterSpacing: 1.2),
                ),
              ),
              const SizedBox(height: 80),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        title,
        style: AppTypography.mono(size: 11, color: AppColors.ember).copyWith(letterSpacing: 1.2, fontWeight: FontWeight.w700),
      ),
    );
  }

  Widget _buildToggleRow(String title, String subtitle, bool value, Function(bool) onChanged) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTypography.title(size: 14)),
                Text(subtitle, style: AppTypography.body(size: 12, color: AppColors.textMuted)),
              ],
            ),
          ),
          Switch(
            value: value,
            activeColor: AppColors.ember,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  Widget _buildPinRow(String title, bool isSet, VoidCallback onPressed) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppTypography.title(size: 14)),
              Text(isSet ? 'Active PIN: ••••' : 'Not set', style: AppTypography.mono(size: 12, color: AppColors.textMuted)),
            ],
          ),
          ElevatedButton(
            onPressed: onPressed,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: Colors.black,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: Text(isSet ? 'Change PIN' : 'Set PIN', style: AppTypography.title(size: 12, color: Colors.black)),
          ),
        ],
      ),
    );
  }

  Widget _buildTimeRow(String title, String timeStr, Function(String) onSelectTime) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: AppTypography.title(size: 14)),
          InkWell(
            onTap: () async {
              // Show time picker
              final time = await showTimePicker(context: context, initialTime: const TimeOfDay(hour: 7, minute: 0), builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: false), child: child!),);
              if (time != null) {
                final formatted = time.format(context);
                onSelectTime(formatted);
              }
            },
            borderRadius: BorderRadius.circular(8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(color: AppColors.surfaceElevated, borderRadius: BorderRadius.circular(8)),
              child: Text(timeStr, style: AppTypography.mono(size: 14, color: AppColors.ember).copyWith(fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ),
    );
  }
}

