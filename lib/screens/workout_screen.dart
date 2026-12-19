import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../theme/app_theme.dart';
import '../data/app_repository.dart';
import '../models/workout_models.dart';
import '../engine/workout_engine.dart';
import '../data/workout_split_data.dart';

class WorkoutScreen extends StatefulWidget {
  final AppRepository repository;

  const WorkoutScreen({Key? key, required this.repository}) : super(key: key);

  @override
  State<WorkoutScreen> createState() => _WorkoutScreenState();
}

class _WorkoutScreenState extends State<WorkoutScreen> {
  String _selectedGender = 'Male';
  String _selectedGoal = 'Build Muscle';
  String _selectedSplit = 'Push';
  late WorkoutSession _currentSession;

  // Rest Timer State (5 Presets: 30s, 1m, 2m, 3m, 5m)
  Timer? _restTimer;
  int _timerSecondsRemaining = 0;
  int _initialTimerSeconds = 60;
  bool _isTimerRunning = false;
  final AudioPlayer _timerAudioPlayer = AudioPlayer();

  @override
  void initState() {
    super.initState();
    _selectedGender = widget.repository.profile.gender.isNotEmpty
        ? widget.repository.profile.gender
        : 'Male';

    // Prioritize today's active session, then last active split, then pinned splits, then default
    final today = widget.repository.todayString;
    final todaySessions = widget.repository.workoutHistory.where((s) => s.dateString == today).toList();
    if (todaySessions.isNotEmpty) {
      _selectedSplit = todaySessions.last.splitName;
    } else if (widget.repository.lastActiveWorkoutSplit != null && widget.repository.lastActiveWorkoutSplit!.isNotEmpty) {
      _selectedSplit = widget.repository.lastActiveWorkoutSplit!;
    } else if (widget.repository.pinnedWorkoutSplits.isNotEmpty) {
      _selectedSplit = widget.repository.pinnedWorkoutSplits.first;
    }

    _loadOrCreateSession();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.repository.isGymRestRunning) {
        final rem = widget.repository.gymRestRemainingSeconds;
        if (rem > 0) {
          setState(() {
            _timerSecondsRemaining = rem;
            _initialTimerSeconds = widget.repository.gymRestInitialSeconds > 0
                ? widget.repository.gymRestInitialSeconds
                : rem;
            _isTimerRunning = true;
          });
          _startLocalTicker();
        }
      }
    });
  }

  void _saveCurrentSession() {
    final today = widget.repository.todayString;
    final existingIndex = widget.repository.workoutHistory.indexWhere(
      (s) => s.dateString == today && s.splitName == _currentSession.splitName,
    );
    if (existingIndex == -1) {
      widget.repository.workoutHistory.add(_currentSession);
    } else {
      widget.repository.workoutHistory[existingIndex] = _currentSession;
    }
    widget.repository.setLastActiveWorkoutSplit(_selectedSplit);
    if (_currentSession.isCompleted) {
      widget.repository.todayLog.physicalCheckIn = true;
    }
    widget.repository.saveAll();
  }

  void _precacheExerciseGifs() {
    for (final exercise in _currentSession.exercises) {
      final path = exercise.imagePath;
      if (path.startsWith('assets/')) {
        try {
          precacheImage(AssetImage(path), context, onError: (e, s) {});
        } catch (_) {}
      }
    }
  }

  @override
  void dispose() {
    _saveCurrentSession();
    _restTimer?.cancel();
    _timerAudioPlayer.dispose();
    super.dispose();
  }

  void _loadOrCreateSession() {
    final today = widget.repository.todayString;
    final existingIndex = widget.repository.workoutHistory.indexWhere(
      (s) => s.dateString == today && s.splitName == _selectedSplit,
    );
    if (existingIndex != -1) {
      _currentSession = widget.repository.workoutHistory[existingIndex];
      _selectedSplit = _currentSession.splitName;
    } else {
      _currentSession = WorkoutSession(
        dateString: today,
        splitName: _selectedSplit,
        exercises: WorkoutSplitData.exercisesForSplit(_selectedSplit, gender: _selectedGender, goal: _selectedGoal),
      );
      widget.repository.workoutHistory.add(_currentSession);
      widget.repository.setLastActiveWorkoutSplit(_selectedSplit);
      widget.repository.saveAll();
    }
    _migrateExerciseAssets();
  }

  void _migrateExerciseAssets() {
    var migrated = false;
    for (final exercise in _currentSession.exercises) {
      final localAsset = WorkoutSplitData.assetForExerciseName(exercise.name);
      if (localAsset != null && exercise.imagePath != localAsset && !exercise.imagePath.contains('Cable Standing') && !exercise.imagePath.contains('EZ barbell')) {
        exercise.imagePath = localAsset;
        migrated = true;
      }
    }
    if (migrated) widget.repository.saveAll();
  }

  void _changeGender(String gender) {
    setState(() {
      _selectedGender = gender;
      final availableSplits = _selectedGender == 'Female' ? WorkoutSplitData.femaleSplits : WorkoutSplitData.maleSplits;
      if (!availableSplits.contains(_selectedSplit)) {
        _selectedSplit = availableSplits.first;
      }
      _loadOrCreateSession();
    });
  }

  void _changeGoal(String goal) {
    setState(() {
      _selectedGoal = goal;
      _loadOrCreateSession();
    });
  }

  void _changeSplit(String split) {
    _saveCurrentSession();
    final today = widget.repository.todayString;
    final existingIndex = widget.repository.workoutHistory.indexWhere(
      (s) => s.dateString == today && s.splitName == split,
    );
    setState(() {
      _selectedSplit = split;
      widget.repository.setLastActiveWorkoutSplit(split);
      if (existingIndex != -1) {
        _currentSession = widget.repository.workoutHistory[existingIndex];
      } else {
        final customRoutine = widget.repository.customWorkoutRoutines.firstWhere(
          (r) => r['name'] == split,
          orElse: () => {},
        );
        List<ExerciseLog> initialExercises;
        if (customRoutine.isNotEmpty && customRoutine['exerciseNames'] is List) {
          final names = (customRoutine['exerciseNames'] as List).cast<String>();
          initialExercises = names.map((exName) {
            final asset = WorkoutSplitData.assetForExerciseName(exName) ?? 'assets/gifs/push-up.gif';
            return ExerciseLog(
              exerciseId: '${split}_${exName}_${DateTime.now().millisecondsSinceEpoch}',
              name: exName,
              category: 'Custom',
              sets: [],
              targetMinReps: 8,
              targetMaxReps: 12,
              imagePath: asset,
              targetSets: 3,
            );
          }).toList();
        } else {
          initialExercises = WorkoutSplitData.exercisesForSplit(split, gender: _selectedGender, goal: _selectedGoal);
        }
        _currentSession = WorkoutSession(
          dateString: today,
          splitName: split,
          exercises: initialExercises,
        );
        widget.repository.workoutHistory.add(_currentSession);
      }
      _saveCurrentSession();
    });
    _migrateExerciseAssets();
  }

  // Rest Timer Helper Methods (with Background & Outside-App Reliability)
  void _startLocalTicker() {
    _restTimer?.cancel();
    _restTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (widget.repository.isGymRestRunning) {
        final rem = widget.repository.gymRestRemainingSeconds;
        setState(() {
          _timerSecondsRemaining = rem;
          _isTimerRunning = true;
        });
        if (rem <= 0) {
          timer.cancel();
          setState(() {
            _timerSecondsRemaining = 0;
            _isTimerRunning = false;
          });
          _playBeepSound();
        }
      } else {
        timer.cancel();
        setState(() {
          _timerSecondsRemaining = 0;
          _isTimerRunning = false;
        });
      }
    });
  }

  void _startTimer(int seconds) {
    _restTimer?.cancel();
    _timerAudioPlayer.stop();
    setState(() {
      _initialTimerSeconds = seconds;
      _timerSecondsRemaining = seconds;
      _isTimerRunning = true;
    });

    widget.repository.startGymRestTimer(seconds);
    _startLocalTicker();
  }

  void _pauseOrResumeTimer() {
    if (_isTimerRunning) {
      _restTimer?.cancel();
      widget.repository.cancelGymRestTimer();
      setState(() => _isTimerRunning = false);
    } else if (_timerSecondsRemaining > 0) {
      widget.repository.startGymRestTimer(_timerSecondsRemaining);
      setState(() => _isTimerRunning = true);
      _startLocalTicker();
    }
  }

  void _resetTimer() {
    _restTimer?.cancel();
    _timerAudioPlayer.stop();
    widget.repository.cancelGymRestTimer();
    setState(() {
      _timerSecondsRemaining = 0;
      _isTimerRunning = false;
    });
  }

  Future<void> _playBeepSound() async {
    widget.repository.clearGymRestTimer();
    try {
      await _timerAudioPlayer.stop();
      await _timerAudioPlayer.setReleaseMode(ReleaseMode.loop);
      await _timerAudioPlayer.play(AssetSource('sounds/timer_beep.wav'));
    } catch (_) {}

    if (!mounted) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1E0C0C),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: AppColors.calmRed, width: 2),
          ),
          title: Row(
            children: [
              Icon(Icons.timer_off, color: AppColors.calmRed, size: 28),
              SizedBox(width: 10),
              Text(
                'REST OVER! 🔥',
                style: AppTypography.displayBold(size: 20, color: AppColors.calmRed),
              ),
            ],
          ),
          content: Text(
            'BEEP BEEP BEEP! Time to attack your next set with maximum intensity!',
            style: AppTypography.body(size: 14, color: Colors.white),
          ),
          actions: [
            ElevatedButton(
              onPressed: () {
                _timerAudioPlayer.stop();
                widget.repository.cancelGymRestTimer();
                Navigator.pop(ctx);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: const Text('STOP ALARM & LOCK IN', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  // ─── Workout History Modal ───────────────────────────────────────────────────
  void _showWorkoutHistoryModal(BuildContext context) {
    final history = widget.repository.workoutHistory.reversed
        .where((s) => s.exercises.any((e) => e.sets.isNotEmpty))
        .toList();

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF141418),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.75,
          minChildSize: 0.4,
          maxChildSize: 0.95,
          expand: false,
          builder: (_, scrollCtrl) {
            return Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.history, color: AppColors.physical, size: 24),
                          const SizedBox(width: 8),
                          Text(
                            'WORKOUT HISTORY',
                            style: AppTypography.mono(size: 16, color: AppColors.physical)
                                .copyWith(fontWeight: FontWeight.bold, letterSpacing: 1.0),
                          ),
                        ],
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.white70),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Logged past workout sessions, exercises, sets, and exportable cards.',
                    style: AppTypography.body(size: 12, color: AppColors.textMuted),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: history.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.fitness_center_outlined, color: Colors.white24, size: 48),
                                const SizedBox(height: 12),
                                Text(
                                  'No Workout History Yet',
                                  style: AppTypography.title(size: 16, color: Colors.white70),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Complete and finish your workout to log sessions here.',
                                  style: AppTypography.body(size: 13, color: AppColors.textMuted),
                                ),
                              ],
                            ),
                          )
                        : ListView.builder(
                            controller: scrollCtrl,
                            itemCount: history.length,
                            itemBuilder: (context, index) {
                              final session = history[index];
                              final totalSets = session.exercises.fold<int>(0, (sum, e) => sum + e.sets.length);
                              final totalReps = session.exercises.fold<int>(
                                0,
                                (sum, e) => sum + e.sets.fold<int>(0, (s2, set) => s2 + set.reps),
                              );
                              final exercisesWithSets = session.exercises.where((e) => e.sets.isNotEmpty).toList();

                              return Container(
                                margin: const EdgeInsets.only(bottom: 14),
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: session.isCompleted
                                        ? AppColors.physical.withValues(alpha: 0.35)
                                        : AppColors.surfaceElevated,
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Wrap(
                                      alignment: WrapAlignment.spaceBetween,
                                      crossAxisAlignment: WrapCrossAlignment.center,
                                      spacing: 8,
                                      runSpacing: 8,
                                      children: [
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                              decoration: BoxDecoration(
                                                color: AppColors.physical.withValues(alpha: 0.2),
                                                borderRadius: BorderRadius.circular(6),
                                              ),
                                              child: Text(
                                                session.splitName.toUpperCase(),
                                                style: AppTypography.mono(size: 11, color: AppColors.physical)
                                                    .copyWith(fontWeight: FontWeight.bold),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              session.dateString,
                                              style: AppTypography.mono(size: 12, color: Colors.white70),
                                            ),
                                          ],
                                        ),
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            InkWell(
                                              onTap: () {
                                                Navigator.pop(ctx);
                                                _showEditWorkoutSessionModal(session);
                                              },
                                              borderRadius: BorderRadius.circular(6),
                                              child: Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                                                decoration: BoxDecoration(
                                                  color: AppColors.physical.withValues(alpha: 0.15),
                                                  borderRadius: BorderRadius.circular(6),
                                                ),
                                                child: Row(
                                                  mainAxisSize: MainAxisSize.min,
                                                  children: [
                                                    Icon(Icons.edit, size: 12, color: AppColors.physical),
                                                    const SizedBox(width: 4),
                                                    Text('Edit', style: AppTypography.mono(size: 10, color: AppColors.physical).copyWith(fontWeight: FontWeight.bold)),
                                                  ],
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            InkWell(
                                              onTap: () => _confirmDeleteWorkoutSession(session, ctx),
                                              borderRadius: BorderRadius.circular(6),
                                              child: Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                                                decoration: BoxDecoration(
                                                  color: Colors.redAccent.withValues(alpha: 0.15),
                                                  borderRadius: BorderRadius.circular(6),
                                                ),
                                                child: const Icon(Icons.delete_outline, size: 14, color: Colors.redAccent),
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            ElevatedButton.icon(
                                              onPressed: () => _showExportWorkoutModal(session),
                                              icon: const Icon(Icons.share, size: 12, color: Colors.black),
                                              label: const Text(
                                                'Export',
                                                style: TextStyle(color: Colors.black, fontSize: 10, fontWeight: FontWeight.w800),
                                              ),
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor: Colors.white,
                                                foregroundColor: Colors.black,
                                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                                minimumSize: const Size(0, 28),
                                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    Wrap(
                                      spacing: 12,
                                      runSpacing: 4,
                                      children: [
                                        Text(
                                          '${exercisesWithSets.length} Exercises',
                                          style: AppTypography.body(size: 12, color: AppColors.physical).copyWith(fontWeight: FontWeight.bold),
                                        ),
                                        Text(
                                          '• $totalSets Sets',
                                          style: AppTypography.body(size: 12, color: AppColors.textMuted),
                                        ),
                                        Text(
                                          '• $totalReps Reps',
                                          style: AppTypography.body(size: 12, color: AppColors.physical),
                                        ),
                                      ],
                                    ),
                                    if (exercisesWithSets.isNotEmpty) ...[
                                      const SizedBox(height: 8),
                                      Wrap(
                                        spacing: 6,
                                        runSpacing: 4,
                                        children: exercisesWithSets.take(4).map((ex) {
                                          return Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: AppColors.surfaceElevated,
                                              borderRadius: BorderRadius.circular(4),
                                            ),
                                            child: Text(
                                              '${ex.name} (${ex.sets.length} sets)',
                                              style: AppTypography.mono(size: 10, color: Colors.white60),
                                            ),
                                          );
                                        }).toList(),
                                      ),
                                    ],
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // ─── Delete Workout Session Confirmation ───────────────────────────────────
  void _confirmDeleteWorkoutSession(WorkoutSession session, BuildContext parentCtx) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Workout Session?', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        content: Text(
          'Are you sure you want to delete the "${session.splitName}" session from ${session.dateString}?\nThis will remove all logged sets and data for this session.',
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('CANCEL', style: TextStyle(color: AppColors.textMuted)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pop(parentCtx);
              setState(() {
                widget.repository.deleteWorkoutSession(session);
                if (session.id == _currentSession.id ||
                    (session.dateString == _currentSession.dateString && session.splitName == _currentSession.splitName)) {
                  _loadOrCreateSession();
                }
              });
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('🗑️ Deleted workout session: ${session.splitName} (${session.dateString})'),
                  backgroundColor: const Color(0xFF2C1616),
                  duration: const Duration(seconds: 2),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
            ),
            child: const Text('DELETE'),
          ),
        ],
      ),
    );
  }

  // ─── Edit Workout Session Modal ───────────────────────────────────────────
  void _showEditWorkoutSessionModal(WorkoutSession session) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceElevated,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (bottomCtx) {
        return StatefulBuilder(
          builder: (modalContext, setModalState) {
            final exercisesWithSets = session.exercises.where((e) => e.sets.isNotEmpty).toList();
            final allExercises = session.exercises;

            return DraggableScrollableSheet(
              initialChildSize: 0.85,
              minChildSize: 0.5,
              maxChildSize: 0.95,
              expand: false,
              builder: (_, scrollController) {
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: Colors.white24,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: AppColors.physical.withValues(alpha: 0.2),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      session.splitName.toUpperCase(),
                                      style: AppTypography.mono(size: 11, color: AppColors.physical)
                                          .copyWith(fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    session.dateString,
                                    style: AppTypography.mono(size: 12, color: Colors.white70),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'EDIT WORKOUT DATA',
                                style: AppTypography.title(size: 16, color: Colors.white),
                              ),
                            ],
                          ),
                          ElevatedButton.icon(
                            onPressed: () {
                              widget.repository.updateWorkoutSession(session);
                              if (session.id == _currentSession.id ||
                                  (session.dateString == _currentSession.dateString && session.splitName == _currentSession.splitName)) {
                                _currentSession = session;
                              }
                              setState(() {});
                              Navigator.pop(bottomCtx);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('✅ Workout session changes saved!'),
                                  duration: Duration(seconds: 2),
                                ),
                              );
                            },
                            icon: const Icon(Icons.check, size: 14, color: Colors.black),
                            label: const Text('Save', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.physical,
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              minimumSize: const Size(0, 32),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Divider(color: Colors.white12),
                      const SizedBox(height: 8),
                      Expanded(
                        child: allExercises.isEmpty
                            ? Center(
                                child: Text(
                                  'No exercises in this session',
                                  style: AppTypography.body(size: 14, color: AppColors.textMuted),
                                ),
                              )
                            : ListView.builder(
                                controller: scrollController,
                                itemCount: allExercises.length,
                                itemBuilder: (context, exIdx) {
                                  final ex = allExercises[exIdx];
                                  return Container(
                                    margin: const EdgeInsets.only(bottom: 14),
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      color: AppColors.surface,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: ex.sets.isNotEmpty
                                            ? AppColors.physical.withValues(alpha: 0.3)
                                            : Colors.white12,
                                      ),
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    ex.name,
                                                    style: AppTypography.title(size: 14, color: Colors.white),
                                                  ),
                                                  Text(
                                                    '${ex.category} • Target ${ex.targetSets} sets × ${ex.targetMinReps}-${ex.targetMaxReps} reps',
                                                    style: AppTypography.mono(size: 10, color: AppColors.textMuted),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            InkWell(
                                              onTap: () {
                                                setModalState(() {
                                                  final prevWeight = ex.sets.isNotEmpty ? ex.sets.last.weight : 20.0;
                                                  final prevReps = ex.sets.isNotEmpty ? ex.sets.last.reps : 10;
                                                  ex.sets.add(SetLog(reps: prevReps, weight: prevWeight));
                                                  ex.isCompletedForSession = true;
                                                });
                                              },
                                              borderRadius: BorderRadius.circular(6),
                                              child: Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                                decoration: BoxDecoration(
                                                  color: AppColors.physical.withValues(alpha: 0.15),
                                                  borderRadius: BorderRadius.circular(6),
                                                ),
                                                child: Row(
                                                  mainAxisSize: MainAxisSize.min,
                                                  children: [
                                                    Icon(Icons.add, size: 12, color: AppColors.physical),
                                                    const SizedBox(width: 4),
                                                    Text(
                                                      'Add Set',
                                                      style: AppTypography.mono(size: 10, color: AppColors.physical)
                                                          .copyWith(fontWeight: FontWeight.bold),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        if (ex.sets.isNotEmpty) ...[
                                          const SizedBox(height: 10),
                                          ...ex.sets.asMap().entries.map((entry) {
                                            final setIndex = entry.key;
                                            final s = entry.value;
                                            return Container(
                                              margin: const EdgeInsets.only(bottom: 6),
                                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                              decoration: BoxDecoration(
                                                color: AppColors.surfaceElevated,
                                                borderRadius: BorderRadius.circular(8),
                                              ),
                                              child: Row(
                                                children: [
                                                  Container(
                                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                    decoration: BoxDecoration(
                                                      color: Colors.white10,
                                                      borderRadius: BorderRadius.circular(4),
                                                    ),
                                                    child: Text(
                                                      'SET ${setIndex + 1}',
                                                      style: AppTypography.mono(size: 9, color: Colors.white70)
                                                          .copyWith(fontWeight: FontWeight.bold),
                                                    ),
                                                  ),
                                                  const SizedBox(width: 10),
                                                  Text(
                                                    '${s.weight.toStringAsFixed(1)} kg',
                                                    style: AppTypography.mono(size: 12, color: AppColors.physical)
                                                        .copyWith(fontWeight: FontWeight.bold),
                                                  ),
                                                  Text(' × ', style: AppTypography.mono(size: 12, color: Colors.white54)),
                                                  Text(
                                                    '${s.reps} reps',
                                                    style: AppTypography.mono(size: 12, color: Colors.white)
                                                        .copyWith(fontWeight: FontWeight.bold),
                                                  ),
                                                  const Spacer(),
                                                  InkWell(
                                                    onTap: () {
                                                      _showInlineEditSetDialog(
                                                        ex,
                                                        setIndex,
                                                        onUpdated: () => setModalState(() {}),
                                                      );
                                                    },
                                                    borderRadius: BorderRadius.circular(4),
                                                    child: Padding(
                                                      padding: const EdgeInsets.all(4),
                                                      child: Icon(Icons.edit, size: 14, color: AppColors.physical),
                                                    ),
                                                  ),
                                                  const SizedBox(width: 6),
                                                  InkWell(
                                                    onTap: () {
                                                      setModalState(() {
                                                        ex.sets.removeAt(setIndex);
                                                        if (ex.sets.isEmpty) {
                                                          ex.isCompletedForSession = false;
                                                        }
                                                      });
                                                    },
                                                    borderRadius: BorderRadius.circular(4),
                                                    child: const Padding(
                                                      padding: EdgeInsets.all(4),
                                                      child: Icon(Icons.delete_outline, size: 14, color: Colors.redAccent),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            );
                                          }).toList(),
                                        ] else ...[
                                          const SizedBox(height: 6),
                                          Text(
                                            'No sets recorded yet',
                                            style: AppTypography.mono(size: 10, color: AppColors.textMuted),
                                          ),
                                        ],
                                      ],
                                    ),
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  void _showInlineEditSetDialog(ExerciseLog log, int setIndex, {required VoidCallback onUpdated}) {
    if (setIndex < 0 || setIndex >= log.sets.length) return;
    final set = log.sets[setIndex];
    double weight = set.weight;
    int reps = set.reps;

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              backgroundColor: AppColors.surface,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: Row(
                children: [
                  const Icon(Icons.edit, color: AppColors.physical, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Edit Set ${setIndex + 1}: ${log.name}',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                  ),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Weight (kg):', style: TextStyle(color: Colors.white70)),
                      Text('${weight.toStringAsFixed(1)} kg', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  Slider(
                    value: weight.clamp(0.0, 250.0),
                    min: 0,
                    max: 250,
                    divisions: 100,
                    activeColor: AppColors.physical,
                    onChanged: (val) => setDialogState(() => weight = (val * 2).round() / 2),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildQuickAdjustButton('-5kg', () => setDialogState(() => weight = (weight - 5).clamp(0.0, 250.0))),
                      const SizedBox(width: 6),
                      _buildQuickAdjustButton('-1kg', () => setDialogState(() => weight = (weight - 1).clamp(0.0, 250.0))),
                      const SizedBox(width: 6),
                      _buildQuickAdjustButton('+1kg', () => setDialogState(() => weight = (weight + 1).clamp(0.0, 250.0))),
                      const SizedBox(width: 6),
                      _buildQuickAdjustButton('+5kg', () => setDialogState(() => weight = (weight + 5).clamp(0.0, 250.0))),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Reps:', style: TextStyle(color: Colors.white70)),
                      Text('$reps reps', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  Slider(
                    value: reps.toDouble().clamp(1.0, 50.0),
                    min: 1,
                    max: 50,
                    divisions: 49,
                    activeColor: AppColors.physical,
                    onChanged: (val) => setDialogState(() => reps = val.toInt()),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildQuickAdjustButton('-5', () => setDialogState(() => reps = (reps - 5).clamp(1, 50))),
                      const SizedBox(width: 6),
                      _buildQuickAdjustButton('-1', () => setDialogState(() => reps = (reps - 1).clamp(1, 50))),
                      const SizedBox(width: 6),
                      _buildQuickAdjustButton('+1', () => setDialogState(() => reps = (reps + 1).clamp(1, 50))),
                      const SizedBox(width: 6),
                      _buildQuickAdjustButton('+5', () => setDialogState(() => reps = (reps + 5).clamp(1, 50))),
                    ],
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('CANCEL', style: TextStyle(color: AppColors.textMuted)),
                ),
                ElevatedButton(
                  onPressed: () {
                    set.weight = weight;
                    set.reps = reps;
                    onUpdated();
                    Navigator.pop(ctx);
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.physical, foregroundColor: Colors.black),
                  child: const Text('SAVE'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // ─── Finish Current Workout Session ─────────────────────────────────────────
  void _finishAndExportCurrentWorkout() {
    final exercisesWithSets = _currentSession.exercises.where((e) => e.sets.isNotEmpty).toList();
    if (exercisesWithSets.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('⚠️ Please log at least one completed set before finishing your session!'),
          backgroundColor: Color(0xFF2C1616),
          duration: Duration(milliseconds: 2500),
        ),
      );
      return;
    }

    setState(() {
      for (final ex in _currentSession.exercises) {
        if (ex.sets.isNotEmpty) {
          ex.isCompletedForSession = true;
        }
      }
      widget.repository.todayLog.physicalCheckIn = true;
      final existingIndex = widget.repository.workoutHistory.indexWhere(
        (s) => s.dateString == _currentSession.dateString && s.splitName == _currentSession.splitName,
      );
      if (existingIndex == -1) {
        widget.repository.workoutHistory.add(_currentSession);
      } else {
        widget.repository.workoutHistory[existingIndex] = _currentSession;
      }
      widget.repository.saveAll();
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('🎉 Workout Completed and Saved to History!'),
        duration: Duration(milliseconds: 2000),
      ),
    );

    _showExportWorkoutModal(_currentSession);
  }

  // ─── Shareable Workout Image Card Export ─────────────────────────────────────
  void _showExportWorkoutModal(WorkoutSession session) {
    final GlobalKey boundaryKey = GlobalKey();
    bool isExporting = false;

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF101014),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final userName = widget.repository.profile.name.trim().isNotEmpty
                ? widget.repository.profile.name.trim()
                : 'XLOCK Athlete';
            final doneExercises = session.exercises.where((e) => e.sets.isNotEmpty).toList();
            final totalSets = doneExercises.fold<int>(0, (sum, e) => sum + e.sets.length);
            final totalReps = doneExercises.fold<int>(
              0,
              (sum, e) => sum + e.sets.fold<int>(0, (s2, set) => s2 + set.reps),
            );
            final totalVolumeKg = doneExercises.fold<double>(
              0.0,
              (sum, e) => sum + e.sets.fold<double>(0.0, (s2, set) => s2 + (set.reps * set.weight)),
            );

            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'SHARE WORKOUT CARD',
                        style: AppTypography.mono(size: 14, color: AppColors.physical)
                            .copyWith(fontWeight: FontWeight.bold, letterSpacing: 1.0),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.white70),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // The Shareable Card wrapped in RepaintBoundary
                  RepaintBoundary(
                    key: boundaryKey,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0C0C10),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.physical.withValues(alpha: 0.5), width: 1.5),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.physical.withValues(alpha: 0.1),
                            blurRadius: 24,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Header Tag
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(6),
                                    decoration: BoxDecoration(
                                      color: AppColors.physical,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Icon(Icons.fitness_center, size: 16, color: Colors.black),
                                  ),
                                  const SizedBox(width: 8),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'XLOCK ARENA',
                                        style: AppTypography.mono(size: 12, color: Colors.white)
                                            .copyWith(fontWeight: FontWeight.bold, letterSpacing: 1.2),
                                      ),
                                      Text(
                                        'DISCIPLINE OVER MOTIVATION',
                                        style: AppTypography.mono(size: 8, color: AppColors.physical)
                                            .copyWith(fontWeight: FontWeight.w600, letterSpacing: 0.8),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              Text(
                                session.dateString,
                                style: AppTypography.mono(size: 11, color: Colors.white60),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          // Split Name & Athlete
                          Text(
                            '${session.splitName.toUpperCase()} SESSION',
                            style: AppTypography.displayBold(size: 22, color: Colors.white),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Athlete: $userName',
                            style: AppTypography.body(size: 13, color: AppColors.physical),
                          ),
                          const SizedBox(height: 16),
                          // Stat Row
                          Container(
                            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                            decoration: BoxDecoration(
                              color: const Color(0xFF14141A),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.white10),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: [
                                Column(
                                  children: [
                                    Text('EXERCISES', style: AppTypography.mono(size: 9, color: AppColors.textMuted)),
                                    const SizedBox(height: 2),
                                    Text('${doneExercises.length}', style: AppTypography.mono(size: 14, color: Colors.white).copyWith(fontWeight: FontWeight.bold)),
                                  ],
                                ),
                                Container(width: 1, height: 24, color: Colors.white12),
                                Column(
                                  children: [
                                    Text('SETS', style: AppTypography.mono(size: 9, color: AppColors.textMuted)),
                                    const SizedBox(height: 2),
                                    Text('$totalSets', style: AppTypography.mono(size: 14, color: Colors.white).copyWith(fontWeight: FontWeight.bold)),
                                  ],
                                ),
                                Container(width: 1, height: 24, color: Colors.white12),
                                Column(
                                  children: [
                                    Text('REPS', style: AppTypography.mono(size: 9, color: AppColors.textMuted)),
                                    const SizedBox(height: 2),
                                    Text('$totalReps', style: AppTypography.mono(size: 14, color: Colors.white).copyWith(fontWeight: FontWeight.bold)),
                                  ],
                                ),
                                if (totalVolumeKg > 0) ...[
                                  Container(width: 1, height: 24, color: Colors.white12),
                                  Column(
                                    children: [
                                      Text('VOLUME', style: AppTypography.mono(size: 9, color: AppColors.textMuted)),
                                      const SizedBox(height: 2),
                                      Text('${totalVolumeKg.toStringAsFixed(0)}kg', style: AppTypography.mono(size: 14, color: AppColors.physical).copyWith(fontWeight: FontWeight.bold)),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          // Exercise breakdown - strictly done exercises only
                          if (doneExercises.isEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Text('No completed sets logged for this session.', style: AppTypography.mono(size: 11, color: Colors.white60)),
                            )
                          else
                            ...doneExercises.map((ex) {
                              final setsStr = ex.sets.map((s) => '${s.reps} reps${s.weight > 0 ? " @ ${s.weight.toStringAsFixed(1)}kg" : ""}').join(' • ');
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Flexible(
                                          child: Text(
                                            ex.name,
                                            style: AppTypography.title(size: 13, color: Colors.white),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        Text(
                                          '${ex.sets.length} sets',
                                          style: AppTypography.mono(size: 11, color: AppColors.physical),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      setsStr,
                                      style: AppTypography.mono(size: 10, color: Colors.white60),
                                    ),
                                  ],
                                ),
                              );
                            }),
                          const SizedBox(height: 12),
                          Center(
                            child: Text(
                              '#XLOCK #ArenaAgent #LockIn',
                              style: AppTypography.mono(size: 10, color: Colors.white38),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  // Action Buttons
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: isExporting
                          ? null
                          : () async {
                              setModalState(() => isExporting = true);
                              await _shareWorkoutCardPng(boundaryKey, session);
                              if (mounted) setModalState(() => isExporting = false);
                            },
                      icon: isExporting
                          ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black))
                          : const Icon(Icons.share, color: Colors.black),
                      label: Text(
                        isExporting ? 'GENERATING IMAGE...' : 'EXPORT & SHARE IMAGE',
                        style: AppTypography.title(size: 14, color: Colors.black).copyWith(fontWeight: FontWeight.bold),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }





  Future<void> _shareWorkoutCardPng(GlobalKey boundaryKey, WorkoutSession session) async {
    try {
      // Ensure Flutter layout & rasterization complete cleanly
      await Future.delayed(const Duration(milliseconds: 300));
      var boundary = boundaryKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) {
        await Future.delayed(const Duration(milliseconds: 300));
        boundary = boundaryKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      }
      if (boundary == null) {
        throw Exception("Card preview is still rendering. Please tap again in a moment.");
      }

      final ui.Image image = await boundary.toImage(pixelRatio: 2.5);
      final ByteData? byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) {
        throw Exception("Failed to render card image buffer.");
      }
      final Uint8List pngBytes = byteData.buffer.asUint8List();

      final tempDir = await getTemporaryDirectory();
      final safeSplit = session.splitName.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '_');
      final fileName = 'xlock_workout_${safeSplit}_${DateTime.now().millisecondsSinceEpoch}.png';
      final file = File('${tempDir.path}/$fileName');
      await file.writeAsBytes(pngBytes, flush: true);

      final xFile = XFile(file.path, mimeType: 'image/png', name: fileName);
      final box = boundaryKey.currentContext?.findRenderObject() as RenderBox?;
      final originRect = box != null ? (box.localToGlobal(Offset.zero) & box.size) : null;

      final shareResult = await Share.shareXFiles(
        [xFile],
        text: 'Crushed my ${session.splitName} workout on XLOCK ARENA! 🔥 #XLOCK #DisciplineOverMotivation',
        sharePositionOrigin: originRect,
      );

      debugPrint('Share result: ${shareResult.status}');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Workout card exported & share opened!'),
            duration: Duration(milliseconds: 2000),
          ),
        );
      }
    } catch (e) {
      debugPrint('Export error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not export workout card: $e'),
            backgroundColor: const Color(0xFF4A1212),
          ),
        );
      }
    }
  }

  void _addSet(ExerciseLog log) {
    showDialog(
      context: context,
      builder: (ctx) {
        double weight = log.sets.isNotEmpty ? log.sets.last.weight : 0.0;
        int reps = log.sets.isNotEmpty ? log.sets.last.reps : log.targetMinReps;

        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            final nextWeight = log.sets.isNotEmpty
                ? ProgressiveOverloadEngine.calculateNextSetLoad(
                    currentWeight: weight,
                    repsAchieved: reps,
                    targetMin: log.targetMinReps,
                    targetMax: log.targetMaxReps,
                    increment: log.incrementWeight,
                  )
                : weight;

            return AlertDialog(
              backgroundColor: AppColors.surface,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: Text('Log Set: ${log.name}', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Weight (kg):', style: TextStyle(color: Colors.white70)),
                      Text(weight.toStringAsFixed(1), style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  Slider(
                    value: weight,
                    min: 0,
                    max: 200,
                    divisions: 80,
                    activeColor: AppColors.physical,
                    onChanged: (val) => setDialogState(() => weight = val),
                  ),
                  SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Reps:', style: TextStyle(color: Colors.white70)),
                      Text('$reps', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  Slider(
                    value: reps.toDouble(),
                    min: 0,
                    max: 30,
                    divisions: 30,
                    activeColor: AppColors.physical,
                    onChanged: (val) => setDialogState(() => reps = val.toInt()),
                  ),
                  if (log.sets.isNotEmpty)
                    Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Text(
                        'Suggested next: ${nextWeight.toStringAsFixed(1)}kg',
                        style: AppTypography.mono(size: 11, color: AppColors.physical),
                      ),
                    ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text('CANCEL', style: TextStyle(color: AppColors.textMuted)),
                ),
                ElevatedButton(
                  onPressed: () {
                    setState(() {
                      log.sets.add(SetLog(reps: reps, weight: weight));
                      widget.repository.todayLog.physicalCheckIn = true;
                      widget.repository.todayLog.dumbbellReps += reps;
                      widget.repository.todayLog.dumbbellSets += 1;
                      _saveCurrentSession();
                    });
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Set Logged! Starting 60s Rest Timer...'),
                        duration: Duration(milliseconds: 1800),
                      ),
                    );
                    _startTimer(60);
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.physical, foregroundColor: Colors.black),
                  child: Text('LOG IT'),
                ),
              ],
            );
          },
        );
      },
    );
  }





  void _showEditSetDialog(ExerciseLog log, int setIndex) {
    if (setIndex < 0 || setIndex >= log.sets.length) return;
    final set = log.sets[setIndex];
    double weight = set.weight;
    int reps = set.reps;

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              backgroundColor: AppColors.surface,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: Row(
                children: [
                  const Icon(Icons.edit, color: AppColors.physical, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Edit Set ${setIndex + 1}: ${log.name}',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                  ),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Weight (kg):', style: TextStyle(color: Colors.white70)),
                      Text('${weight.toStringAsFixed(1)} kg', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  Slider(
                    value: weight.clamp(0.0, 250.0),
                    min: 0,
                    max: 250,
                    divisions: 100,
                    activeColor: AppColors.physical,
                    onChanged: (val) => setDialogState(() => weight = (val * 2).round() / 2),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildQuickAdjustButton('-5kg', () => setDialogState(() => weight = (weight - 5).clamp(0.0, 250.0))),
                      const SizedBox(width: 6),
                      _buildQuickAdjustButton('-1kg', () => setDialogState(() => weight = (weight - 1).clamp(0.0, 250.0))),
                      const SizedBox(width: 6),
                      _buildQuickAdjustButton('+1kg', () => setDialogState(() => weight = (weight + 1).clamp(0.0, 250.0))),
                      const SizedBox(width: 6),
                      _buildQuickAdjustButton('+5kg', () => setDialogState(() => weight = (weight + 5).clamp(0.0, 250.0))),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Reps:', style: TextStyle(color: Colors.white70)),
                      Text('$reps reps', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  Slider(
                    value: reps.toDouble().clamp(1.0, 50.0),
                    min: 1,
                    max: 50,
                    divisions: 49,
                    activeColor: AppColors.physical,
                    onChanged: (val) => setDialogState(() => reps = val.toInt()),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildQuickAdjustButton('-5', () => setDialogState(() => reps = (reps - 5).clamp(1, 50))),
                      const SizedBox(width: 6),
                      _buildQuickAdjustButton('-1', () => setDialogState(() => reps = (reps - 1).clamp(1, 50))),
                      const SizedBox(width: 6),
                      _buildQuickAdjustButton('+1', () => setDialogState(() => reps = (reps + 1).clamp(1, 50))),
                      const SizedBox(width: 6),
                      _buildQuickAdjustButton('+5', () => setDialogState(() => reps = (reps + 5).clamp(1, 50))),
                    ],
                  ),
                ],
              ),
              actions: [
                Row(
                  children: [
                    TextButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _confirmDeleteSet(log, setIndex);
                      },
                      icon: const Icon(Icons.delete_outline, size: 16, color: Colors.redAccent),
                      label: const Text('DELETE', style: TextStyle(color: Colors.redAccent, fontSize: 12)),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('CANCEL', style: TextStyle(color: AppColors.textMuted)),
                    ),
                    ElevatedButton(
                      onPressed: () {
                        final oldReps = set.reps;
                        final repDiff = reps - oldReps;
                        setState(() {
                          set.weight = weight;
                          set.reps = reps;
                          widget.repository.todayLog.dumbbellReps = (widget.repository.todayLog.dumbbellReps + repDiff).clamp(0, 999999);
                          _saveCurrentSession();
                        });
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('✅ Set ${setIndex + 1} updated to ${weight.toStringAsFixed(1)}kg × $reps reps'),
                            duration: const Duration(milliseconds: 1800),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.physical, foregroundColor: Colors.black),
                      child: const Text('SAVE'),
                    ),
                  ],
                ),
              ],
            );
          },
        );
      },
    );
  }





  Widget _buildQuickAdjustButton(String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: AppColors.surfaceElevated),
        ),
        child: Text(label, style: AppTypography.mono(size: 11, color: AppColors.textPrimary)),
      ),
    );
  }

  void _confirmDeleteSet(ExerciseLog log, int setIndex) {
    if (setIndex < 0 || setIndex >= log.sets.length) return;
    final set = log.sets[setIndex];
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text('Delete Set ${setIndex + 1}?', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        content: Text('Are you sure you want to remove Set ${setIndex + 1} (${set.weight}kg × ${set.reps} reps)?', style: const TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('CANCEL', style: TextStyle(color: AppColors.textMuted)),
          ),
          ElevatedButton(
            onPressed: () {
              setState(() {
                widget.repository.todayLog.dumbbellReps = (widget.repository.todayLog.dumbbellReps - set.reps).clamp(0, 999999);
                widget.repository.todayLog.dumbbellSets = (widget.repository.todayLog.dumbbellSets - 1).clamp(0, 999999);
                log.sets.removeAt(setIndex);
                if (log.sets.isEmpty) {
                  log.isCompletedForSession = false;
                }
                _saveCurrentSession();
              });
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('🗑️ Removed Set ${setIndex + 1} from ${log.name}'),
                  duration: const Duration(milliseconds: 1800),
                ),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, foregroundColor: Colors.white),
            child: const Text('DELETE'),
          ),
        ],
      ),
    );
  }

  Widget _buildCircularRestTimer() {
    final double progress = _initialTimerSeconds > 0
        ? (_timerSecondsRemaining / _initialTimerSeconds).clamp(0.0, 1.0)
        : 0.0;

    return Container(
      margin: EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      padding: EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _isTimerRunning ? AppColors.physical : AppColors.surfaceElevated,
          width: _isTimerRunning ? 1.8 : 1.0,
        ),
        boxShadow: _isTimerRunning
            ? [
                BoxShadow(
                  color: AppColors.physical.withOpacity(0.25),
                  blurRadius: 12,
                  spreadRadius: 2,
                )
              ]
            : [],
      ),
      child: Row(
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 62,
                height: 62,
                child: CircularProgressIndicator(
                  value: _isTimerRunning ? progress : 1.0,
                  backgroundColor: AppColors.surfaceElevated,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    _isTimerRunning ? AppColors.physical : AppColors.textMuted.withOpacity(0.3),
                  ),
                  strokeWidth: 5,
                ),
              ),
              Text(
                _timerSecondsRemaining > 0
                    ? '${(_timerSecondsRemaining ~/ 60).toString().padLeft(2, '0')}:${(_timerSecondsRemaining % 60).toString().padLeft(2, '0')}'
                    : 'REST',
                style: AppTypography.mono(size: 11, color: _isTimerRunning ? AppColors.physical : AppColors.textMuted).copyWith(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'REST TIMER',
                      style: AppTypography.mono(size: 11, color: _isTimerRunning ? AppColors.physical : AppColors.textMuted).copyWith(fontWeight: FontWeight.bold, letterSpacing: 1.0),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          padding: EdgeInsets.all(4),
                          constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                          icon: Icon(
                            _isTimerRunning ? Icons.pause_circle_filled : Icons.play_circle_fill,
                            color: AppColors.physical,
                            size: 28,
                          ),
                          onPressed: _pauseOrResumeTimer,
                          tooltip: _isTimerRunning ? 'Pause' : 'Start',
                        ),
                        SizedBox(width: 8),
                        IconButton(
                          padding: EdgeInsets.all(4),
                          constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                          icon: Icon(Icons.refresh, color: AppColors.textMuted, size: 24),
                          onPressed: _resetTimer,
                          tooltip: 'Reset',
                        ),
                      ],
                    ),
                  ],
                ),
                SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildPresetTimerChip(label: '30s', seconds: 30),
                      SizedBox(width: 6),
                      _buildPresetTimerChip(label: '1m', seconds: 60),
                      SizedBox(width: 6),
                      _buildPresetTimerChip(label: '2m', seconds: 120),
                      SizedBox(width: 6),
                      _buildPresetTimerChip(label: '3m', seconds: 180),
                      SizedBox(width: 6),
                      _buildPresetTimerChip(label: '5m', seconds: 300),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final availableSplits = _selectedGender == 'Female' ? WorkoutSplitData.femaleSplits : WorkoutSplitData.maleSplits;
    final customRoutineNames = widget.repository.customWorkoutRoutines
        .map((r) => r['name'] as String? ?? 'Custom Routine')
        .toList();

    // Unique combined list of all splits
    final List<String> allSplitNames = [];
    for (final s in [...availableSplits, ...customRoutineNames]) {
      if (!allSplitNames.contains(s)) allSplitNames.add(s);
    }

    // Pinned splits always appear first!
    final sortedSplits = [
      ...allSplitNames.where((s) => widget.repository.isWorkoutSplitPinned(s)),
      ...allSplitNames.where((s) => !widget.repository.isWorkoutSplitPinned(s)),
    ];

    final int completedCount = _currentSession.exercises.where((e) => e.isCompletedForSession).length;
    final int totalCount = _currentSession.exercises.length;

    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, result) {
        _saveCurrentSession();
      },
      child: Scaffold(
        backgroundColor: AppColors.bg,
        body: SafeArea(
          child: Column(
            children: [
              // Top App Bar with Dedicated History & Search Controls
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back_ios_new, color: AppColors.textPrimary, size: 20),
                      onPressed: () {
                        _saveCurrentSession();
                        Navigator.of(context).pop();
                      },
                      tooltip: 'Back',
                    ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('ARENA WORKOUT', style: AppTypography.title(size: 16).copyWith(letterSpacing: 1.2, fontWeight: FontWeight.w800)),
                        Text('Gym Training & Sets', style: AppTypography.mono(size: 11, color: AppColors.textMuted)),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.search, color: AppColors.textPrimary, size: 22),
                    tooltip: 'Search Exercises',
                    onPressed: _showExerciseLibraryModal,
                  ),
                  const SizedBox(width: 6),
                  ElevatedButton.icon(
                    onPressed: () => _showWorkoutHistoryModal(context),
                    icon: const Icon(Icons.history, size: 16, color: Colors.black),
                    label: const Text('HISTORY', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Colors.black)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      minimumSize: const Size(0, 36),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                    ),
                  ),
                ],
              ),
            ),

            // Gender & Goal Profile Filter Header (Responsive)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.surfaceElevated),
              ),
              child: Row(
                children: [
                  Icon(Icons.tune, color: AppColors.physical, size: 18),
                  const SizedBox(width: 8),
                  // Gender Toggle
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                    decoration: BoxDecoration(color: AppColors.surfaceElevated, borderRadius: BorderRadius.circular(8)),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: ['Male', 'Female'].map((g) {
                        final isSel = _selectedGender == g;
                        return GestureDetector(
                          onTap: () => _changeGender(g),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: isSel ? AppColors.physical : Colors.transparent,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              g,
                              style: AppTypography.mono(size: 11, color: isSel ? Colors.black : AppColors.textMuted).copyWith(fontWeight: FontWeight.bold),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(width: 10),
                  // Goal Selector Dropdown
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _selectedGoal,
                          isDense: true,
                          isExpanded: false,
                          dropdownColor: AppColors.surfaceElevated,
                          icon: Icon(Icons.arrow_drop_down, color: AppColors.physical),
                          style: AppTypography.mono(size: 11, color: AppColors.physical).copyWith(fontWeight: FontWeight.bold),
                          items: ['Build Muscle', 'Cardio', 'Calisthenics', 'Strength', 'Specific Body Parts'].map((goal) {
                            return DropdownMenuItem(value: goal, child: Text(goal, overflow: TextOverflow.ellipsis));
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) _changeGoal(val);
                          },
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),


            // Session Stats Bar (Streak, Kcal, Completed Count)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.surfaceElevated),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.local_fire_department, color: AppColors.spiritual, size: 18),
                        const SizedBox(width: 6),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('STREAK', style: AppTypography.mono(size: 9, color: AppColors.textMuted)),
                            Text('${widget.repository.getWorkoutStreak()} Days', style: AppTypography.mono(size: 12, color: AppColors.spiritual).copyWith(fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Container(height: 24, width: 1, color: AppColors.surfaceElevated),
                  Expanded(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.fitness_center, color: AppColors.physical, size: 18),
                        const SizedBox(width: 6),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('EXERCISES', style: AppTypography.mono(size: 9, color: AppColors.textMuted)),
                            Text('$completedCount / $totalCount', style: AppTypography.mono(size: 12, color: AppColors.physical).copyWith(fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Container(height: 24, width: 1, color: AppColors.surfaceElevated),
                  Expanded(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.bolt, color: AppColors.calmOrange, size: 18),
                        const SizedBox(width: 6),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('EST. KCAL', style: AppTypography.mono(size: 9, color: AppColors.textMuted)),
                            Text('${completedCount * 45} kcal', style: AppTypography.mono(size: 12, color: AppColors.calmOrange).copyWith(fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Circular Rest Timer Control Widget (5 Presets: 30s, 1m, 2m, 3m, 5m)
            _buildCircularRestTimer(),
            // Workout Split Switcher Tabs (Pinned sessions first with pin indicator)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  ...sortedSplits.map((split) {
                    final isSelected = _selectedSplit == split;
                    final isPinned = widget.repository.isWorkoutSplitPinned(split);
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () => _changeSplit(split),
                        onLongPress: () {
                          HapticFeedback.mediumImpact();
                          widget.repository.togglePinWorkoutSplit(split);
                          final nowPinned = widget.repository.isWorkoutSplitPinned(split);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(nowPinned ? '📌 Pinned "$split" to active sessions!' : 'Unpinned "$split"'),
                              duration: const Duration(milliseconds: 1500),
                            ),
                          );
                          setState(() {});
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            color: isSelected ? AppColors.physical : AppColors.surface,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: isPinned
                                  ? (isSelected ? Colors.black : AppColors.physical)
                                  : (isSelected ? AppColors.physical : AppColors.surfaceElevated),
                              width: isPinned ? 1.6 : 1.2,
                            ),
                          ),
                          child: Center(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (isPinned) ...[
                                  Icon(
                                    Icons.push_pin,
                                    size: 12,
                                    color: isSelected ? Colors.black : AppColors.physical,
                                  ),
                                  const SizedBox(width: 4),
                                ],
                                Text(
                                  split,
                                  style: AppTypography.mono(
                                    size: 12,
                                    color: isSelected ? Colors.black : AppColors.textPrimary,
                                  ).copyWith(fontWeight: isSelected ? FontWeight.bold : FontWeight.w600),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                  InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: _showCustomSessionsModal,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppColors.physical.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.physical, width: 1.2),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.add, color: AppColors.physical, size: 16),
                          const SizedBox(width: 4),
                          Text(
                            'Custom Session',
                            style: AppTypography.mono(size: 12, color: AppColors.physical).copyWith(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Exercise List
            Expanded(
              child: ListView(
                padding: EdgeInsets.all(20),
                children: _buildExerciseBlocks(),
              ),
            ),
          ],
        ),
      ),
    ),
  );
  }

  List<Widget> _buildExerciseBlocks() {
    List<Widget> blocks = [];
    final exercises = _currentSession.exercises;

    if (exercises.isEmpty) {
      blocks.add(
        Container(
          padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
          alignment: Alignment.center,
          child: Column(
            children: [
              const Icon(Icons.fitness_center_outlined, color: AppColors.textMuted, size: 48),
              const SizedBox(height: 12),
              Text(
                'No exercises in this session yet',
                style: AppTypography.title(size: 16, color: Colors.white70),
              ),
              const SizedBox(height: 4),
              Text(
                'Add exercises below to build your custom workout.',
                style: AppTypography.body(size: 13, color: AppColors.textMuted),
              ),
            ],
          ),
        ),
      );
    } else {
      // Main Compound Block (Indices 0 and 1) - 1 per row like the others
      blocks.add(_buildBlockHeader('MAIN COMPOUND BLOCK', Icons.fitness_center));
      blocks.add(_buildExerciseCard(exercises[0], 0, false));
      if (exercises.length > 1) {
        blocks.add(const SizedBox(height: 16));
        blocks.add(_buildExerciseCard(exercises[1], 1, false));
      }

      // Accessory Build Block (Indices 2 and 3)
      if (exercises.length > 2) {
        blocks.add(const SizedBox(height: 24));
        blocks.add(_buildBlockHeader('ACCESSORY BUILD BLOCK', Icons.tune));
        blocks.add(_buildExerciseCard(exercises[2], 2, false));
        if (exercises.length > 3) {
          blocks.add(const SizedBox(height: 16));
          blocks.add(_buildExerciseCard(exercises[3], 3, false));
        }
      }

      // Finisher & Core Block (Indices 4 and 5)
      if (exercises.length > 4) {
        blocks.add(const SizedBox(height: 24));
        blocks.add(_buildBlockHeader('FINISHER & CORE BLOCK', Icons.local_fire_department));
        blocks.add(_buildExerciseCard(exercises[4], 4, false));
        if (exercises.length > 5) {
          blocks.add(const SizedBox(height: 16));
          blocks.add(_buildExerciseCard(exercises[5], 5, false));
        }
      }
      
      // Any extras
      for (int i = 6; i < exercises.length; i++) {
        blocks.add(const SizedBox(height: 16));
        blocks.add(_buildExerciseCard(exercises[i], i, false));
      }
    }

    // + ADD EXERCISE TO SESSION button
    blocks.add(const SizedBox(height: 24));
    blocks.add(
      SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: _showExerciseLibraryModal,
          icon: const Icon(Icons.add_circle_outline, color: AppColors.physical),
          label: Text(
            '+ ADD EXERCISE TO SESSION',
            style: AppTypography.mono(size: 13, color: AppColors.physical).copyWith(fontWeight: FontWeight.bold),
          ),
          style: OutlinedButton.styleFrom(
            side: const BorderSide(color: AppColors.physical, width: 1.4),
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      ),
    );
    blocks.add(const SizedBox(height: 12));
    blocks.add(
      SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: _finishAndExportCurrentWorkout,
          icon: const Icon(Icons.check_circle_outline, color: Colors.black),
          label: Text(
            'FINISH WORKOUT & SHARE CARD',
            style: AppTypography.mono(size: 13, color: Colors.black).copyWith(fontWeight: FontWeight.bold),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.physical,
            foregroundColor: Colors.black,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      ),
    );
    blocks.add(const SizedBox(height: 40));

    return blocks;
  }

  Widget _buildBlockHeader(String title, IconData icon) {
    return Padding(
      padding: EdgeInsets.only(top: 8, bottom: 12),
      child: Row(
        children: [
          Icon(icon, color: AppColors.physical, size: 18),
          SizedBox(width: 8),
          Text(
            title,
            style: AppTypography.mono(size: 11, color: AppColors.physical).copyWith(
              letterSpacing: 1.2,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(width: 10),
          Expanded(child: Container(height: 1, color: AppColors.physical.withOpacity(0.2))),
        ],
      ),
    );
  }

  Widget _buildExerciseCard(ExerciseLog log, int index, bool isHalfWidth) {
    final advice = ProgressiveOverloadEngine.exerciseRecommendation(
      history: const <WorkoutSession>[],
      splitName: _selectedSplit,
      exercise: log,
    );
    final gifPath = log.imagePath;
    
    return Container(
      margin: EdgeInsets.only(bottom: 24),
      padding: EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: log.isCompletedForSession ? Color(0xFF00E676).withOpacity(0.6) : AppColors.surfaceElevated,
          width: 1.6,
        ),
        boxShadow: [
          BoxShadow(
            color: log.isCompletedForSession ? Color(0xFF00E676).withOpacity(0.08) : Colors.black.withOpacity(0.2),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Exercise Header Row with Checkbox
          Row(
            children: [
              Checkbox(
                value: log.isCompletedForSession,
                activeColor: const Color(0xFF00E676),
                onChanged: (val) {
                  setState(() {
                    log.isCompletedForSession = val ?? false;
                    _saveCurrentSession();
                  });
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(log.isCompletedForSession ? '✅ Completed: ${log.name}!' : 'Exercise un-checked.'),
                      duration: const Duration(milliseconds: 1800),
                    ),
                  );
                },
              ),
              Expanded(
                child: Text(
                  log.name,
                  style: AppTypography.title(size: isHalfWidth ? 14 : 17).copyWith(
                    decoration: log.isCompletedForSession ? TextDecoration.lineThrough : null,
                    color: log.isCompletedForSession ? AppColors.textMuted : AppColors.textPrimary,
                  ),
                ),
              ),
              if (!isHalfWidth) ...[
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceElevated,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    log.category.toUpperCase(),
                    style: AppTypography.mono(size: 10, color: AppColors.textMuted),
                  ),
                ),
                const SizedBox(width: 4),
              ],
              IconButton(
                icon: const Icon(Icons.edit_outlined, size: 18, color: Colors.white70),
                tooltip: 'Edit Exercise',
                constraints: const BoxConstraints(),
                padding: const EdgeInsets.all(4),
                onPressed: () => _showEditExerciseDialog(log),
              ),
              const SizedBox(width: 2),
              IconButton(
                icon: const Icon(Icons.delete_outline, size: 18, color: Colors.redAccent),
                tooltip: 'Delete Exercise',
                constraints: const BoxConstraints(),
                padding: const EdgeInsets.all(4),
                onPressed: () => _confirmDeleteExercise(log),
              ),
            ],
          ),
          SizedBox(height: 6),
          Text(
            '${log.targetSets} sets • ${log.targetMinReps}-${log.targetMaxReps} reps' + (isHalfWidth ? '' : ' • +${log.incrementWeight}kg overload'),
            style: AppTypography.mono(size: 11, color: AppColors.physical),
          ),

          // Triceps Extension 4-Variation Selector
          if (log.name == 'Triceps Extension' && !isHalfWidth) ...[
            SizedBox(height: 12),
            Container(
              padding: EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.surfaceElevated,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.physical.withOpacity(0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('SELECT TRICEPS EXTENSION VARIATION:', style: AppTypography.mono(size: 10, color: AppColors.physical).copyWith(fontWeight: FontWeight.bold)),
                  SizedBox(height: 6),
                  DropdownButton<int>(
                    isExpanded: true,
                    value: log.selectedTricepVariationIndex.clamp(0, WorkoutSplitData.tricepVariations.length - 1),
                    dropdownColor: AppColors.surface,
                    underline: SizedBox(),
                    icon: Icon(Icons.arrow_drop_down, color: AppColors.physical),
                    style: AppTypography.title(size: 13, color: Colors.white),
                    items: WorkoutSplitData.tricepVariations.asMap().entries.map((entry) {
                      return DropdownMenuItem<int>(
                        value: entry.key,
                        child: Text(entry.value.title, overflow: TextOverflow.ellipsis),
                      );
                    }).toList(),
                    onChanged: (newIdx) {
                      if (newIdx != null) {
                        setState(() {
                          log.selectedTricepVariationIndex = newIdx;
                          log.imagePath = WorkoutSplitData.tricepVariations[newIdx].assetPath;
                          widget.repository.saveAll();
                        });
                      }
                    },
                  ),
                ],
              ),
            ),
          ],

          SizedBox(height: 12),
          // GIF Demonstration View with Tap to Expand
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: GestureDetector(
              onTap: () => _showExpandedGifModal(context, log.name, gifPath, log.targetSets, log.targetMinReps, log.targetMaxReps),
              child: Stack(
                children: [
                  Container(
                    height: isHalfWidth ? 120 : 160,
                    width: double.infinity,
                    color: AppColors.bg,
                    child: _buildExerciseImage(gifPath, name: log.name, fit: BoxFit.cover),
                  ),
                  if (!isHalfWidth)
                    Positioned(
                      right: 8,
                      bottom: 8,
                      child: Container(
                        padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.75),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.fullscreen, color: Colors.white, size: 14),
                            SizedBox(width: 4),
                            Text('Tap to expand', style: AppTypography.mono(size: 9, color: Colors.white)),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          SizedBox(height: 16),
          if (!isHalfWidth)
            Container(
              padding: EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.physical.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.physical.withOpacity(0.3)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.auto_awesome, color: AppColors.physical, size: 16),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(advice, style: AppTypography.body(size: 12, color: AppColors.physical)),
                  ),
                ],
              ),
            ),
          if (!isHalfWidth) SizedBox(height: 16),
          if (log.sets.isNotEmpty)
            Column(
              children: log.sets.asMap().entries.map((entry) {
                final idx = entry.key;
                final s = entry.value;
                return Container(
                  margin: const EdgeInsets.only(bottom: 8.0),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceElevated.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.surfaceElevated),
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => _showEditSetDialog(log, idx),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                              decoration: BoxDecoration(
                                color: AppColors.physical.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                'SET ${idx + 1}',
                                style: AppTypography.mono(size: 10, color: AppColors.physical).copyWith(fontWeight: FontWeight.bold),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                '${s.weight.toStringAsFixed(1)} kg   ×   ${s.reps} reps',
                                style: AppTypography.mono(size: isHalfWidth ? 12 : 14, color: AppColors.textPrimary).copyWith(fontWeight: FontWeight.w600),
                              ),
                            ),
                            InkWell(
                              borderRadius: BorderRadius.circular(6),
                              onTap: () => _showEditSetDialog(log, idx),
                              child: const Padding(
                                padding: EdgeInsets.all(4),
                                child: Icon(Icons.edit_outlined, size: 17, color: AppColors.textMuted),
                              ),
                            ),
                            const SizedBox(width: 6),
                            InkWell(
                              borderRadius: BorderRadius.circular(6),
                              onTap: () => _confirmDeleteSet(log, idx),
                              child: const Padding(
                                padding: EdgeInsets.all(4),
                                child: Icon(Icons.close, size: 17, color: Colors.redAccent),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => _addSet(log),
              icon: Icon(Icons.add, size: 16, color: AppColors.physical),
              label: Text('LOG SET', style: TextStyle(color: AppColors.physical, fontWeight: FontWeight.bold, fontSize: isHalfWidth ? 11 : 14)),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: AppColors.physical),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPresetTimerChip({required String label, required int seconds}) {
    final bool isCurrentSel = _initialTimerSeconds == seconds && (_isTimerRunning || _timerSecondsRemaining > 0);
    return GestureDetector(
      onTap: () => _startTimer(seconds),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isCurrentSel ? AppColors.physical : AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(8),
          border: isCurrentSel ? Border.all(color: Colors.white, width: 1.2) : null,
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: AppTypography.mono(size: 11, color: isCurrentSel ? Colors.black : AppColors.textPrimary).copyWith(fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  void _showEditExerciseDialog(ExerciseLog log) {
    final nameCtrl = TextEditingController(text: log.name);
    final setsCtrl = TextEditingController(text: log.targetSets.toString());
    final minRepsCtrl = TextEditingController(text: log.targetMinReps.toString());
    final maxRepsCtrl = TextEditingController(text: log.targetMaxReps.toString());
    final overloadCtrl = TextEditingController(text: log.incrementWeight.toString());

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceElevated,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.edit, color: AppColors.physical, size: 20),
            const SizedBox(width: 8),
            Text('Edit Exercise', style: AppTypography.title(size: 17)),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('EXERCISE NAME', style: AppTypography.mono(size: 10, color: AppColors.textMuted).copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              TextField(
                controller: nameCtrl,
                style: AppTypography.body(size: 14),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: AppColors.surface,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('TARGET SETS', style: AppTypography.mono(size: 10, color: AppColors.textMuted).copyWith(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 6),
                        TextField(
                          controller: setsCtrl,
                          keyboardType: TextInputType.number,
                          style: AppTypography.body(size: 14),
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: AppColors.surface,
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('OVERLOAD (KG)', style: AppTypography.mono(size: 10, color: AppColors.textMuted).copyWith(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 6),
                        TextField(
                          controller: overloadCtrl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          style: AppTypography.body(size: 14),
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: AppColors.surface,
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('MIN REPS', style: AppTypography.mono(size: 10, color: AppColors.textMuted).copyWith(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 6),
                        TextField(
                          controller: minRepsCtrl,
                          keyboardType: TextInputType.number,
                          style: AppTypography.body(size: 14),
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: AppColors.surface,
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('MAX REPS', style: AppTypography.mono(size: 10, color: AppColors.textMuted).copyWith(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 6),
                        TextField(
                          controller: maxRepsCtrl,
                          keyboardType: TextInputType.number,
                          style: AppTypography.body(size: 14),
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: AppColors.surface,
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('CANCEL', style: TextStyle(color: Colors.white60)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.physical, foregroundColor: Colors.black),
            onPressed: () {
              if (nameCtrl.text.trim().isNotEmpty) {
                setState(() {
                  log.name = nameCtrl.text.trim();
                  log.targetSets = int.tryParse(setsCtrl.text) ?? log.targetSets;
                  log.targetMinReps = int.tryParse(minRepsCtrl.text) ?? log.targetMinReps;
                  log.targetMaxReps = int.tryParse(maxRepsCtrl.text) ?? log.targetMaxReps;
                  log.incrementWeight = double.tryParse(overloadCtrl.text) ?? log.incrementWeight;
                  widget.repository.saveAll();
                });
                Navigator.pop(ctx);
              }
            },
            child: const Text('SAVE', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteExercise(ExerciseLog log) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceElevated,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Delete Exercise', style: AppTypography.title(size: 17, color: Colors.redAccent)),
        content: Text('Remove "${log.name}" from this workout session?', style: AppTypography.body(size: 14, color: Colors.white70)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('CANCEL', style: TextStyle(color: Colors.white60)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, foregroundColor: Colors.white),
            onPressed: () {
              setState(() {
                _currentSession.exercises.removeWhere((e) => e.exerciseId == log.exerciseId || (e.name == log.name && e == log));
                widget.repository.saveAll();
              });
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Removed "${log.name}" from session.')),
              );
            },
            child: const Text('DELETE', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _showExpandedGifModal(BuildContext context, String name, String gifPath, int targetSets, int minReps, int maxReps) {
    showDialog(
      context: context,
      builder: (context) {
        return GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Dialog(
            backgroundColor: Colors.black.withOpacity(0.9),
            insetPadding: EdgeInsets.all(16),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          name.toUpperCase(),
                          style: AppTypography.mono(size: 15, color: AppColors.physical).copyWith(fontWeight: FontWeight.bold),
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.close, color: Colors.white),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  SizedBox(height: 4),
                  Text('$targetSets Sets • $minReps-$maxReps Reps Target', style: AppTypography.mono(size: 12, color: AppColors.textMuted)),
                  SizedBox(height: 16),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: InteractiveViewer(
                      child: _buildExerciseImage(gifPath, name: name, fit: BoxFit.contain),
                    ),
                  ),
                  SizedBox(height: 16),
                  Text('Tap anywhere to close', style: AppTypography.mono(size: 11, color: AppColors.textMuted)),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _showExerciseLibraryModal() {
    String searchQuery = '';
    String selectedCategory = 'All';

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.bg,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final categories = ['All', ...WorkoutSplitData.exerciseLibrary.map((c) => c.name)];

            final List<Map<String, dynamic>> allExercises = [];
            for (var cat in WorkoutSplitData.exerciseLibrary) {
              for (var ex in cat.exercises) {
                allExercises.add({
                  'name': ex['name'],
                  'asset': ex['asset'],
                  'category': cat.name,
                  'muscleGroups': cat.muscleGroups.join(', '),
                });
              }
            }

            final filtered = allExercises.where((ex) {
              final matchesQuery = searchQuery.isEmpty ||
                  ex['name'].toString().toLowerCase().contains(searchQuery.toLowerCase()) ||
                  ex['category'].toString().toLowerCase().contains(searchQuery.toLowerCase()) ||
                  ex['muscleGroups'].toString().toLowerCase().contains(searchQuery.toLowerCase());
              final matchesCat = selectedCategory == 'All' || ex['category'] == selectedCategory;
              return matchesQuery && matchesCat;
            }).toList();

            return Container(
              height: MediaQuery.of(ctx).size.height * 0.85,
              padding: EdgeInsets.only(top: 16, left: 16, right: 16),
              child: Column(
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(color: AppColors.textMuted, borderRadius: BorderRadius.circular(2)),
                  ),
                  SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.fitness_center, color: AppColors.physical, size: 22),
                          SizedBox(width: 8),
                          Text('EXERCISE LIBRARY', style: AppTypography.displayBold(size: 16, color: AppColors.physical)),
                        ],
                      ),
                      IconButton(
                        icon: Icon(Icons.close, color: Colors.white),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  SizedBox(height: 12),
                  TextField(
                    onChanged: (val) => setModalState(() => searchQuery = val),
                    style: AppTypography.body(size: 14),
                    decoration: InputDecoration(
                      hintText: 'Search arms, forearms, abs, legs, chest...',
                      hintStyle: AppTypography.body(size: 13, color: AppColors.textMuted),
                      prefixIcon: Icon(Icons.search, color: AppColors.physical, size: 20),
                      filled: true,
                      fillColor: AppColors.surface,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: AppColors.surfaceElevated)),
                    ),
                  ),
                  SizedBox(height: 12),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: categories.map((catName) {
                        final isSel = selectedCategory == catName;
                        return Padding(
                          padding: EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text(catName, style: AppTypography.mono(size: 11, color: isSel ? Colors.black : Colors.white)),
                            selected: isSel,
                            selectedColor: AppColors.physical,
                            backgroundColor: AppColors.surfaceElevated,
                            onSelected: (val) {
                              if (val) setModalState(() => selectedCategory = catName);
                            },
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  SizedBox(height: 12),
                  Expanded(
                    child: filtered.isEmpty
                        ? Center(child: Text('No exercises found matching "$searchQuery"', style: AppTypography.body(size: 14, color: AppColors.textMuted)))
                        : GridView.builder(
                            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              childAspectRatio: 0.85,
                              crossAxisSpacing: 10,
                              mainAxisSpacing: 10,
                            ),
                            itemCount: filtered.length,
                            itemBuilder: (context, index) {
                              final ex = filtered[index];
                              final name = ex['name'] as String;
                              final asset = ex['asset'] as String;
                              final cat = ex['category'] as String;
                              final muscles = ex['muscleGroups'] as String;

                              return GestureDetector(
                                onTap: () {
                                  _showExpandedGifModal(context, name, asset, 3, 8, 12);
                                },
                                child: Container(
                                  padding: EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: AppColors.surface,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: AppColors.surfaceElevated),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(8),
                                          child: Stack(
                                            children: [
                                              Container(
                                                width: double.infinity,
                                                color: Colors.black,
                                                child: _buildExerciseImage(asset, name: name, fit: BoxFit.cover),
                                              ),
                                              Positioned(
                                                top: 4, right: 4,
                                                child: Container(
                                                  padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                  decoration: BoxDecoration(color: Colors.black.withOpacity(0.7), borderRadius: BorderRadius.circular(4)),
                                                  child: Text(cat, style: AppTypography.mono(size: 8, color: AppColors.physical)),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      SizedBox(height: 6),
                                      Text(name, style: AppTypography.title(size: 13), maxLines: 1, overflow: TextOverflow.ellipsis),
                                      Text(muscles, style: AppTypography.mono(size: 9, color: AppColors.textMuted), maxLines: 1, overflow: TextOverflow.ellipsis),
                                      SizedBox(height: 4),
                                      SizedBox(
                                        width: double.infinity,
                                        child: ElevatedButton(
                                          onPressed: () {
                                            setState(() {
                                              _currentSession.exercises.add(ExerciseLog(
                                                exerciseId: '${DateTime.now().millisecondsSinceEpoch}',
                                                name: name,
                                                category: cat,
                                                sets: [],
                                                imagePath: asset,
                                              ));
                                              widget.repository.saveAll();
                                            });
                                            Navigator.pop(ctx);
                                            ScaffoldMessenger.of(context).showSnackBar(
                                              SnackBar(content: Text('Added "$name" to active session!')),
                                            );
                                          },
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: AppColors.physical,
                                            foregroundColor: Colors.black,
                                            padding: EdgeInsets.symmetric(vertical: 6),
                                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                                            minimumSize: Size.zero,
                                          ),
                                          child: Text('+ ADD TO SESSION', style: AppTypography.mono(size: 9, color: Colors.black).copyWith(fontWeight: FontWeight.bold)),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }





  void _showCustomSessionsModal() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceElevated,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final routines = widget.repository.customWorkoutRoutines;
            return Container(
              padding: EdgeInsets.all(24),
              height: MediaQuery.of(ctx).size.height * 0.7,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('MY CUSTOM WORKOUT SESSIONS', style: AppTypography.title(size: 16, color: AppColors.physical)),
                      IconButton(icon: Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
                    ],
                  ),
                  Text('Create and launch personalized exercise routines.', style: AppTypography.body(size: 13, color: AppColors.textMuted)),
                  SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _showCreateCustomRoutineModal();
                      },
                      icon: Icon(Icons.add, color: Colors.black),
                      label: Text('CREATE NEW CUSTOM SESSION', style: AppTypography.title(size: 14, color: Colors.black)),
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.physical, padding: EdgeInsets.symmetric(vertical: 14)),
                    ),
                  ),
                  SizedBox(height: 20),
                  Expanded(
                    child: routines.isEmpty
                        ? Center(child: Text('No custom workout sessions created yet.', style: AppTypography.body(size: 14, color: AppColors.textMuted)))
                        : ListView.builder(
                            itemCount: routines.length,
                            itemBuilder: (context, idx) {
                              final r = routines[idx];
                              final name = r['name'] as String? ?? 'Custom Routine';
                              final exercises = (r['exerciseNames'] as List? ?? []).cast<String>();
                              return Container(
                                margin: EdgeInsets.only(bottom: 12),
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: AppColors.surfaceElevated),
                                ),
                                child: ListTile(
                                  title: Text(name, style: AppTypography.title(size: 15)),
                                  subtitle: Text('${exercises.length} Exercises: ${exercises.take(3).join(', ')}${exercises.length > 3 ? '...' : ''}', style: AppTypography.body(size: 12, color: AppColors.textMuted)),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        icon: Icon(
                                          widget.repository.isWorkoutSplitPinned(name)
                                              ? Icons.push_pin
                                              : Icons.push_pin_outlined,
                                          color: widget.repository.isWorkoutSplitPinned(name)
                                              ? AppColors.physical
                                              : AppColors.textMuted,
                                          size: 18,
                                        ),
                                        tooltip: widget.repository.isWorkoutSplitPinned(name) ? 'Unpin' : 'Pin',
                                        onPressed: () {
                                          widget.repository.togglePinWorkoutSplit(name);
                                          setModalState(() {});
                                          setState(() {});
                                        },
                                      ),
                                      ElevatedButton(
                                        onPressed: () {
                                          Navigator.pop(ctx);
                                          _loadCustomSession(name, exercises);
                                        },
                                        style: ElevatedButton.styleFrom(backgroundColor: AppColors.physical, padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6)),
                                        child: Text('LAUNCH', style: AppTypography.mono(size: 11, color: Colors.black).copyWith(fontWeight: FontWeight.bold)),
                                      ),
                                      SizedBox(width: 4),
                                      IconButton(
                                        icon: Icon(Icons.edit_outlined, color: AppColors.physical, size: 18),
                                        onPressed: () {
                                          Navigator.pop(ctx);
                                          _showEditCustomRoutineModal(r);
                                        },
                                      ),
                                      IconButton(
                                        icon: Icon(Icons.delete_outline, color: AppColors.recoveryRed, size: 18),
                                        onPressed: () {
                                          widget.repository.deleteCustomWorkoutRoutine(r['id']);
                                          setModalState(() {});
                                          setState(() {});
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }





  void _loadCustomSession(String name, List<String> exerciseNames) {
    setState(() {
      _selectedSplit = name;
      final exercises = exerciseNames.map((exName) {
        final asset = WorkoutSplitData.assetForExerciseName(exName) ?? 'assets/gifs/push-up.gif';
        return ExerciseLog(
          exerciseId: '${name}_${exName}_${DateTime.now().millisecondsSinceEpoch}',
          name: exName,
          category: 'Custom',
          sets: [],
          targetMinReps: 8,
          targetMaxReps: 12,
          imagePath: asset,
          targetSets: 3,
        );
      }).toList();

      final today = widget.repository.todayString;
      _currentSession = WorkoutSession(
        dateString: today,
        splitName: name,
        exercises: exercises,
      );
    });
  }

  void _showCreateCustomRoutineModal() {
    final nameCtrl = TextEditingController();
    final Set<String> selectedExercises = {};
    bool pinAsActiveSession = true;

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceElevated,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Container(
              padding: EdgeInsets.only(
                left: 20, right: 20, top: 20,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              height: MediaQuery.of(ctx).size.height * 0.85,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('CREATE CUSTOM WORKOUT SESSION', style: AppTypography.title(size: 16, color: AppColors.physical)),
                      IconButton(icon: Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
                    ],
                  ),
                  TextField(
                    controller: nameCtrl,
                    style: AppTypography.body(size: 14),
                    decoration: InputDecoration(
                      labelText: 'Session Name (e.g. Bicep & Core Blast)',
                      labelStyle: AppTypography.mono(size: 11, color: AppColors.physical),
                      filled: true,
                      fillColor: AppColors.surface,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                    ),
                  ),
                  SizedBox(height: 16),
                  Text('SELECT EXERCISES (${selectedExercises.length} selected):', style: AppTypography.mono(size: 10, color: AppColors.textMuted).copyWith(fontWeight: FontWeight.bold)),
                  SizedBox(height: 8),
                  Expanded(
                    child: ListView.builder(
                      itemCount: WorkoutSplitData.exerciseLibrary.length,
                      itemBuilder: (context, catIdx) {
                        final cat = WorkoutSplitData.exerciseLibrary[catIdx];
                        return ExpansionTile(
                          title: Text(cat.name, style: AppTypography.title(size: 14, color: AppColors.physical)),
                          children: cat.exercises.map((ex) {
                            final exName = ex['name']!;
                            final isSel = selectedExercises.contains(exName);
                            return CheckboxListTile(
                              title: Text(exName, style: AppTypography.body(size: 13)),
                              value: isSel,
                              activeColor: AppColors.physical,
                              onChanged: (val) {
                                setModalState(() {
                                  if (val == true) {
                                    selectedExercises.add(exName);
                                  } else {
                                    selectedExercises.remove(exName);
                                  }
                                });
                              },
                            );
                          }).toList(),
                        );
                      },
                    ),
                  ),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      'Pin as active session (shows first in Gym mode)',
                      style: AppTypography.body(size: 12, color: Colors.white70),
                    ),
                    value: pinAsActiveSession,
                    activeColor: AppColors.physical,
                    checkColor: Colors.black,
                    onChanged: (val) {
                      setModalState(() => pinAsActiveSession = val ?? false);
                    },
                  ),
                  SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        if (nameCtrl.text.trim().isEmpty) {
                          ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('Please enter a session name.')));
                          return;
                        }
                        if (selectedExercises.isEmpty) {
                          ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('Please select at least 1 exercise.')));
                          return;
                        }
                        final newSessionName = nameCtrl.text.trim();
                        widget.repository.addCustomWorkoutRoutine(newSessionName, selectedExercises.toList());
                        if (pinAsActiveSession) {
                          if (!widget.repository.isWorkoutSplitPinned(newSessionName)) {
                            widget.repository.togglePinWorkoutSplit(newSessionName);
                          }
                        }
                        Navigator.pop(ctx);
                        _loadCustomSession(newSessionName, selectedExercises.toList());
                      },
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.physical, padding: EdgeInsets.symmetric(vertical: 14)),
                      child: Text('SAVE & LAUNCH SESSION', style: AppTypography.title(size: 14, color: Colors.black)),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }





  void _showEditCustomRoutineModal(Map<String, dynamic> routine) {
    final nameCtrl = TextEditingController(text: routine['name'] as String? ?? '');
    final Set<String> selectedExercises = Set<String>.from((routine['exerciseNames'] as List? ?? []).cast<String>());
    final routineId = routine['id'] as String;

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceElevated,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Container(
              padding: EdgeInsets.only(
                left: 20, right: 20, top: 20,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              height: MediaQuery.of(ctx).size.height * 0.85,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('EDIT CUSTOM WORKOUT SESSION', style: AppTypography.title(size: 16, color: AppColors.physical)),
                      IconButton(icon: Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
                    ],
                  ),
                  TextField(
                    controller: nameCtrl,
                    style: AppTypography.body(size: 14),
                    decoration: InputDecoration(
                      labelText: 'Session Name',
                      labelStyle: AppTypography.mono(size: 11, color: AppColors.physical),
                      filled: true,
                      fillColor: AppColors.surface,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                    ),
                  ),
                  SizedBox(height: 16),
                  Text('SELECT EXERCISES (${selectedExercises.length} selected):', style: AppTypography.mono(size: 10, color: AppColors.textMuted).copyWith(fontWeight: FontWeight.bold)),
                  SizedBox(height: 8),
                  Expanded(
                    child: ListView.builder(
                      itemCount: WorkoutSplitData.exerciseLibrary.length,
                      itemBuilder: (context, catIdx) {
                        final cat = WorkoutSplitData.exerciseLibrary[catIdx];
                        return ExpansionTile(
                          title: Text(cat.name, style: AppTypography.title(size: 14, color: AppColors.physical)),
                          children: cat.exercises.map((ex) {
                            final exName = ex['name']!;
                            final isSel = selectedExercises.contains(exName);
                            return CheckboxListTile(
                              title: Text(exName, style: AppTypography.body(size: 13)),
                              value: isSel,
                              activeColor: AppColors.physical,
                              onChanged: (val) {
                                setModalState(() {
                                  if (val == true) {
                                    selectedExercises.add(exName);
                                  } else {
                                    selectedExercises.remove(exName);
                                  }
                                });
                              },
                            );
                          }).toList(),
                        );
                      },
                    ),
                  ),
                  SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        if (nameCtrl.text.trim().isEmpty) {
                          ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('Please enter a session name.')));
                          return;
                        }
                        if (selectedExercises.isEmpty) {
                          ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('Please select at least 1 exercise.')));
                          return;
                        }
                        widget.repository.updateCustomWorkoutRoutine(routineId, nameCtrl.text.trim(), selectedExercises.toList());
                        Navigator.pop(ctx);
                        _showCustomSessionsModal();
                      },
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.physical, padding: EdgeInsets.symmetric(vertical: 14)),
                      child: Text('SAVE CHANGES', style: AppTypography.title(size: 14, color: Colors.black)),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }





  Widget _buildExerciseImage(String gifPath, {required String name, BoxFit fit = BoxFit.cover}) {
    final localAsset = WorkoutSplitData.assetForExerciseName(name);
    final finalPath = (localAsset != null && localAsset.startsWith('assets/')) ? localAsset : gifPath;

    if (finalPath.startsWith('assets/')) {
      return Image.asset(
        finalPath,
        fit: fit,
        cacheWidth: 360,
        errorBuilder: (_, __, ___) => _exercisePlaceholder(name),
      );
    }
    return Image.network(
      finalPath,
      fit: fit,
      errorBuilder: (_, __, ___) => _exercisePlaceholder(name),
    );
  }

  Widget _exercisePlaceholder(String name) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.fitness_center, color: AppColors.textMuted, size: 32),
            SizedBox(height: 8),
            Text(name, style: AppTypography.mono(size: 10, color: AppColors.textMuted)),
          ],
        ),
      );
}
