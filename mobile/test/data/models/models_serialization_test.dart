import 'package:flutter_test/flutter_test.dart';
import 'package:virtual_queue_mobile/data/models/enums.dart';
import 'package:virtual_queue_mobile/data/models/public_shop.dart';
import 'package:virtual_queue_mobile/data/models/public_ticket.dart';
import 'package:virtual_queue_mobile/data/models/staff_models.dart';

void main() {
  group('Laravel API Model Serialization', () {
    test('parses PublicShopResource payload', () {
      final shop = PublicShop.fromJson({
        'id': 1,
        'name': 'Classic Cuts Barbershop',
        'slug': 'classic-cuts',
        'type': 'barbershop',
        'timezone': 'UTC',
        'address': '123 Main St',
        'no_show_minutes': 5,
        'status': 'active',
        'accepting_tickets': true,
        'has_location': true,
        'active_ticket_uuid': null,
        'queues': [
          {'id': 10, 'name': 'Chair 1', 'waiting_count': 3},
        ],
        'services': [
          {'id': 20, 'name': 'Classic Haircut', 'avg_duration_minutes': 30},
        ],
      });

      expect(shop.name, 'Classic Cuts Barbershop');
      expect(shop.type, ShopType.barbershop);
      expect(shop.acceptingTickets, isTrue);
      expect(shop.hasLocation, isTrue);
      expect(shop.queues.single.waitingCount, 3);
      expect(shop.services.single.avgDurationMinutes, 30);
    });

    test('parses PublicTicketResource and merges TicketUpdated broadcast', () {
      final ticket = PublicTicket.fromJson({
        'uuid': 'uuid-1',
        'ticket_number': 7,
        'status': 'waiting',
        'customer_name': 'Alex',
        'party_size': 1,
        'position': 2,
        'waiting_ahead': 1,
        'estimated_wait_minutes': 15,
        'can_cancel': true,
        'joined_at': '2026-12-28T01:00:00Z',
        'shop': {
          'name': 'Classic Cuts',
          'slug': 'classic-cuts',
          'type': 'barbershop',
          'no_show_minutes': 5,
          'notify_before_count': 1,
        },
        'queue': {'id': 10, 'name': 'Chair 1'},
        'service': {
          'id': 20,
          'name': 'Haircut',
          'avg_duration_minutes': 30,
        },
      });

      expect(ticket.status, TicketStatus.waiting);
      expect(ticket.isActive, isTrue);

      final updated = ticket.mergeRealtime({
        'uuid': 'uuid-1',
        'ticket_number': 7,
        'status': 'called',
        'position': 0,
        'waiting_ahead': 0,
        'estimated_wait_minutes': 0,
        'can_cancel': true,
        'called_at': '2026-12-28T01:15:00Z',
      });

      expect(updated.status, TicketStatus.called);
      expect(updated.position, 0);
      expect(updated.calledAt, isNotNull);
      expect(updated.customerName, 'Alex');
      expect(updated.shop?.slug, 'classic-cuts');
    });

    test('parses StaffDashboardSnapshot payload', () {
      final snapshot = StaffDashboardSnapshot.fromJson({
        'shop': {
          'id': 1,
          'name': 'Classic Cuts',
          'slug': 'classic-cuts',
          'type': 'barbershop',
          'timezone': 'UTC',
          'daily_code': '4821',
          'no_show_minutes': 5,
          'notify_before_count': 1,
          'status': 'active',
          'sms_enabled': true,
        },
        'queues': [
          {
            'id': 10,
            'shop_id': 1,
            'name': 'Chair 1',
            'is_active': true,
            'tickets': [
              {
                'id': 101,
                'uuid': 'u-101',
                'shop_id': 1,
                'queue_id': 10,
                'ticket_number': 1,
                'sort_order': 1,
                'customer_name': 'Sam',
                'party_size': 1,
                'status': 'in_service',
                'is_walk_in': true,
              },
              {
                'id': 102,
                'uuid': 'u-102',
                'shop_id': 1,
                'queue_id': 10,
                'ticket_number': 2,
                'sort_order': 2,
                'customer_name': 'Taylor',
                'party_size': 1,
                'status': 'waiting',
                'is_walk_in': false,
              },
            ],
          },
        ],
        'services': [
          {
            'id': 20,
            'shop_id': 1,
            'name': 'Beard Trim',
            'avg_duration_minutes': 15,
            'is_active': true,
          },
        ],
      });

      expect(snapshot.shop.dailyCode, '4821');
      expect(snapshot.queues.single.inServiceTickets.length, 1);
      expect(snapshot.queues.single.waitingTickets.length, 1);
      expect(snapshot.queues.single.inServiceTickets.first.isWalkIn, isTrue);
      expect(snapshot.services.single.name, 'Beard Trim');
    });
  });
}
