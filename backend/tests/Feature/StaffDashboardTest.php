<?php

namespace Tests\Feature;

use App\Enums\ShopStatus;
use App\Enums\TicketStatus;
use App\Models\Queue;
use App\Models\Service;
use App\Models\Shop;
use App\Models\Ticket;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class StaffDashboardTest extends TestCase
{
    use RefreshDatabase;

    private function createShopWithStaff(): array
    {
        $shop = Shop::factory()->create(['daily_code' => '1234']);
        $user = User::factory()->owner()->for($shop)->create();
        $queue = Queue::factory()->for($shop)->create(['name' => 'Chair 1']);
        $service = Service::factory()->for($shop)->create(['name' => 'Haircut', 'avg_duration_minutes' => 30]);

        Sanctum::actingAs($user);

        return [$shop, $user, $queue, $service];
    }

    public function test_dashboard_returns_only_own_shop_queues_active_tickets_and_services(): void
    {
        [$shop, $user, $queue, $service] = $this->createShopWithStaff();
        $otherShop = Shop::factory()->create();
        $otherQueue = Queue::factory()->for($otherShop)->create(['name' => 'Other Chair']);
        Service::factory()->for($otherShop)->create(['name' => 'Other Service']);
        Ticket::factory()->for($otherShop)->for($otherQueue)->create();

        Ticket::factory()->for($shop)->for($queue)->for($service)->create([
            'ticket_number' => 1,
            'sort_order' => 1,
            'status' => TicketStatus::Waiting,
        ]);
        Ticket::factory()->for($shop)->for($queue)->done()->create([
            'ticket_number' => 2,
            'sort_order' => 2,
        ]);

        $this->getJson('/api/staff/dashboard')
            ->assertOk()
            ->assertJsonPath('shop.id', $shop->id)
            ->assertJsonCount(1, 'queues')
            ->assertJsonCount(1, 'queues.0.tickets')
            ->assertJsonCount(1, 'services');
    }

    public function test_staff_can_regenerate_daily_code(): void
    {
        [$shop] = $this->createShopWithStaff();

        $response = $this->postJson('/api/staff/shop/daily-code')
            ->assertOk();

        $newCode = $response->json('shop.daily_code');
        $this->assertMatchesRegularExpression('/^\d{4}$/', $newCode);
        $this->assertNotEquals('1234', $newCode);
    }

    public function test_staff_can_crud_queues_and_cannot_delete_queue_with_active_tickets(): void
    {
        [$shop, $user, $queue] = $this->createShopWithStaff();

        // Create
        $created = $this->postJson('/api/staff/queues', ['name' => 'Chair 2'])
            ->assertCreated()
            ->assertJsonPath('queue.name', 'Chair 2');
        $newQueueId = $created->json('queue.id');

        // Update
        $this->patchJson("/api/staff/queues/{$newQueueId}", [
            'name' => 'VIP Chair',
            'is_active' => false,
        ])
            ->assertOk()
            ->assertJsonPath('queue.name', 'VIP Chair')
            ->assertJsonPath('queue.is_active', false);

        // Delete empty queue works
        $this->deleteJson("/api/staff/queues/{$newQueueId}")->assertOk();
        $this->assertDatabaseMissing('queues', ['id' => $newQueueId]);

        // Delete queue with active ticket is rejected
        Ticket::factory()->for($shop)->for($queue)->create(['status' => TicketStatus::Waiting]);
        $this->deleteJson("/api/staff/queues/{$queue->id}")->assertUnprocessable();
    }

    public function test_staff_can_crud_services(): void
    {
        $this->createShopWithStaff();

        $created = $this->postJson('/api/staff/services', [
            'name' => 'Beard Trim',
            'avg_duration_minutes' => 15,
        ])
            ->assertCreated()
            ->assertJsonPath('service.avg_duration_minutes', 15);

        $serviceId = $created->json('service.id');

        $this->patchJson("/api/staff/services/{$serviceId}", [
            'name' => 'Deluxe Beard Trim',
            'avg_duration_minutes' => 20,
            'is_active' => false,
        ])
            ->assertOk()
            ->assertJsonPath('service.name', 'Deluxe Beard Trim')
            ->assertJsonPath('service.is_active', false);

        $this->deleteJson("/api/staff/services/{$serviceId}")->assertOk();
        $this->assertDatabaseMissing('services', ['id' => $serviceId]);
    }

    public function test_ticket_lifecycle_walk_in_call_next_start_done_skip_and_remove(): void
    {
        [$shop, $user, $queue, $service] = $this->createShopWithStaff();

        // Add walk-in without phone
        $walkIn = $this->postJson('/api/staff/tickets/walk-in', [
            'queue_id' => $queue->id,
            'service_id' => $service->id,
            'customer_name' => 'Walk-in Guest',
            'notes' => 'Prefers scissors',
        ])
            ->assertCreated()
            ->assertJsonPath('ticket.ticket_number', 1)
            ->assertJsonPath('ticket.is_walk_in', true)
            ->assertJsonPath('ticket.customer_phone', null);

        $t1Id = $walkIn->json('ticket.id');

        // Add second walk-in with phone
        $walkIn2 = $this->postJson('/api/staff/tickets/walk-in', [
            'queue_id' => $queue->id,
            'customer_name' => 'Second Guest',
            'customer_phone' => '+1 555 222 3333',
        ])->assertCreated();
        $t2Id = $walkIn2->json('ticket.id');

        // Call next -> calls ticket 1
        $this->postJson("/api/staff/queues/{$queue->id}/call-next")
            ->assertOk()
            ->assertJsonPath('ticket.id', $t1Id)
            ->assertJsonPath('ticket.status', 'called');

        // Start service -> in_service
        $this->postJson("/api/staff/tickets/{$t1Id}/start")
            ->assertOk()
            ->assertJsonPath('ticket.status', 'in_service');

        // Done
        $this->postJson("/api/staff/tickets/{$t1Id}/done")
            ->assertOk()
            ->assertJsonPath('ticket.status', 'done');

        // Call next -> calls ticket 2, then skip it
        $this->postJson("/api/staff/queues/{$queue->id}/call-next")
            ->assertOk()
            ->assertJsonPath('ticket.id', $t2Id);

        $this->postJson("/api/staff/tickets/{$t2Id}/skip")
            ->assertOk()
            ->assertJsonPath('ticket.status', 'skipped');

        // Calling next on empty queue returns 422
        $this->postJson("/api/staff/queues/{$queue->id}/call-next")
            ->assertUnprocessable();

        // Remove active ticket marks it cancelled
        $t3 = Ticket::factory()->for($shop)->for($queue)->create(['status' => TicketStatus::Waiting]);
        $this->deleteJson("/api/staff/tickets/{$t3->id}")
            ->assertOk()
            ->assertJsonPath('ticket.status', 'cancelled');
    }

    public function test_move_back_reorders_called_and_waiting_tickets(): void
    {
        [$shop, $user, $queue] = $this->createShopWithStaff();

        $t1 = Ticket::factory()->for($shop)->for($queue)->called()->create(['ticket_number' => 1, 'sort_order' => 1]);
        $t2 = Ticket::factory()->for($shop)->for($queue)->create(['ticket_number' => 2, 'sort_order' => 2, 'status' => TicketStatus::Waiting]);
        $t3 = Ticket::factory()->for($shop)->for($queue)->create(['ticket_number' => 3, 'sort_order' => 3, 'status' => TicketStatus::Waiting]);
        $t4 = Ticket::factory()->for($shop)->for($queue)->create(['ticket_number' => 4, 'sort_order' => 4, 'status' => TicketStatus::Waiting]);

        // Move called ticket t1 back 2 positions -> order becomes [t2, t3, t1, t4]
        $this->postJson("/api/staff/tickets/{$t1->id}/move-back", ['positions' => 2])
            ->assertOk()
            ->assertJsonPath('ticket.status', 'waiting')
            ->assertJsonPath('ticket.called_at', null);

        $orderedIds = Ticket::query()
            ->where('queue_id', $queue->id)
            ->where('status', TicketStatus::Waiting)
            ->orderBy('sort_order')
            ->pluck('id')
            ->all();

        $this->assertEquals([$t2->id, $t3->id, $t1->id, $t4->id], $orderedIds);

        // Move waiting ticket t2 back 1 position -> order becomes [t3, t2, t1, t4]
        $this->postJson("/api/staff/tickets/{$t2->id}/move-back", ['positions' => 1])->assertOk();

        $orderedIdsAfter = Ticket::query()
            ->where('queue_id', $queue->id)
            ->where('status', TicketStatus::Waiting)
            ->orderBy('sort_order')
            ->pluck('id')
            ->all();

        $this->assertEquals([$t3->id, $t2->id, $t1->id, $t4->id], $orderedIdsAfter);
    }

    public function test_suspended_shop_blocks_walk_in_but_allows_finishing_existing_tickets(): void
    {
        $shop = Shop::factory()->create(['status' => ShopStatus::Suspended]);
        $user = User::factory()->owner()->for($shop)->create();
        $queue = Queue::factory()->for($shop)->create();
        $existing = Ticket::factory()->for($shop)->for($queue)->create(['status' => TicketStatus::Waiting]);

        Sanctum::actingAs($user);

        // Walk-in blocked
        $this->postJson('/api/staff/tickets/walk-in', [
            'queue_id' => $queue->id,
            'customer_name' => 'Blocked Walk-in',
        ])->assertForbidden();

        // Finishing existing ticket still allowed
        $this->postJson("/api/staff/queues/{$queue->id}/call-next")->assertOk();
        $this->postJson("/api/staff/tickets/{$existing->id}/start")->assertOk();
        $this->postJson("/api/staff/tickets/{$existing->id}/done")->assertOk();
    }

    public function test_staff_cannot_manage_or_mutate_another_shops_resources(): void
    {
        $this->createShopWithStaff();

        $otherShop = Shop::factory()->create();
        $otherQueue = Queue::factory()->for($otherShop)->create();
        $otherService = Service::factory()->for($otherShop)->create();
        $otherTicket = Ticket::factory()->for($otherShop)->for($otherQueue)->create(['status' => TicketStatus::Waiting]);

        $this->patchJson("/api/staff/queues/{$otherQueue->id}", ['name' => 'Hacked'])->assertForbidden();
        $this->deleteJson("/api/staff/queues/{$otherQueue->id}")->assertForbidden();
        $this->postJson("/api/staff/queues/{$otherQueue->id}/call-next")->assertForbidden();

        $this->patchJson("/api/staff/services/{$otherService->id}", ['name' => 'Hacked'])->assertForbidden();
        $this->deleteJson("/api/staff/services/{$otherService->id}")->assertForbidden();

        $this->postJson("/api/staff/tickets/{$otherTicket->id}/start")->assertForbidden();
        $this->postJson("/api/staff/tickets/{$otherTicket->id}/done")->assertForbidden();
        $this->postJson("/api/staff/tickets/{$otherTicket->id}/skip")->assertForbidden();
        $this->postJson("/api/staff/tickets/{$otherTicket->id}/move-back")->assertForbidden();
        $this->deleteJson("/api/staff/tickets/{$otherTicket->id}")->assertForbidden();
    }
}
