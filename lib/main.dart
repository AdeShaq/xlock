import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:io';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:alarm/alarm.dart';
import 'dart:async';
import 'theme/app_theme.dart';
import 'utils/platform_info.dart';
import 'data/app_repository.dart';
import 'screens/splash_screen.dart';
import 'services/home_widget_sync.dart';

import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:workmanager/workmanager.dart';

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();
AppRepository? _globalRepository;

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    try {
      WidgetsFlutterBinding.ensureInitialized();
      try {
        tz.initializeTimeZones();
        final dynamic tzResult = await FlutterTimezone.getLocalTimezone()
            .timeout(const Duration(seconds: 5));
        final String timeZoneName = tzResult is String ? tzResult : tzResult.identifier;
        try {
          tz.setLocalLocation(tz.getLocation(timeZoneName));
        } catch (_) {}
      } catch (_) {}

      try {
        const AndroidInitializationSettings initializationSettingsAndroid = AndroidInitializationSettings('@mipmap/ic_launcher');
        const DarwinInitializationSettings initializationSettingsDarwin = DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        );
        const InitializationSettings initializationSettings = InitializationSettings(
          android: initializationSettingsAndroid,
          iOS: initializationSettingsDarwin,
        );
        await flutterLocalNotificationsPlugin.initialize(initializationSettings);
      } catch (_) {}

      final repo = AppRepository();
      await repo.init(isBackground: true).timeout(const Duration(seconds: 5));
      await HomeWidgetSync(repo).sync();
      // syncImmediately: false prevents headless background isolate from invoking uninitialized native Alarm methods
      repo.setNotificationsPlugin(flutterLocalNotificationsPlugin, syncImmediately: false);
      await repo.performBackgroundWork();
    } catch (e) {
      debugPrint('Background task error: $e');
    }
    return Future.value(true);
  });
}

@pragma('vm:entry-point')
void notificationTapBackground(NotificationResponse notificationResponse) async {
  final actionId = notificationResponse.actionId;
  if (actionId == null) return;
  
  final prefs = await SharedPreferences.getInstance();
  final historyStr = prefs.getString('dailyHistory');
  List<dynamic> history = historyStr != null ? jsonDecode(historyStr) : [];
  
  final dt = DateTime.now();
  final todayStr = '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
  
  int todayIndex = history.indexWhere((log) => log['dateString'] == todayStr);
  if (todayIndex == -1) return;
  
  Map<String, dynamic> todayLog = history[todayIndex] as Map<String, dynamic>;

  if (actionId == 'action_prayed') {
    todayLog['spiritualCheckIn'] = true;
    final spiritualStr = prefs.getString('spiritualHistory');
    List<dynamic> spiritualHistory = spiritualStr != null ? jsonDecode(spiritualStr) : [];
    
    bool found = false;
    for (var s in spiritualHistory) {
      if (s['dateString'] == todayStr) {
        s['spokenToGod'] = true;
        s['reallyConnected'] = true;
        found = true;
        break;
      }
    }
    if (!found) {
      spiritualHistory.add({
        'dateString': todayStr,
        'spokenToGod': true,
        'reallyConnected': true,
        'closenessStatus': 'closer',
        'preventingObstacle': null,
        'notes': 'Logged via Notification',
      });
    }
    await prefs.setString('spiritualHistory', jsonEncode(spiritualHistory));
    
  }
  
  history[todayIndex] = todayLog;
  await prefs.setString('dailyHistory', jsonEncode(history));
}

void main() {
  runZonedGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();

    // Force light status bar icons (white text) for dark backgrounds on iOS
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light);

    // Top-level Error handler prevents gray screen in release mode
    FlutterError.onError = (FlutterErrorDetails details) {
      FlutterError.presentError(details);
      debugPrint("FLUTTER ERROR: ${details.exceptionAsString()}");
      debugPrint(details.stack.toString());
    };

    // Intercept all uncaught async/platform errors to prevent native process termination
    WidgetsBinding.instance.platformDispatcher.onError = (error, stack) {
      debugPrint("UNCAUGHT ASYNC/PLATFORM ERROR: $error");
      debugPrint(stack.toString());
      return true; // Prevents crash!
    };

    // Constrain image cache memory to prevent Out-Of-Memory (OOM) killer terminations from exercise GIFs
    PaintingBinding.instance.imageCache.maximumSizeBytes = 60 << 20; // 60 MB cache cap
    PaintingBinding.instance.imageCache.maximumSize = 60; // max 60 images in memory

    ErrorWidget.builder = (FlutterErrorDetails details) {
      FlutterError.dumpErrorToConsole(details);
      return Material(
        color: const Color(0xFF0F0F0F),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.warning_amber_rounded, color: Color(0xFFFF9500), size: 36),
                const SizedBox(height: 8),
                const Text('DISPLAY NOTICE', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(
                  details.exceptionAsString(),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white60, fontSize: 11),
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      );
    };

    // Initialize platform services completely before syncing alarms & repositories
    final platformServicesReady = _initializePlatformServices();
    await platformServicesReady;
    final repository = AppRepository();
    _globalRepository = repository;

    // Await repository initialization before mounting widget tree
    try {
      await repository.init(platformServicesReady: platformServicesReady).timeout(const Duration(seconds: 4));
    } catch (e) {
      debugPrint("Repository init error: $e");
    }

    HomeWidgetSync(repository).start();

    // Check if launched by tapping an activity notification
    try {
      final launchDetails = await flutterLocalNotificationsPlugin.getNotificationAppLaunchDetails();
      if (launchDetails?.didNotificationLaunchApp == true) {
        final payload = launchDetails?.notificationResponse?.payload;
        if (payload != null && payload.isNotEmpty) {
          final data = jsonDecode(payload) as Map<String, dynamic>;
          repository.activeActivityModalNotifier.value = {
            'title': data['title']?.toString() ?? 'Activity',
            'time': data['time']?.toString() ?? '',
            'description': data['description']?.toString() ?? '',
          };
        }
      }
    } catch (_) {}

    // Safe to sync device alarms now that platform services and repository are initialized
    repository.setNotificationsPlugin(flutterLocalNotificationsPlugin, syncImmediately: true);

    runApp(XLockApp(
      repository: repository,
      platformServicesReady: platformServicesReady,
    ));
  }, (error, stack) {
    debugPrint("CRITICAL ASYNC ROOT ERROR: $error");
    debugPrint(stack.toString());
  });
}

Future<void> _initializePlatformServices() async {
  // Request required permissions natively
  try {
    if (await Permission.notification.isDenied) {
      await Permission.notification.request();
    }
    if (isAndroidDevice) {
      if (await Permission.scheduleExactAlarm.isDenied) {
        await Permission.scheduleExactAlarm.request();
      }
      try {
        if (await Permission.ignoreBatteryOptimizations.isDenied) {
          await Permission.ignoreBatteryOptimizations.request();
        }
      } catch (_) {}
    }
  } catch (e) {
    debugPrint('Permission request error: $e');
  }

  // Initialize Alarm
  try {
    await Alarm.init().timeout(const Duration(seconds: 5));
  } catch (_) {
    // Alarm setup is retried from Settings; never block the tracker at launch.
  }

  // Initialize Timezone
  tz.initializeTimeZones();
  try {
    final dynamic tzResult = await FlutterTimezone.getLocalTimezone()
        .timeout(const Duration(seconds: 5));
    final String timeZoneName =
        tzResult is String ? tzResult : tzResult.identifier;
    try {
      tz.setLocalLocation(tz.getLocation(timeZoneName));
    } catch (_) {
      final now = DateTime.now();
      final offset = now.timeZoneOffset;
      final location = tz.timeZoneDatabase.locations.values.firstWhere(
        (l) => l.currentTimeZone.offset == offset.inMilliseconds,
        orElse: () => tz.getLocation('UTC'),
      );
      tz.setLocalLocation(location);
    }
  } catch (_) {}

  // Initialize WorkManager
  try {
    await Workmanager().initialize(
      callbackDispatcher,
      isInDebugMode: false,
    );
    await Workmanager().registerPeriodicTask(
      "xlock_background_task",
      "xlockPeriodicCheck",
      frequency: const Duration(minutes: 15),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.update,
      constraints: Constraints(
        networkType: NetworkType.notRequired,
      ),
    );
  } catch (e) {
    debugPrint('Error initializing Workmanager: $e');
  }

  // Initialize Notifications
  try {
    const AndroidInitializationSettings initializationSettingsAndroid = AndroidInitializationSettings('@mipmap/ic_launcher');
    const DarwinInitializationSettings initializationSettingsDarwin = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    const InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: initializationSettingsDarwin,
    );

    await flutterLocalNotificationsPlugin.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: (NotificationResponse details) async {
        if (details.payload != null && details.payload!.isNotEmpty) {
          try {
            final data = jsonDecode(details.payload!) as Map<String, dynamic>;
            _globalRepository?.activeActivityModalNotifier.value = {
              'title': data['title']?.toString() ?? 'Activity',
              'time': data['time']?.toString() ?? '',
              'description': data['description']?.toString() ?? '',
            };
          } catch (_) {}
        }
      },
      onDidReceiveBackgroundNotificationResponse: notificationTapBackground,
    );

    final androidNotifications = flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (androidNotifications != null) {
      // Reminders & Alarms V2 Channel (for custom recurring reminders & AppRepository sync)
      const remindersV2Channel = AndroidNotificationChannel(
        'xlock_reminders_v2',
        'XLOCK Reminders & Alarms',
        description: 'Daily reminders, schedule alerts, and recurring alarms',
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
      );
      await androidNotifications.createNotificationChannel(remindersV2Channel);

      // Core Anchor Alarms Channel
      const alarmsChannel = AndroidNotificationChannel(
        'xlock_alarms_v1',
        'XLOCK Anchor Alarms',
        description: 'Core alarms and scheduled alerts',
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
      );
      await androidNotifications.createNotificationChannel(alarmsChannel);

      // Hydration Channel V2 (with native sound resource)
      const waterChannel = AndroidNotificationChannel(
        'xlock_water_v2',
        'Hydration Reminders',
        description: 'Every 2 hours hydration reminders during waking hours',
        importance: Importance.max,
        sound: RawResourceAndroidNotificationSound('water_reminder'),
        playSound: true,
        enableVibration: true,
      );
      await androidNotifications.createNotificationChannel(waterChannel);

      // Custom Reminders Channel
      const customChannel = AndroidNotificationChannel(
        'xlock_custom_reminders',
        'Custom Reminders',
        description: 'User created custom reminders',
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
      );
      await androidNotifications.createNotificationChannel(customChannel);

      // Hourly Pulses Channel V2 (High Priority Awareness)
      const pulseChannel = AndroidNotificationChannel(
        'xlock_pulses_v2',
        'Hourly Pulses',
        description: 'Hourly time awareness and vibration pulses',
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
      );
      await androidNotifications.createNotificationChannel(pulseChannel);

      // Pillar Reminders Channel
      const pillarChannel = AndroidNotificationChannel(
        'xlock_pillars_v1',
        'Pillar Reminders',
        description: 'Reminders for unlogged discipline pillars',
        importance: Importance.max,
        sound: RawResourceAndroidNotificationSound('pillar_reminder'),
        playSound: true,
        enableVibration: true,
      );
      await androidNotifications.createNotificationChannel(pillarChannel);

      // To-Do Reminders Channel
      const todoChannel = AndroidNotificationChannel(
        'xlock_todo_v1',
        'To-Do Reminders',
        description: 'Reminders for pending daily to-dos',
        importance: Importance.max,
        sound: RawResourceAndroidNotificationSound('reminder_ping'),
        playSound: true,
        enableVibration: true,
      );
      await androidNotifications.createNotificationChannel(todoChannel);

      // Workout Reminders Channel
      const workoutChannel = AndroidNotificationChannel(
        'xlock_workout_v1',
        'Workout Reminders',
        description: 'Daily workout and exercise reminders',
        importance: Importance.max,
        sound: RawResourceAndroidNotificationSound('workout_reminder'),
        playSound: true,
        enableVibration: true,
      );
      await androidNotifications.createNotificationChannel(workoutChannel);

      // Coaching Notifications Channel
      const coachingChannel = AndroidNotificationChannel(
        'xlock_coaching_v1',
        'Coaching Insights',
        description: 'Coaching engine motivational notifications',
        importance: Importance.high,
        playSound: true,
      );
      await androidNotifications.createNotificationChannel(coachingChannel);

      // Live Progress Channel
      const progressChannel = AndroidNotificationChannel(
        'live_progress_v1',
        'Live Progress Summary',
        description: 'Daily completion progress updates',
        importance: Importance.defaultImportance,
      );
      await androidNotifications.createNotificationChannel(progressChannel);

      // Reading Reminders Channel
      const readingChannel = AndroidNotificationChannel(
        'xlock_reading_v1',
        'Reading Reminders',
        description: 'Daily reading session reminders',
        importance: Importance.high,
        playSound: true,
      );
      await androidNotifications.createNotificationChannel(readingChannel);

      // Morning Routine Reminders Channel
      const morningRoutineChannel = AndroidNotificationChannel(
        'xlock_morning_v1',
        'Morning Routine',
        description: 'Morning consecration and routine reminders',
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
      );
      await androidNotifications.createNotificationChannel(morningRoutineChannel);
    }
  } catch (_) {}
}

class XLockApp extends StatelessWidget {
  final AppRepository repository;
  final Future<void> platformServicesReady;

  const XLockApp({
    Key? key,
    required this.repository,
    required this.platformServicesReady,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: repository,
      builder: (context, _) {
        return MaterialApp(
          title: 'XLOCK — Offline Productivity & Discipline',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.getThemeData(repository.activeMoodColor),
          builder: (context, child) {
            return MediaQuery(
              data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: false),
              child: child!,
            );
          },
          home: SplashScreen(
            repository: repository,
            platformServicesReady: platformServicesReady,
          ),
        );
      },
    );
  }
}
