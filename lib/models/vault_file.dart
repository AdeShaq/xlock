class VaultFileItem {
  final String id;
  final String name;
  final String typeString; // 'Document', 'Tech-Pack', 'Certificate', 'ID', 'Design Asset'
  final String tag;
  final String sizeString;
  final String dateAdded;
  final String? filePath;

  VaultFileItem({
    required this.id,
    required this.name,
    required this.typeString,
    required this.tag,
    required this.sizeString,
    required this.dateAdded,
    this.filePath,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'typeString': typeString,
    'tag': tag,
    'sizeString': sizeString,
    'dateAdded': dateAdded,
    'filePath': filePath,
  };

  factory VaultFileItem.fromJson(Map<String, dynamic> json) {
    return VaultFileItem(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      typeString: json['typeString'] ?? 'Document',
      tag: json['tag'] ?? 'General',
      sizeString: json['sizeString'] ?? '1.2 MB',
      dateAdded: json['dateAdded'] ?? '',
      filePath: json['filePath'],
    );
  }

  static List<VaultFileItem> defaultVault() {
    return [];
  }
}
