// lib/features/census/census_page.dart
import 'package:flutter/material.dart';

class CensusPage extends StatelessWidget {
  const CensusPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Censo')),
      body: const Center(
        child: Text('Censo: próximamente (carga de Excel).'),
      ),
    );
  }
}
