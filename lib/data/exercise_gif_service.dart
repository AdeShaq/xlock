import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Resolves exercise demo GIFs from free public sources (static-exercise-db + wger).
class ExerciseGifService {
  static final Map<String, String> _cache = {};
  static final Map<String, String> _staticMap = {
    'Bench Press': 'Barbell%20Bench%20Press',
    'Pec Deck': 'Lever%20Pec%20Deck%20Fly',
    'Triceps Extension': 'Cable%20Triceps%20Pushdown',
    'Tricep Pushdown': 'Cable%20Triceps%20Pushdown',
    'Lateral Raise': 'Dumbbell%20Lateral%20Raise',
    'Shoulder Press': 'Dumbbell%20Shoulder%20Press',
    'Close-Grip Lat Pulldown': 'Cable%20Pulldown',
    'Close-Grip Cable Row': 'Cable%20Seated%20Row',
    'Chest-Supported Row': 'Lever%20Seated%20Row',
    'Shrug': 'Barbell%20Shrug',
    'Machine Preacher Curl': 'Lever%20Preacher%20Curl',
    'EZ-Bar Curl': 'EZ%20Barbell%20Curl',
    'Reverse Cable Flye': 'Cable%20Reverse%20Fly',
    'Standing Calf Raise': 'Standing%20Calf%20Raise',
    'Hip Abduction': 'Lever%20Seated%20Hip%20Abduction',
    'Smith Squat': 'Smith%20Squat',
    'Romanian Deadlift': 'Barbell%20Romanian%20Deadlift',
    'Hip Adduction': 'Lever%20Seated%20Hip%20Adduction',
    'Leg Extension': 'Lever%20Leg%20Extension',
    'Seated Leg Curl': 'Lever%20Seated%20Leg%20Curl',
  };

  static const String _staticBase =
      'https://raw.githubusercontent.com/yuhonas/static-exercise-db/main/exercises';

  /// Bundled demonstrations keep Gym Mode useful when a connection or public
  /// exercise API is unavailable. The online GIF remains the preferred demo.
  static String assetPathFor(String exerciseName) {
    final fileNames = <String, String>{
      'Bench Press': 'bench_press', 'Pec Deck': 'pec_deck',
      'Triceps Extension': 'cable_triceps_extension', 'Tricep Pushdown': 'tricep_pushdown',
      'Lateral Raise': 'lateral_raise', 'Shoulder Press': 'shoulder_press',
      'Close-Grip Lat Pulldown': 'close_grip_lat_pulldown',
      'Close-Grip Cable Row': 'close_grip_cable_row', 'Chest-Supported Row': 'chest_supported_row',
      'Shrug': 'shrug', 'Machine Preacher Curl': 'machine_preacher_curl',
      'EZ-Bar Curl': 'ez_bar_curl', 'Reverse Cable Flye': 'reverse_cable_flye',
      'Standing Calf Raise': 'calf_raise', 'Hip Abduction': 'hip_abduction',
      'Smith Squat': 'smith_squat', 'Romanian Deadlift': 'romanian_deadlift',
      'Hip Adduction': 'hip_adduction', 'Leg Extension': 'leg_extension',
      'Seated Leg Curl': 'seated_leg_curl',
    };
    final name = fileNames[exerciseName];
    return name == null ? '' : 'assets/gifs/$name.gif';
  }

  /// Synchronous best-effort URL (static map). Use [resolveUrl] for network lookup.
  static String urlFor(String exerciseName) {
    if (_cache.containsKey(exerciseName)) return _cache[exerciseName]!;
    final folder = _staticMap[exerciseName];
    if (folder != null) {
      final url = '$_staticBase/$folder/0.gif';
      _cache[exerciseName] = url;
      return url;
    }
    return '';
  }

  /// Fetches wger image if static GIF missing.
  static Future<String> resolveUrl(String exerciseName) async {
    final cached = urlFor(exerciseName);
    if (cached.isNotEmpty) return cached;

    try {
      final term = Uri.encodeQueryComponent(exerciseName.split(' ').first);
      final res = await http.get(
        Uri.parse('https://wger.de/api/v2/exercise/?language=2&term=$term&limit=5'),
      ).timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return cached;

      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final results = data['results'] as List<dynamic>? ?? [];
      for (final item in results) {
        final name = (item['name'] as String? ?? '').toLowerCase();
        if (!name.contains(exerciseName.toLowerCase().split(' ').first)) continue;
        final id = item['id'];
        final imgRes = await http.get(
          Uri.parse('https://wger.de/api/v2/exerciseimage/?exercise=$id&is_main=True'),
        ).timeout(const Duration(seconds: 8));
        if (imgRes.statusCode != 200) continue;
        final imgData = jsonDecode(imgRes.body) as Map<String, dynamic>;
        final images = imgData['results'] as List<dynamic>? ?? [];
        if (images.isEmpty) continue;
        final imageUrl = images.first['image'] as String?;
        if (imageUrl != null && imageUrl.isNotEmpty) {
          _cache[exerciseName] = imageUrl;
          return imageUrl;
        }
      }
    } catch (e) {
      debugPrint('ExerciseGifService.resolveUrl failed for $exerciseName: $e');
    }
    return cached;
  }
}
