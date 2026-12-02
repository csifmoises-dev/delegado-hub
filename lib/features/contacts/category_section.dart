import 'package:flutter/material.dart';

class CategorySection extends StatelessWidget {
  const CategorySection({super.key, required this.title, required this.counts});

  final String title;
  final Map<String, int> counts;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ExpansionTile(
        title: Text('$title (${counts.length})'),
        children: [
          for (final e in counts.entries)
            ListTile(
              dense: true,
              title: Text(e.key),
              trailing: Text('${e.value}'),
            ),
        ],
      ),
    );
  }
}
