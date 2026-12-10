// lib/features/groups/group_model.dart
import 'group_renames.dart';

class Group {
  const Group({
    required this.id,
    required this.name,
    this.areas = const [],
    this.centers = const [],
    this.categories = const [],
    this.links = const [],
    this.telegramChatId = '',
    this.inviteLink = '',
    this.legacy = false,
  });

  final String id;
  final String name;

  /// Ámbito: Hospitalaria o Primaria (vacío = cualquiera).
  final List<String> areas;

  /// Centros del censo AGS Sur (vacío = cualquiera).
  final List<String> centers;

  /// Categorías del censo, principal o secundaria (vacío = cualquiera).
  final List<String> categories;

  /// Vinculaciones del censo: FIJO, INTERINO, DESEMPLEADO... (vacío = cualquiera).
  final List<String> links;

  /// ID del canal de Telegram (ej: -1001234567890 o @micanal)
  final String telegramChatId;

  /// Enlace de invitación del canal (ej: https://t.me/+abc...)
  final String inviteLink;

  /// Guardado con el formato antiguo: no recibe a nadie hasta guardarlo de nuevo.
  final bool legacy;

  /// Sin filtros: incluye a todos los afiliados activos.
  bool get coversAll =>
      !legacy &&
      areas.isEmpty &&
      centers.isEmpty &&
      categories.isEmpty &&
      links.isEmpty;

  factory Group.fromJson(String id, Map<String, dynamic> json) {
    List<String> strings(dynamic v) =>
        v is List ? v.whereType<String>().toList() : <String>[];
    final old =
        json.containsKey('criteria') &&
        !json.containsKey('categories') &&
        !json.containsKey('centers');
    return Group(
      id: id,
      name: (json['name'] as String?) ?? '(sin nombre)',
      areas: strings(json['areas']),
      centers: strings(json['centers']),
      categories: renameCategories(strings(json['categories'])),
      links: strings(json['links']),
      telegramChatId: (json['telegramChatId'] as String?) ?? '',
      inviteLink: (json['inviteLink'] as String?) ?? '',
      legacy: old,
    );
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    'areas': areas,
    'centers': centers,
    'categories': categories,
    'links': links,
    'telegramChatId': telegramChatId,
    'inviteLink': inviteLink,
  };
}