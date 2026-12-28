import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';
import '../models/staff_models.dart';

class StaffRepository {
  StaffRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<StaffAuthResult> registerOwner({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
    required String shopName,
    String? shopSlug,
    required String shopType,
    String timezone = 'UTC',
    String? address,
    List<Map<String, dynamic>> queues = const [],
    List<Map<String, dynamic>> services = const [],
  }) async {
    final data = await _apiClient.post(
      '/staff/register',
      data: {
        'name': name.trim(),
        'email': email.trim(),
        'password': password,
        'password_confirmation': passwordConfirmation,
        'shop_name': shopName.trim(),
        'shop_slug':
            shopSlug != null && shopSlug.trim().isNotEmpty ? shopSlug.trim() : null,
        'shop_type': shopType,
        'timezone': timezone,
        'address':
            address != null && address.trim().isNotEmpty ? address.trim() : null,
        'queues': queues,
        'services': services,
      },
    );

    return StaffAuthResult(
      token: data['token'].toString(),
      user: StaffUser.fromJson(Map<String, dynamic>.from(data['user'] as Map)),
    );
  }

  Future<StaffAuthResult> login({
    required String email,
    required String password,
    String deviceName = 'flutter-app',
  }) async {
    final data = await _apiClient.post(
      '/staff/login',
      data: {
        'email': email.trim(),
        'password': password,
        'device_name': deviceName,
      },
    );

    return StaffAuthResult(
      token: data['token'].toString(),
      user: StaffUser.fromJson(Map<String, dynamic>.from(data['user'] as Map)),
    );
  }

  Future<void> logout() async {
    await _apiClient.post('/staff/logout', auth: true);
  }

  Future<StaffUser> fetchMe() async {
    final data = await _apiClient.get('/staff/me', auth: true);
    return StaffUser.fromJson(Map<String, dynamic>.from(data['user'] as Map));
  }

  Future<StaffDashboardSnapshot> fetchDashboard() async {
    final data = await _apiClient.get('/staff/dashboard', auth: true);
    return StaffDashboardSnapshot.fromJson(data);
  }

  Future<StaffShop> updateShop(Map<String, dynamic> payload) async {
    final data = await _apiClient.patch('/staff/shop', auth: true, data: payload);
    return StaffShop.fromJson(Map<String, dynamic>.from(data['shop'] as Map));
  }

  Future<StaffShop> regenerateDailyCode() async {
    final data = await _apiClient.post('/staff/shop/daily-code', auth: true);
    return StaffShop.fromJson(Map<String, dynamic>.from(data['shop'] as Map));
  }

  Future<StaffQueue> createQueue({
    required String name,
    bool isActive = true,
  }) async {
    final data = await _apiClient.post(
      '/staff/queues',
      auth: true,
      data: {'name': name.trim(), 'is_active': isActive},
    );
    return StaffQueue.fromJson(Map<String, dynamic>.from(data['queue'] as Map));
  }

  Future<StaffQueue> updateQueue(
    int queueId, {
    String? name,
    bool? isActive,
  }) async {
    final payload = <String, dynamic>{};
    if (name != null) payload['name'] = name.trim();
    if (isActive != null) payload['is_active'] = isActive;

    final data = await _apiClient.patch(
      '/staff/queues/$queueId',
      auth: true,
      data: payload,
    );
    return StaffQueue.fromJson(Map<String, dynamic>.from(data['queue'] as Map));
  }

  Future<void> deleteQueue(int queueId) async {
    await _apiClient.delete('/staff/queues/$queueId', auth: true);
  }

  Future<StaffService> createService({
    required String name,
    required int avgDurationMinutes,
    bool isActive = true,
  }) async {
    final data = await _apiClient.post(
      '/staff/services',
      auth: true,
      data: {
        'name': name.trim(),
        'avg_duration_minutes': avgDurationMinutes,
        'is_active': isActive,
      },
    );
    return StaffService.fromJson(
      Map<String, dynamic>.from(data['service'] as Map),
    );
  }

  Future<StaffService> updateService(
    int serviceId, {
    String? name,
    int? avgDurationMinutes,
    bool? isActive,
  }) async {
    final payload = <String, dynamic>{};
    if (name != null) payload['name'] = name.trim();
    if (avgDurationMinutes != null) {
      payload['avg_duration_minutes'] = avgDurationMinutes;
    }
    if (isActive != null) payload['is_active'] = isActive;

    final data = await _apiClient.patch(
      '/staff/services/$serviceId',
      auth: true,
      data: payload,
    );
    return StaffService.fromJson(
      Map<String, dynamic>.from(data['service'] as Map),
    );
  }

  Future<void> deleteService(int serviceId) async {
    await _apiClient.delete('/staff/services/$serviceId', auth: true);
  }

  Future<StaffTicket> addWalkIn({
    required int queueId,
    int? serviceId,
    required String customerName,
    String? customerPhone,
    int partySize = 1,
    String? notes,
  }) async {
    final data = await _apiClient.post(
      '/staff/tickets/walk-in',
      auth: true,
      data: {
        'queue_id': queueId,
        'service_id': serviceId,
        'customer_name': customerName.trim(),
        'customer_phone': customerPhone != null && customerPhone.trim().isNotEmpty
            ? customerPhone.trim()
            : null,
        'party_size': partySize,
        'notes': notes != null && notes.trim().isNotEmpty ? notes.trim() : null,
      },
    );
    return StaffTicket.fromJson(
      Map<String, dynamic>.from(data['ticket'] as Map),
    );
  }

  Future<StaffTicket> callNext(int queueId) async {
    final data = await _apiClient.post(
      '/staff/queues/$queueId/call-next',
      auth: true,
    );
    return StaffTicket.fromJson(
      Map<String, dynamic>.from(data['ticket'] as Map),
    );
  }

  Future<StaffTicket> startTicket(int ticketId) async {
    final data = await _apiClient.post(
      '/staff/tickets/$ticketId/start',
      auth: true,
    );
    return StaffTicket.fromJson(
      Map<String, dynamic>.from(data['ticket'] as Map),
    );
  }

  Future<StaffTicket> completeTicket(int ticketId) async {
    final data = await _apiClient.post(
      '/staff/tickets/$ticketId/done',
      auth: true,
    );
    return StaffTicket.fromJson(
      Map<String, dynamic>.from(data['ticket'] as Map),
    );
  }

  Future<StaffTicket> skipTicket(int ticketId) async {
    final data = await _apiClient.post(
      '/staff/tickets/$ticketId/skip',
      auth: true,
    );
    return StaffTicket.fromJson(
      Map<String, dynamic>.from(data['ticket'] as Map),
    );
  }

  Future<StaffTicket> moveBackTicket(int ticketId, {int positions = 2}) async {
    final data = await _apiClient.post(
      '/staff/tickets/$ticketId/move-back',
      auth: true,
      data: {'positions': positions},
    );
    return StaffTicket.fromJson(
      Map<String, dynamic>.from(data['ticket'] as Map),
    );
  }

  Future<StaffTicket> removeTicket(int ticketId) async {
    final data = await _apiClient.delete(
      '/staff/tickets/$ticketId',
      auth: true,
    );
    return StaffTicket.fromJson(
      Map<String, dynamic>.from(data['ticket'] as Map),
    );
  }
}

final staffRepositoryProvider = Provider<StaffRepository>((ref) {
  return StaffRepository(ref.watch(apiClientProvider));
});
