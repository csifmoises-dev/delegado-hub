// lib/features/inbox/keep_alive.dart
import 'package:flutter/foundation.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';

@pragma('vm:entry-point')
void keepAliveCallback() {
  FlutterForegroundTask.setTaskHandler(_IdleHandler());
}

/// No hace nada: solo mantiene vivo el proceso mientras hay envíos.
class _IdleHandler extends TaskHandler {
  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {}

  @override
  void onRepeatEvent(DateTime timestamp) {}

  @override
  Future<void> onDestroy(DateTime timestamp, bool isTimeout) async {}
}

/// Servicio en primer plano (solo Android) mientras haya envíos en curso.
class KeepAlive {
  static bool _inited = false;
  static bool _on = false;

  static bool get _supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static void _init() {
    if (_inited) return;
    FlutterForegroundTask.init(
      androidNotificationOptions: AndroidNotificationOptions(
        channelId: 'delegado_hub_envio',
        channelName: 'Envío automático',
        channelImportance: NotificationChannelImportance.LOW,
        priority: NotificationPriority.LOW,
      ),
      iosNotificationOptions: const IOSNotificationOptions(),
      foregroundTaskOptions: ForegroundTaskOptions(
        eventAction: ForegroundTaskEventAction.nothing(),
        allowWakeLock: true,
        allowWifiLock: true,
      ),
    );
    _inited = true;
  }

  static Future<void> sync(bool needed) async {
    if (!_supported) return;
    try {
      _init();
      if (needed && !_on) {
        final perm = await FlutterForegroundTask.checkNotificationPermission();
        if (perm != NotificationPermission.granted) {
          await FlutterForegroundTask.requestNotificationPermission();
        }
        if (!await FlutterForegroundTask.isIgnoringBatteryOptimizations) {
          await FlutterForegroundTask.requestIgnoreBatteryOptimization();
        }
        await FlutterForegroundTask.startService(
          serviceId: 4242,
          notificationTitle: 'Delegado Hub',
          notificationText: 'Enviando carteles...',
          callback: keepAliveCallback,
        );
        _on = true;
      } else if (!needed && _on) {
        await FlutterForegroundTask.stopService();
        _on = false;
      }
    } catch (_) {
      // sin servicio, el envio sigue mientras la app este en primer plano
    }
  }
}