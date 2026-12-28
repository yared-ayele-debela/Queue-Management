import 'enums.dart';
import 'public_ticket.dart';

class StaffShop {
  const StaffShop({
    required this.id,
    required this.name,
    required this.slug,
    required this.type,
    required this.timezone,
    this.address,
    this.dailyCode,
    this.dailyCodeDate,
    required this.noShowMinutes,
    required this.notifyBeforeCount,
    required this.status,
    required this.smsEnabled,
  });

  final int id;
  final String name;
  final String slug;
  final ShopType type;
  final String timezone;
  final String? address;
  final String? dailyCode;
  final String? dailyCodeDate;
  final int noShowMinutes;
  final int notifyBeforeCount;
  final ShopStatus status;
  final bool smsEnabled;

  factory StaffShop.fromJson(Map<String, dynamic> json) {
    return StaffShop(
      id: (json['id'] as num).toInt(),
      name: json['name']?.toString() ?? '',
      slug: json['slug']?.toString() ?? '',
      type: ShopType.fromString(json['type']?.toString()),
      timezone: json['timezone']?.toString() ?? 'UTC',
      address: json['address']?.toString(),
      dailyCode: json['daily_code']?.toString(),
      dailyCodeDate: json['daily_code_date']?.toString(),
      noShowMinutes: (json['no_show_minutes'] as num?)?.toInt() ?? 5,
      notifyBeforeCount: (json['notify_before_count'] as num?)?.toInt() ?? 1,
      status: ShopStatus.fromString(json['status']?.toString()),
      smsEnabled: json['sms_enabled'] == true,
    );
  }
}

class StaffUser {
  const StaffUser({
    required this.id,
    required this.shopId,
    required this.name,
    required this.email,
    required this.role,
    this.shop,
  });

  final int id;
  final int? shopId;
  final String name;
  final String email;
  final UserRole role;
  final StaffShop? shop;

  StaffUser copyWith({StaffShop? shop}) {
    return StaffUser(
      id: id,
      shopId: shopId,
      name: name,
      email: email,
      role: role,
      shop: shop ?? this.shop,
    );
  }

  factory StaffUser.fromJson(Map<String, dynamic> json) {
    return StaffUser(
      id: (json['id'] as num).toInt(),
      shopId: (json['shop_id'] as num?)?.toInt(),
      name: json['name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      role: UserRole.fromString(json['role']?.toString()),
      shop: json['shop'] is Map
          ? StaffShop.fromJson(Map<String, dynamic>.from(json['shop']))
          : null,
    );
  }
}

class StaffService {
  const StaffService({
    required this.id,
    required this.shopId,
    required this.name,
    required this.avgDurationMinutes,
    required this.isActive,
  });

  final int id;
  final int shopId;
  final String name;
  final int avgDurationMinutes;
  final bool isActive;

  factory StaffService.fromJson(Map<String, dynamic> json) {
    return StaffService(
      id: (json['id'] as num).toInt(),
      shopId: (json['shop_id'] as num?)?.toInt() ?? 0,
      name: json['name']?.toString() ?? '',
      avgDurationMinutes: (json['avg_duration_minutes'] as num?)?.toInt() ?? 15,
      isActive: json['is_active'] == true,
    );
  }
}

class StaffTicket {
  const StaffTicket({
    required this.id,
    required this.uuid,
    required this.shopId,
    required this.queueId,
    this.serviceId,
    required this.ticketNumber,
    required this.sortOrder,
    required this.customerName,
    this.customerPhone,
    required this.partySize,
    required this.status,
    required this.isWalkIn,
    this.notes,
    this.joinedAt,
    this.calledAt,
    this.startedAt,
    this.completedAt,
    this.service,
  });

  final int id;
  final String uuid;
  final int shopId;
  final int queueId;
  final int? serviceId;
  final int ticketNumber;
  final int sortOrder;
  final String customerName;
  final String? customerPhone;
  final int partySize;
  final TicketStatus status;
  final bool isWalkIn;
  final String? notes;
  final DateTime? joinedAt;
  final DateTime? calledAt;
  final DateTime? startedAt;
  final DateTime? completedAt;
  final TicketServiceSummary? service;

  factory StaffTicket.fromJson(Map<String, dynamic> json) {
    return StaffTicket(
      id: (json['id'] as num).toInt(),
      uuid: json['uuid']?.toString() ?? '',
      shopId: (json['shop_id'] as num?)?.toInt() ?? 0,
      queueId: (json['queue_id'] as num?)?.toInt() ?? 0,
      serviceId: (json['service_id'] as num?)?.toInt(),
      ticketNumber: (json['ticket_number'] as num?)?.toInt() ?? 0,
      sortOrder: (json['sort_order'] as num?)?.toInt() ?? 0,
      customerName: json['customer_name']?.toString() ?? '',
      customerPhone: json['customer_phone']?.toString(),
      partySize: (json['party_size'] as num?)?.toInt() ?? 1,
      status: TicketStatus.fromString(json['status']?.toString()),
      isWalkIn: json['is_walk_in'] == true,
      notes: json['notes']?.toString(),
      joinedAt: _parseDate(json['joined_at']),
      calledAt: _parseDate(json['called_at']),
      startedAt: _parseDate(json['started_at']),
      completedAt: _parseDate(json['completed_at']),
      service: json['service'] is Map
          ? TicketServiceSummary.fromJson(
              Map<String, dynamic>.from(json['service']),
            )
          : null,
    );
  }

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString());
  }
}

class StaffQueue {
  const StaffQueue({
    required this.id,
    required this.shopId,
    required this.name,
    required this.isActive,
    required this.tickets,
  });

  final int id;
  final int shopId;
  final String name;
  final bool isActive;
  final List<StaffTicket> tickets;

  List<StaffTicket> get inServiceTickets =>
      tickets.where((t) => t.status == TicketStatus.inService).toList();

  List<StaffTicket> get calledTickets =>
      tickets.where((t) => t.status == TicketStatus.called).toList();

  List<StaffTicket> get waitingTickets =>
      tickets.where((t) => t.status == TicketStatus.waiting).toList();

  factory StaffQueue.fromJson(Map<String, dynamic> json) {
    final ticketList = (json['tickets'] as List<dynamic>? ?? [])
        .whereType<Map>()
        .map((e) => StaffTicket.fromJson(Map<String, dynamic>.from(e)))
        .toList();

    return StaffQueue(
      id: (json['id'] as num).toInt(),
      shopId: (json['shop_id'] as num?)?.toInt() ?? 0,
      name: json['name']?.toString() ?? '',
      isActive: json['is_active'] == true,
      tickets: ticketList,
    );
  }
}

class StaffDashboardSnapshot {
  const StaffDashboardSnapshot({
    required this.shop,
    required this.queues,
    required this.services,
  });

  final StaffShop shop;
  final List<StaffQueue> queues;
  final List<StaffService> services;

  factory StaffDashboardSnapshot.fromJson(Map<String, dynamic> json) {
    return StaffDashboardSnapshot(
      shop: StaffShop.fromJson(Map<String, dynamic>.from(json['shop'] as Map)),
      queues: (json['queues'] as List<dynamic>? ?? [])
          .whereType<Map>()
          .map((e) => StaffQueue.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      services: (json['services'] as List<dynamic>? ?? [])
          .whereType<Map>()
          .map((e) => StaffService.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}

class StaffAuthResult {
  const StaffAuthResult({required this.token, required this.user});

  final String token;
  final StaffUser user;
}
