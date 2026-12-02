class Contact {
  const Contact({
    required this.name,
    required this.labels,
    this.center,
    this.position,
    this.contract,
  });

  final String name;
  final List<String> labels;
  final String? center;
  final String? position;
  final String? contract;
}
