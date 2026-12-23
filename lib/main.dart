// lib/main.dart
import 'package:flutter/foundation.dart'
    show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'app/app_reload.dart';
import 'core/firebase/firebase_init.dart';
import 'features/census/save_alert.dart';
import 'features/census/save_queue.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS)) {
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }
  await initFirebase();
  SaveQueue.instance.onError = mostrarFalloGuardado;
  runApp(const RestartScope(child: App()));
}
