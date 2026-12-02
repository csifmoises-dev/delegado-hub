// lib/features/groups/group_model.dart

class Group {
  const Group({
    required this.id,
    required this.name,
    required this.criteria,
    this.telegramChatId = '',
    this.inviteLink = '',
    this.tags = const [],
    this.synonyms = const [],
  });

  final String id;
  final String name;

  /// categoría (labels, center, position, contract) -> valores elegidos
  final Map<String, List<String>> criteria;

  /// ID del canal de Telegram (ej: -1001234567890 o @micanal)
  final String telegramChatId;

  /// Enlace de invitación del canal (ej: https://t.me/+abc...)
  final String inviteLink;

  /// Etiquetas de envío, sin # (ej: valme, tcae)
  final List<String> tags;

  /// Palabras o frases que, si aparecen en un cartel, proponen este grupo
  final List<String> synonyms;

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
    List<String> strings(dynamic v) =>
        v is List ? v.whereType<String>().toList() : <String>[];
    return Group(
      id: id,
      name: (json['name'] as String?) ?? '(sin nombre)',
      criteria: criteria,
      telegramChatId: (json['telegramChatId'] as String?) ?? '',
      inviteLink: (json['inviteLink'] as String?) ?? '',
      tags: strings(json['tags']),
      synonyms: strings(json['synonyms']),
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'criteria': criteria,
        'telegramChatId': telegramChatId,
        'inviteLink': inviteLink,
        'tags': tags,
        'synonyms': synonyms,
      };
}