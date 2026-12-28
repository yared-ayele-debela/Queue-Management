import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';
import '../models/public_shop.dart';
import '../models/public_ticket.dart';

class PublicRepository {
  PublicRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<PublicShop> fetchShop(String slug, {String? deviceToken}) async {
    final encoded = Uri.encodeComponent(slug);
    final data = await _apiClient.get(
      '/public/shops/$encoded',
      queryParameters: deviceToken != null && deviceToken.isNotEmpty
          ? {'device_token': deviceToken}
          : null,
    );
    return PublicShop.fromJson(Map<String, dynamic>.from(data['shop'] as Map));
  }

  Future<JoinQueueResult> joinQueue({
    required String slug,
    required String name,
    required String phone,
    required int queueId,
    int? serviceId,
    int partySize = 1,
    required String dailyCode,
    required String deviceToken,
    double? lat,
    double? lng,
  }) async {
    final encoded = Uri.encodeComponent(slug);
    final payload = <String, dynamic>{
      'name': name.trim(),
      'phone': phone.trim(),
      'queue_id': queueId,
      'service_id': serviceId,
      'party_size': partySize,
      'daily_code': dailyCode.trim(),
      'device_token': deviceToken,
    };

    if (lat != null && lng != null) {
      payload['lat'] = lat;
      payload['lng'] = lng;
    }

    final data = await _apiClient.post(
      '/public/shops/$encoded/tickets',
      data: payload,
    );

    return JoinQueueResult(
      ticket: PublicTicket.fromJson(
        Map<String, dynamic>.from(data['ticket'] as Map),
      ),
      alreadyInQueue: data['already_in_queue'] == true,
    );
  }

  Future<PublicTicket> fetchTicket(String ticketUuid) async {
    final encoded = Uri.encodeComponent(ticketUuid);
    final data = await _apiClient.get('/public/tickets/$encoded');
    return PublicTicket.fromJson(
      Map<String, dynamic>.from(data['ticket'] as Map),
    );
  }

  Future<PublicTicket> cancelTicket(
    String ticketUuid, {
    String? deviceToken,
  }) async {
    final encoded = Uri.encodeComponent(ticketUuid);
    final data = await _apiClient.post(
      '/public/tickets/$encoded/cancel',
      data: deviceToken != null && deviceToken.isNotEmpty
          ? {'device_token': deviceToken}
          : <String, dynamic>{},
    );
    return PublicTicket.fromJson(
      Map<String, dynamic>.from(data['ticket'] as Map),
    );
  }
}

final publicRepositoryProvider = Provider<PublicRepository>((ref) {
  return PublicRepository(ref.watch(apiClientProvider));
});
