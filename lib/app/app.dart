// lib/app/app.dart
import 'package:material_ui/material_ui.dart';

import '../features/census/save_alert.dart';
import 'auth_gate.dart';
import 'theme/app_theme.dart';
import 'update_gate.dart';

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: appNavigatorKey,
      title: 'CSIF Delegado Hub',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      // Todo el texto de la app se puede seleccionar y copiar.
      builder: (context, child) => Overlay(
        initialEntries: [
          OverlayEntry(
            builder: (_) => UpdateGate(
              child: SelectionArea(child: child ?? const SizedBox()),
            ),
          ),
        ],
      ),
      home: const AuthGate(),
    );
  }
}
