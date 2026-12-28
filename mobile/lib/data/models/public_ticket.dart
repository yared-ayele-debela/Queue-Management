import 'enums.dart';

class TicketShopSummary {
  const TicketShopSummary({
    required this.name,
    required this.slug,
    required this.type,
    required this.noShowMinutes,
    required this.notifyBeforeCount,
  });

  final String name;
  final String slug;
  final ShopType type;
  final int noShowMinutes;
  final int notifyBeforeCount;

  factory TicketShopSummary.fromJson(Map<String, dynamic> json) {
    return TicketShopSummary(
      name: json['name']?.toString() ?? '',
      slug: json['slug']?.toString() ?? '',
      type: ShopType.fromString(json['type']?.toString()),
      noShowMinutes: (json['no_show_minutes'] as num?)?.toInt() ?? 5,
      notifyBeforeCount: (json['notify_before_count'] as num?)?.toInt() ?? 1,
    );
  }
}

class TicketQueueSummary {
  const TicketQueueSummary({required this.id, required this.name});

  final int id;
  final String name;

  factory TicketQueueSummary.fromJson(Map<String, dynamic> json) {
    return TicketQueueSummary(
      id: (json['id'] as num).toInt(),
      name: json['name']?.toString() ?? '',
    );
  }
}

class TicketServiceSummary {
  const TicketServiceSummary({
    required this.id,
    required this.name,
    required this.avgDurationMinutes,
  });

  final int id;
  final String name;
  final int avgDurationMinutes;

  factory TicketServiceSummary.fromJson(Map<String, dynamic> json) {
    return TicketServiceSummary(
      id: (json['id'] as num).toInt(),
      name: json['name']?.toString() ?? '',
      avgDurationMinutes: (json['avg_duration_minutes'] as num?)?.toInt() ?? 15,
    );
  }
}

class PublicTicket {
  const PublicTicket({
    required this.uuid,
    required this.ticketNumber,
    required this.status,
    required this.customerName,
    required this.partySize,
    this.position,
    this.waitingAhead,
    this.estimatedWaitMinutes,
    required this.canCancel,
    this.joinedAt,
    this.calledAt,
    this.startedAt,
    this.completedAt,
    this.shop,
    this.queue,
    this.service,
  });

  final String uuid;
  final int ticketNumber;
  final TicketStatus status;
  final String customerName;
  final int partySize;
  final int? position;
  final int? waitingAhead;
  final int? estimatedWaitMinutes;
  final bool canCancel;
  final DateTime? joinedAt;
  final DateTime? calledAt;
  final DateTime? startedAt;
  final DateTime? completedAt;
  final TicketShopSummary? shop;
  final TicketQueueSummary? queue;
  final TicketServiceSummary? service;

  bool get isActive => status.isActive;

  factory PublicTicket.fromJson(Map<String, dynamic> json) {
    return PublicTicket(
      uuid: json['uuid']?.toString() ?? '',
      ticketNumber: (json['ticket_number'] as num?)?.toInt() ?? 0,
      status: TicketStatus.fromString(json['status']?.toString()),
      customerName: json['customer_name']?.toString() ?? '',
      partySize: (json['party_size'] as num?)?.toInt() ?? 1,
      position: (json['position'] as num?)?.toInt(),
      waitingAhead: (json['waiting_ahead'] as num?)?.toInt(),
      estimatedWaitMinutes: (json['estimated_wait_minutes'] as num?)?.toInt(),
      canCancel: json['can_cancel'] == true,
      joinedAt: _parseDate(json['joined_at']),
      calledAt: _parseDate(json['called_at']),
      startedAt: _parseDate(json['started_at']),
      completedAt: _parseDate(json['completed_at']),
      shop: json['shop'] is Map
          ? TicketShopSummary.fromJson(Map<String, dynamic>.from(json['shop']))
          : null,
      queue: json['queue'] is Map
          ? TicketQueueSummary.fromJson(
              Map<String, dynamic>.from(json['queue']),
            )
          : null,
      service: json['service'] is Map
          ? TicketServiceSummary.fromJson(
              Map<String, dynamic>.from(json['service']),
            )
          : null,
    );
  }

  /// Merges partial real-time payloads sent by Laravel's `TicketUpdated` event.
  PublicTicket mergeRealtime(Map<String, dynamic> payload) {
    return PublicTicket(
      uuid: payload['uuid']?.toString() ?? uuid,
      ticketNumber:
          (payload['ticket_number'] as num?)?.toInt() ?? ticketNumber,
      status: payload.containsKey('status')
          ? TicketStatus.fromString(payload['status']?.toString())
          : status,
      customerName: customerName,
      partySize: partySize,
      position: payload.containsKey('position')
          ? (payload['position'] as num?)?.toInt()
          : position,
      waitingAhead: payload.containsKey('waiting_ahead')
          ? (payload['waiting_ahead'] as num?)?.toInt()
          : waitingAhead,
      estimatedWaitMinutes: payload.containsKey('estimated_wait_minutes')
          ? (payload['estimated_wait_minutes'] as num?)?.toInt()
          : estimatedWaitMinutes,
      canCancel: payload.containsKey('can_cancel')
          ? payload['can_cancel'] == true
          : canCancel,
      joinedAt: joinedAt,
      calledAt: payload.containsKey('called_at')
          ? _parseDate(payload['called_at'])
          : calledAt,
      startedAt: payload.containsKey('started_at')
          ? _parseDate(payload['started_at'])
          : startedAt,
      completedAt: payload.containsKey('completed_at')
          ? _parseDate(payload['completed_at'])
          : completedAt,
      shop: shop,
      queue: queue,
      service: service,
    );
  }

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString());
  }
}

class JoinQueueResult {
  const JoinQueueResult({
    required this.ticket,
    required this.alreadyInQueue,
  });

  final PublicTicket ticket;
  final bool alreadyInQueue;
}
