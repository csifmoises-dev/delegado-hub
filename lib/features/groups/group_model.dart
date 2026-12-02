class Group {
  const Group({
    required this.id,
    required this.name,
    required this.criteria,
  });

  final String id;
  final String name;

  /// categoría (labels, center, position, contract) -> valores elegidos
  final Map<String, List<String>> criteria;

  factory Group.fromJson(String id, Map<String, dynamic> json) {
    final raw = json['criteria'];
    final criteria = <String, List<String>>{};
    if (raw is Map) {
      raw.forEach((k, v) {
        if (k is String && v is List) {
          criteria[k] = v.whereType<String>().toList();
        }
      });
    }
    return Group(
      id: id,
      name: (json['name'] as String?) ?? '(sin nombre)',
      criteria: criteria,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'criteria': criteria,
      };
}
