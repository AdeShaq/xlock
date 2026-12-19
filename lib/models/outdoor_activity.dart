import 'dart:convert';

class Waypoint {
  final double latitude;
  final double longitude;
  final int timestampSeconds;

  Waypoint({
    required this.latitude,
    required this.longitude,
    required this.timestampSeconds,
  });

  Map<String, dynamic> toJson() => {
    'latitude': latitude,
    'longitude': longitude,
    'timestampSeconds': timestampSeconds,
  };

  factory Waypoint.fromJson(Map<String, dynamic> json) => Waypoint(
    latitude: (json['latitude'] as num).toDouble(),
    longitude: (json['longitude'] as num).toDouble(),
    timestampSeconds: json['timestampSeconds'] as int? ?? 0,
  );
}

class WalkSession {
  final String id;
  final String dateString; // YYYY-MM-DD
  final String startTime;  // HH:MM AM/PM
  final int durationSeconds;
  final double distanceKm;
  final double avgPaceMinPerKm;
  final int calories;
  final int steps;
  final List<Waypoint> waypoints;
  final List<double> kmSplitsMinPerKm;
  final String feeling; // Easy, Moderate, Hard, Beast
  final String notes;

  WalkSession({
    required this.id,
    required this.dateString,
    required this.startTime,
    required this.durationSeconds,
    required this.distanceKm,
    required this.avgPaceMinPerKm,
    required this.calories,
    required this.steps,
    this.waypoints = const [],
    this.kmSplitsMinPerKm = const [],
    this.feeling = 'Moderate',
    this.notes = '',
  });

  String get durationFormatted {
    final mins = durationSeconds ~/ 60;
    final secs = durationSeconds % 60;
    final hrs = mins ~/ 60;
    final remMins = mins % 60;
    if (hrs > 0) {
      return '${hrs}h ${remMins}m ${secs}s';
    }
    return '${mins}m ${secs}s';
  }

  String get paceFormatted {
    if (avgPaceMinPerKm <= 0 || avgPaceMinPerKm.isInfinite || avgPaceMinPerKm.isNaN) {
      return '--:-- /km';
    }
    final mins = avgPaceMinPerKm.floor();
    final secs = ((avgPaceMinPerKm - mins) * 60).round();
    return '${mins}\'${secs.toString().padLeft(2, '0')}" /km';
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'dateString': dateString,
    'startTime': startTime,
    'durationSeconds': durationSeconds,
    'distanceKm': distanceKm,
    'avgPaceMinPerKm': avgPaceMinPerKm,
    'calories': calories,
    'steps': steps,
    'waypoints': waypoints.map((w) => w.toJson()).toList(),
    'kmSplitsMinPerKm': kmSplitsMinPerKm,
    'feeling': feeling,
    'notes': notes,
  };

  factory WalkSession.fromJson(Map<String, dynamic> json) => WalkSession(
    id: json['id'] as String? ?? DateTime.now().millisecondsSinceEpoch.toString(),
    dateString: json['dateString'] as String? ?? '',
    startTime: json['startTime'] as String? ?? '',
    durationSeconds: json['durationSeconds'] as int? ?? 0,
    distanceKm: (json['distanceKm'] as num? ?? 0.0).toDouble(),
    avgPaceMinPerKm: (json['avgPaceMinPerKm'] as num? ?? 0.0).toDouble(),
    calories: json['calories'] as int? ?? 0,
    steps: json['steps'] as int? ?? 0,
    waypoints: (json['waypoints'] as List? ?? [])
        .map((w) => Waypoint.fromJson(w as Map<String, dynamic>))
        .toList(),
    kmSplitsMinPerKm: (json['kmSplitsMinPerKm'] as List? ?? [])
        .map((s) => (s as num).toDouble())
        .toList(),
    feeling: json['feeling'] as String? ?? 'Moderate',
    notes: json['notes'] as String? ?? '',
  );
}

class JogSession {
  final String id;
  final String dateString; // YYYY-MM-DD
  final String startTime;  // HH:MM AM/PM
  final int durationSeconds;
  final double distanceKm;
  final double avgPaceMinPerKm;
  final int calories;
  final int cadence; // steps/min
  final int elevationGainMeters;
  final int avgHeartRateEst;
  final List<Waypoint> waypoints;
  final List<double> kmSplitsMinPerKm;
  final String surfaceType; // Road, Trail, Treadmill, Track
  final int effortScore; // 1-10 RPE
  final String notes;

  JogSession({
    required this.id,
    required this.dateString,
    required this.startTime,
    required this.durationSeconds,
    required this.distanceKm,
    required this.avgPaceMinPerKm,
    required this.calories,
    this.cadence = 165,
    this.elevationGainMeters = 0,
    this.avgHeartRateEst = 145,
    this.waypoints = const [],
    this.kmSplitsMinPerKm = const [],
    this.surfaceType = 'Road',
    this.effortScore = 7,
    this.notes = '',
  });

  String get durationFormatted {
    final mins = durationSeconds ~/ 60;
    final secs = durationSeconds % 60;
    final hrs = mins ~/ 60;
    final remMins = mins % 60;
    if (hrs > 0) {
      return '${hrs}h ${remMins}m ${secs}s';
    }
    return '${mins}m ${secs}s';
  }

  String get paceFormatted {
    if (avgPaceMinPerKm <= 0 || avgPaceMinPerKm.isInfinite || avgPaceMinPerKm.isNaN) {
      return '--:-- /km';
    }
    final mins = avgPaceMinPerKm.floor();
    final secs = ((avgPaceMinPerKm - mins) * 60).round();
    return '${mins}\'${secs.toString().padLeft(2, '0')}" /km';
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'dateString': dateString,
    'startTime': startTime,
    'durationSeconds': durationSeconds,
    'distanceKm': distanceKm,
    'avgPaceMinPerKm': avgPaceMinPerKm,
    'calories': calories,
    'cadence': cadence,
    'elevationGainMeters': elevationGainMeters,
    'avgHeartRateEst': avgHeartRateEst,
    'waypoints': waypoints.map((w) => w.toJson()).toList(),
    'kmSplitsMinPerKm': kmSplitsMinPerKm,
    'surfaceType': surfaceType,
    'effortScore': effortScore,
    'notes': notes,
  };

  factory JogSession.fromJson(Map<String, dynamic> json) => JogSession(
    id: json['id'] as String? ?? DateTime.now().millisecondsSinceEpoch.toString(),
    dateString: json['dateString'] as String? ?? '',
    startTime: json['startTime'] as String? ?? '',
    durationSeconds: json['durationSeconds'] as int? ?? 0,
    distanceKm: (json['distanceKm'] as num? ?? 0.0).toDouble(),
    avgPaceMinPerKm: (json['avgPaceMinPerKm'] as num? ?? 0.0).toDouble(),
    calories: json['calories'] as int? ?? 0,
    cadence: json['cadence'] as int? ?? 165,
    elevationGainMeters: json['elevationGainMeters'] as int? ?? 0,
    avgHeartRateEst: json['avgHeartRateEst'] as int? ?? 145,
    waypoints: (json['waypoints'] as List? ?? [])
        .map((w) => Waypoint.fromJson(w as Map<String, dynamic>))
        .toList(),
    kmSplitsMinPerKm: (json['kmSplitsMinPerKm'] as List? ?? [])
        .map((s) => (s as num).toDouble())
        .toList(),
    surfaceType: json['surfaceType'] as String? ?? 'Road',
    effortScore: json['effortScore'] as int? ?? 7,
    notes: json['notes'] as String? ?? '',
  );
}
