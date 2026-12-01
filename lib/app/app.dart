// lib/app/app.dart
import 'package:flutter/material.dart';
import 'theme/app_theme.dart';

class DelegadoHubApp extends StatelessWidget {
  const DelegadoHubApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Delegado Hub CSIF',
      theme: AppTheme.light,
      home: Scaffold(
        appBar: AppBar(title: const Text('CSIF · Delegado Hub')),
        body: const Center(
          child: Text('Tu sindicato en la sanidad pública'),
        ),
      ),
    );
  }
}
