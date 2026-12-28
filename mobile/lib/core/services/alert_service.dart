import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum TurnAlertLevel { near, called }

class AlertService {
  AlertService({
    FlutterLocalNotificationsPlugin? notificationsPlugin,
    AudioPlayer? audioPlayer,
  })  : _notifications =
            notificationsPlugin ?? FlutterLocalNotificationsPlugin(),
        _audioPlayer = audioPlayer ?? AudioPlayer();

  static const String _androidChannelId = 'queue_turn_alerts';
  static const String _androidChannelName = 'Queue Turn Alerts';
  static const String _androidChannelDesc =
      'Notifications when your queue turn is near or called.';

  final FlutterLocalNotificationsPlugin _notifications;
  final AudioPlayer _audioPlayer;
  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized || kIsWeb) return;
    try {
      const androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinSettings = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );

      await _notifications.initialize(
        const InitializationSettings(
          android: androidSettings,
          iOS: darwinSettings,
        ),
      );

      if (defaultTargetPlatform == TargetPlatform.android) {
        final androidPlugin =
            _notifications.resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin>();
        await androidPlugin?.createNotificationChannel(
          const AndroidNotificationChannel(
            _androidChannelId,
            _androidChannelName,
            description: _androidChannelDesc,
            importance: Importance.max,
          ),
        );
        await androidPlugin?.requestNotificationsPermission();
      }
      _initialized = true;
    } catch (_) {
      // Ignore initialization failures in headless/test environments
    }
  }

  Future<void> playSound(TurnAlertLevel level) async {
    try {
      final asset = level == TurnAlertLevel.called
          ? 'sounds/alert_called.wav'
          : 'sounds/alert_near.wav';
      await _audioPlayer.stop();
      await _audioPlayer.play(AssetSource(asset));
    } catch (_) {
      // Ignore audio failures when browser blocks autoplay or in tests
    }
  }

  Future<void> triggerHaptics(TurnAlertLevel level) async {
    if (kIsWeb) return;
    try {
      if (level == TurnAlertLevel.called) {
        await HapticFeedback.heavyImpact();
        await Future<void>.delayed(const Duration(milliseconds: 160));
        await HapticFeedback.heavyImpact();
        await Future<void>.delayed(const Duration(milliseconds: 160));
        await HapticFeedback.vibrate();
      } else {
        await HapticFeedback.mediumImpact();
      }
    } catch (_) {}
  }

  Future<void> showLocalNotification({
    required TurnAlertLevel level,
    required String title,
    required String body,
  }) async {
    if (kIsWeb) return;
    try {
      if (!_initialized) {
        await initialize();
      }
      final details = NotificationDetails(
        android: AndroidNotificationDetails(
          _androidChannelId,
          _androidChannelName,
          channelDescription: _androidChannelDesc,
          importance: Importance.max,
          priority: Priority.high,
          playSound: true,
          enableVibration: true,
          category: AndroidNotificationCategory.alarm,
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      );

      await _notifications.show(
        level == TurnAlertLevel.called ? 1002 : 1001,
        title,
        body,
        details,
      );
    } catch (_) {}
  }

  Future<void> notifyTurn({
    required TurnAlertLevel level,
    required String title,
    required String body,
    required bool soundEnabled,
  }) async {
    await Future.wait([
      if (soundEnabled) playSound(level),
      triggerHaptics(level),
      showLocalNotification(level: level, title: title, body: body),
    ]);
  }
}

final alertServiceProvider = Provider<AlertService>((ref) => AlertService());
