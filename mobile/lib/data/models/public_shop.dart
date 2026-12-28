import 'enums.dart';

class PublicQueueItem {
  const PublicQueueItem({
    required this.id,
    required this.name,
    required this.waitingCount,
  });

  final int id;
  final String name;
  final int waitingCount;

  factory PublicQueueItem.fromJson(Map<String, dynamic> json) {
    return PublicQueueItem(
      id: (json['id'] as num).toInt(),
      name: json['name']?.toString() ?? '',
      waitingCount: (json['waiting_count'] as num?)?.toInt() ?? 0,
    );
  }
}

class PublicServiceItem {
  const PublicServiceItem({
    required this.id,
    required this.name,
    required this.avgDurationMinutes,
  });

  final int id;
  final String name;
  final int avgDurationMinutes;

  factory PublicServiceItem.fromJson(Map<String, dynamic> json) {
    return PublicServiceItem(
      id: (json['id'] as num).toInt(),
      name: json['name']?.toString() ?? '',
      avgDurationMinutes: (json['avg_duration_minutes'] as num?)?.toInt() ?? 15,
    );
  }
}

class PublicShop {
  const PublicShop({
    required this.id,
    required this.name,
    required this.slug,
    required this.type,
    required this.timezone,
    this.address,
    required this.noShowMinutes,
    required this.status,
    required this.acceptingTickets,
    required this.hasLocation,
    this.activeTicketUuid,
    required this.queues,
    required this.services,
  });

  final int id;
  final String name;
  final String slug;
  final ShopType type;
  final String timezone;
  final String? address;
  final int noShowMinutes;
  final ShopStatus status;
  final bool acceptingTickets;
  final bool hasLocation;
  final String? activeTicketUuid;
  final List<PublicQueueItem> queues;
  final List<PublicServiceItem> services;

  factory PublicShop.fromJson(Map<String, dynamic> json) {
    final queuesList = (json['queues'] as List<dynamic>? ?? [])
        .whereType<Map>()
        .map((e) => PublicQueueItem.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    final servicesList = (json['services'] as List<dynamic>? ?? [])
        .whereType<Map>()
        .map((e) => PublicServiceItem.fromJson(Map<String, dynamic>.from(e)))
        .toList();

    return PublicShop(
      id: (json['id'] as num).toInt(),
      name: json['name']?.toString() ?? '',
      slug: json['slug']?.toString() ?? '',
      type: ShopType.fromString(json['type']?.toString()),
      timezone: json['timezone']?.toString() ?? 'UTC',
      address: json['address']?.toString(),
      noShowMinutes: (json['no_show_minutes'] as num?)?.toInt() ?? 5,
      status: ShopStatus.fromString(json['status']?.toString()),
      acceptingTickets: json['accepting_tickets'] == true,
      hasLocation: json['has_location'] == true,
      activeTicketUuid: json['active_ticket_uuid']?.toString(),
      queues: queuesList,
      services: servicesList,
    );
  }
}
