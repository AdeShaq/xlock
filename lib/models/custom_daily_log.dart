class CustomDailyLog {
  final String id;
  final String dateString;
  final String timeString;
  final String actuallyDid;
  final String planNow;

  CustomDailyLog({
    required this.id,
    required this.dateString,
    required this.timeString,
    required this.actuallyDid,
    required this.planNow,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'dateString': dateString,
        'timeString': timeString,
        'actuallyDid': actuallyDid,
        'planNow': planNow,
      };

  factory CustomDailyLog.fromJson(Map<String, dynamic> json) => CustomDailyLog(
        id: json['id'] as String,
        dateString: json['dateString'] as String,
        timeString: json['timeString'] as String,
        actuallyDid: json['actuallyDid'] as String,
        planNow: json['planNow'] as String,
      );
}
