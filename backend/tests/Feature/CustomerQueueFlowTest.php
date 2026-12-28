<?php

namespace Tests\Feature;

use App\Enums\ShopStatus;
use App\Enums\TicketStatus;
use App\Models\Queue;
use App\Models\Service;
use App\Models\Shop;
use App\Models\Ticket;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Str;
use Tests\TestCase;

class CustomerQueueFlowTest extends TestCase
{
    use RefreshDatabase;

    private function createActiveShop(): array
    {
        $shop = Shop::factory()->create([
            'slug' => 'demo-barber',
            'daily_code' => '4821',
            'latitude' => 40.7128000,
            'longitude' => -74.0060000,
        ]);
        $queue = Queue::factory()->for($shop)->create(['name' => 'Chair 1']);
        $service = Service::factory()->for($shop)->create([
            'name' => 'Haircut',
            'avg_duration_minutes' => 25,
        ]);

        return [$shop, $queue, $service];
    }

    public function test_public_shop_endpoint_returns_active_queues_services_and_hides_daily_code(): void
    {
        [$shop, $queue, $service] = $this->createActiveShop();
        Queue::factory()->for($shop)->inactive()->create(['name' => 'Closed Chair']);
        Service::factory()->for($shop)->inactive()->create(['name' => 'Old Service']);

        $deviceToken = (string) Str::uuid();
        $activeTicket = Ticket::factory()->for($shop)->for($queue)->create([
            'device_token' => $deviceToken,
            'status' => TicketStatus::Waiting,
        ]);

        $response = $this->getJson("/api/public/shops/{$shop->slug}?device_token={$deviceToken}");

        $response
            ->assertOk()
            ->assertJsonPath('shop.slug', 'demo-barber')
            ->assertJsonPath('shop.accepting_tickets', true)
            ->assertJsonPath('shop.active_ticket_uuid', $activeTicket->uuid)
            ->assertJsonCount(1, 'shop.queues')
            ->assertJsonPath('shop.queues.0.waiting_count', 1)
            ->assertJsonCount(1, 'shop.services')
            ->assertJsonMissingPath('shop.daily_code');
    }

    public function test_customer_can_join_queue_and_receives_position_and_estimated_wait(): void
    {
        [$shop, $queue, $service] = $this->createActiveShop();

        // First customer
        $first = $this->postJson("/api/public/shops/{$shop->slug}/tickets", [
            'name' => 'Alice Smith',
            'phone' => '+1 (555) 111-2222',
            'queue_id' => $queue->id,
            'service_id' => $service->id,
            'device_token' => (string) Str::uuid(),
            'daily_code' => '4821',
            'lat' => 40.71285,
            'lng' => -74.00605,
        ]);

        $first
            ->assertCreated()
            ->assertJsonPath('already_in_queue', false)
            ->assertJsonPath('ticket.ticket_number', 1)
            ->assertJsonPath('ticket.status', 'waiting')
            ->assertJsonPath('ticket.position', 1)
            ->assertJsonPath('ticket.waiting_ahead', 0)
            ->assertJsonPath('ticket.estimated_wait_minutes', 0)
            ->assertJsonPath('location_check.within_range', true);

        // Second customer (far away lat/lng should NOT block because geo is a soft check)
        $second = $this->postJson("/api/public/shops/{$shop->slug}/tickets", [
            'name' => 'Bob Jones',
            'phone' => '+1 555 333 4444',
            'queue_id' => $queue->id,
            'service_id' => $service->id,
            'device_token' => (string) Str::uuid(),
            'daily_code' => '4821',
            'lat' => 40.80000,
            'lng' => -74.00600,
        ]);

        $second
            ->assertCreated()
            ->assertJsonPath('ticket.ticket_number', 2)
            ->assertJsonPath('ticket.position', 2)
            ->assertJsonPath('ticket.waiting_ahead', 1)
            ->assertJsonPath('ticket.estimated_wait_minutes', 25)
            ->assertJsonPath('location_check.within_range', false);
    }

    public function test_join_rejects_invalid_daily_code_and_cross_shop_queue_or_service(): void
    {
        [$shop, $queue] = $this->createActiveShop();
        $otherShop = Shop::factory()->create();
        $otherQueue = Queue::factory()->for($otherShop)->create();
        $otherService = Service::factory()->for($otherShop)->create();

        // Wrong daily code
        $this->postJson("/api/public/shops/{$shop->slug}/tickets", [
            'name' => 'Jane Doe',
            'phone' => '+15550001111',
            'queue_id' => $queue->id,
            'device_token' => (string) Str::uuid(),
            'daily_code' => '9999',
        ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['daily_code']);

        // Queue from another shop
        $this->postJson("/api/public/shops/{$shop->slug}/tickets", [
            'name' => 'Jane Doe',
            'phone' => '+15550001111',
            'queue_id' => $otherQueue->id,
            'device_token' => (string) Str::uuid(),
            'daily_code' => '4821',
        ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['queue_id']);

        // Service from another shop
        $this->postJson("/api/public/shops/{$shop->slug}/tickets", [
            'name' => 'Jane Doe',
            'phone' => '+15550001111',
            'queue_id' => $queue->id,
            'service_id' => $otherService->id,
            'device_token' => (string) Str::uuid(),
            'daily_code' => '4821',
        ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['service_id']);
    }

    public function test_duplicate_prevention_returns_existing_ticket_for_same_device_or_phone(): void
    {
        [$shop, $queue, $service] = $this->createActiveShop();
        $deviceA = (string) Str::uuid();
        $deviceB = (string) Str::uuid();

        $first = $this->postJson("/api/public/shops/{$shop->slug}/tickets", [
            'name' => 'Chris Lee',
            'phone' => '+1 (555) 987-6543',
            'queue_id' => $queue->id,
            'service_id' => $service->id,
            'device_token' => $deviceA,
            'daily_code' => '4821',
        ])->assertCreated();

        $originalUuid = $first->json('ticket.uuid');

        // Same device token, different phone -> returns existing ticket
        $this->postJson("/api/public/shops/{$shop->slug}/tickets", [
            'name' => 'Chris Again',
            'phone' => '+15550009999',
            'queue_id' => $queue->id,
            'service_id' => $service->id,
            'device_token' => $deviceA,
            'daily_code' => '4821',
        ])
            ->assertOk()
            ->assertJsonPath('already_in_queue', true)
            ->assertJsonPath('ticket.uuid', $originalUuid);

        // Same normalized phone, different device token -> returns existing ticket
        $this->postJson("/api/public/shops/{$shop->slug}/tickets", [
            'name' => 'Chris Phone Match',
            'phone' => '+15559876543',
            'queue_id' => $queue->id,
            'service_id' => $service->id,
            'device_token' => $deviceB,
            'daily_code' => '4821',
        ])
            ->assertOk()
            ->assertJsonPath('already_in_queue', true)
            ->assertJsonPath('ticket.uuid', $originalUuid);

        $this->assertDatabaseCount('tickets', 1);
    }

    public function test_suspended_shop_blocks_new_tickets_but_allows_existing_tickets_to_finish(): void
    {
        $shop = Shop::factory()->create([
            'slug' => 'closed-shop',
            'daily_code' => '1122',
            'status' => ShopStatus::Suspended,
        ]);
        $queue = Queue::factory()->for($shop)->create();

        $existingTicket = Ticket::factory()->for($shop)->for($queue)->create([
            'status' => TicketStatus::Waiting,
        ]);

        // New join is blocked
        $this->postJson("/api/public/shops/{$shop->slug}/tickets", [
            'name' => 'New Customer',
            'phone' => '+15552223333',
            'queue_id' => $queue->id,
            'device_token' => (string) Str::uuid(),
            'daily_code' => '1122',
        ])->assertForbidden();

        // Existing ticket status and cancel still work
        $this->getJson("/api/public/tickets/{$existingTicket->uuid}")
            ->assertOk()
            ->assertJsonPath('ticket.uuid', $existingTicket->uuid)
            ->assertJsonMissingPath('ticket.customer_phone')
            ->assertJsonMissingPath('ticket.device_token');

        $this->postJson("/api/public/tickets/{$existingTicket->uuid}/cancel")
            ->assertOk()
            ->assertJsonPath('ticket.status', 'cancelled');
    }

    public function test_cancel_rules_and_position_recalculation(): void
    {
        [$shop, $queue, $service] = $this->createActiveShop();
        $token1 = (string) Str::uuid();
        $token2 = (string) Str::uuid();

        $t1 = Ticket::factory()->for($shop)->for($queue)->for($service)->create([
            'ticket_number' => 1,
            'sort_order' => 1,
            'device_token' => $token1,
            'status' => TicketStatus::Waiting,
        ]);
        $t2 = Ticket::factory()->for($shop)->for($queue)->for($service)->create([
            'ticket_number' => 2,
            'sort_order' => 2,
            'device_token' => $token2,
            'status' => TicketStatus::Waiting,
        ]);

        // Wrong device token rejected
        $this->postJson("/api/public/tickets/{$t1->uuid}/cancel", [
            'device_token' => $token2,
        ])->assertForbidden();

        // Cancel first ticket
        $this->postJson("/api/public/tickets/{$t1->uuid}/cancel", [
            'device_token' => $token1,
        ])
            ->assertOk()
            ->assertJsonPath('ticket.status', 'cancelled')
            ->assertJsonPath('ticket.can_cancel', false);

        // Second ticket moves to position 1
        $this->getJson("/api/public/tickets/{$t2->uuid}")
            ->assertOk()
            ->assertJsonPath('ticket.position', 1)
            ->assertJsonPath('ticket.waiting_ahead', 0)
            ->assertJsonPath('ticket.estimated_wait_minutes', 0);

        // In-service ticket cannot be cancelled
        $inService = Ticket::factory()->for($shop)->for($queue)->inService()->create();
        $this->postJson("/api/public/tickets/{$inService->uuid}/cancel")
            ->assertUnprocessable();
    }

    public function test_join_endpoint_is_rate_limited(): void
    {
        [$shop, $queue] = $this->createActiveShop();

        for ($i = 0; $i < 10; $i++) {
            $this->postJson("/api/public/shops/{$shop->slug}/tickets", [
                'name' => 'Rate Test',
                'phone' => '+15550000000',
                'queue_id' => $queue->id,
                'device_token' => (string) Str::uuid(),
                'daily_code' => '0000',
            ])->assertUnprocessable();
        }

        $this->postJson("/api/public/shops/{$shop->slug}/tickets", [
            'name' => 'Rate Test',
            'phone' => '+15550000000',
            'queue_id' => $queue->id,
            'device_token' => (string) Str::uuid(),
            'daily_code' => '0000',
        ])->assertStatus(429);
    }
}
