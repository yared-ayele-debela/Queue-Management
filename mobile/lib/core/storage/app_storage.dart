import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

class AppStorage {
  AppStorage({
    FlutterSecureStorage? secureStorage,
    Uuid? uuid,
  })  : _secureStorage = secureStorage ?? const FlutterSecureStorage(),
        _uuid = uuid ?? const Uuid();

  static const String _staffTokenKey = 'vq_staff_token';
  static const String _deviceTokenKey = 'vq_device_token';
  static const String _recentTicketKey = 'vq_recent_ticket_uuid';
  static const String _recentShopSlugKey = 'vq_recent_shop_slug';
  static const String _soundEnabledKey = 'vq_sound_enabled';

  final FlutterSecureStorage _secureStorage;
  final Uuid _uuid;

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  Future<String?> getStaffToken() async {
    if (!kIsWeb) {
      try {
        final token = await _secureStorage.read(key: _staffTokenKey);
        if (token != null && token.isNotEmpty) return token;
      } catch (_) {
        // Fall back to SharedPreferences if secure storage fails on a device
      }
    }
    final prefs = await _prefs;
    return prefs.getString(_staffTokenKey);
  }

  Future<void> saveStaffToken(String token) async {
    if (!kIsWeb) {
      try {
        await _secureStorage.write(key: _staffTokenKey, value: token);
      } catch (_) {
        // Fall through to preferences fallback
      }
    }
    final prefs = await _prefs;
    await prefs.setString(_staffTokenKey, token);
  }

  Future<void> clearStaffToken() async {
    if (!kIsWeb) {
      try {
        await _secureStorage.delete(key: _staffTokenKey);
      } catch (_) {}
    }
    final prefs = await _prefs;
    await prefs.remove(_staffTokenKey);
  }

  Future<String> getOrCreateDeviceToken() async {
    final prefs = await _prefs;
    final existing = prefs.getString(_deviceTokenKey);
    if (existing != null && existing.isNotEmpty) {
      return existing;
    }
    final created = _uuid.v4();
    await prefs.setString(_deviceTokenKey, created);
    return created;
  }

  Future<void> saveShopTicketUuid(String slug, String ticketUuid) async {
    final prefs = await _prefs;
    await prefs.setString('vq_ticket_$slug', ticketUuid);
    await prefs.setString(_recentTicketKey, ticketUuid);
    await prefs.setString(_recentShopSlugKey, slug);
  }

  Future<void> clearShopTicketUuid(String slug) async {
    final prefs = await _prefs;
    final existing = prefs.getString('vq_ticket_$slug');
    await prefs.remove('vq_ticket_$slug');
    if (existing != null && prefs.getString(_recentTicketKey) == existing) {
      await prefs.remove(_recentTicketKey);
      await prefs.remove(_recentShopSlugKey);
    }
  }

  Future<({String ticketUuid, String? shopSlug})?> getRecentActiveTicket() async {
    final prefs = await _prefs;
    final ticketUuid = prefs.getString(_recentTicketKey);
    if (ticketUuid == null || ticketUuid.isEmpty) return null;
    return (
      ticketUuid: ticketUuid,
      shopSlug: prefs.getString(_recentShopSlugKey),
    );
  }

  Future<void> clearRecentActiveTicket() async {
    final prefs = await _prefs;
    await prefs.remove(_recentTicketKey);
    await prefs.remove(_recentShopSlugKey);
  }

  Future<bool> getSoundAlertsEnabled() async {
    final prefs = await _prefs;
    return prefs.getBool(_soundEnabledKey) ?? true;
  }

  Future<void> setSoundAlertsEnabled(bool enabled) async {
    final prefs = await _prefs;
    await prefs.setBool(_soundEnabledKey, enabled);
  }
}

final appStorageProvider = Provider<AppStorage>((ref) => AppStorage());
