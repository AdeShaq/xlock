class NextDayToDoItem {
  final String id;
  String text;
  bool isCompleted;

  NextDayToDoItem({
    required this.id,
    required this.text,
    this.isCompleted = false,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'text': text,
    'isCompleted': isCompleted,
  };

  factory NextDayToDoItem.fromJson(Map<String, dynamic> json) => NextDayToDoItem(
    id: json['id'] ?? '',
    text: json['text'] ?? '',
    isCompleted: json['isCompleted'] ?? false,
  );
}

class NextDayToDoList {
  final String targetDateString; // YYYY-MM-DD for the day the To-Dos are for
  final String createdTimestamp; // ISO timestamp when filled
  final List<NextDayToDoItem> items;

  NextDayToDoList({
    required this.targetDateString,
    required this.createdTimestamp,
    required this.items,
  });

  bool get isAllCompleted => items.isNotEmpty && items.every((i) => i.isCompleted);

  int get uncompletedCount => items.where((i) => !i.isCompleted).length;

  Map<String, dynamic> toJson() => {
    'targetDateString': targetDateString,
    'createdTimestamp': createdTimestamp,
    'items': items.map((i) => i.toJson()).toList(),
  };

  factory NextDayToDoList.fromJson(Map<String, dynamic> json) => NextDayToDoList(
    targetDateString: json['targetDateString'] ?? '',
    createdTimestamp: json['createdTimestamp'] ?? '',
    items: (json['items'] as List? ?? [])
        .map((i) => NextDayToDoItem.fromJson(Map<String, dynamic>.from(i)))
        .toList(),
  );
}
