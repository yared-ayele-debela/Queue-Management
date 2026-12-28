<?php

namespace Tests\Feature;

use App\Enums\TicketStatus;
use App\Events\ShopQueueUpdated;
use App\Events\TicketUpdated;
use App\Models\Queue;
use App\Models\Service;
use App\Models\Shop;
use App\Models\Ticket;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Event;
use Illuminate\Support\Str;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class RealtimeBroadcastTest extends TestCase
{
    use RefreshDatabase;

    public function test_customer_join_and_cancel_broadcast_shop_and_ticket_events(): void
    {
        Event::fake([ShopQueueUpdated::class, TicketUpdated::class]);

        $shop = Shop::factory()->create(['slug' => 'live-shop', 'daily_code' => '4821']);
        $queue = Queue::factory()->for($shop)->create();
        $service = Service::factory()->for($shop)->create(['avg_duration_minutes' => 20]);

        $join = $this->postJson("/api/public/shops/{$shop->slug}/tickets", [
            'name' => 'Live Customer',
            'phone' => '+15551234567',
            'queue_id' => $queue->id,
            'service_id' => $service->id,
            'device_token' => (string) Str::uuid(),
            'daily_code' => '4821',
        ])->assertCreated();

        $ticketUuid = $join->json('ticket.uuid');

        Event::assertDispatched(ShopQueueUpdated::class, function (ShopQueueUpdated $event) use ($shop, $queue) {
            return $event->shopId === $shop->id
                && $event->queueId === $queue->id
                && $event->reason === 'ticket_joined'
                && $event->broadcastOn()[0]->name === "private-shop.{$shop->id}";
        });

        Event::assertDispatched(TicketUpdated::class, function (TicketUpdated $event) use ($ticketUuid) {
            return $event->ticketUuid === $ticketUuid
                && $event->broadcastOn()[0]->name === "ticket.{$ticketUuid}"
                && $event->ticketPayload['position'] === 1;
        });

        // Customer cancels -> broadcasts update
        Event::fake([ShopQueueUpdated::class, TicketUpdated::class]);

        $this->postJson("/api/public/tickets/{$ticketUuid}/cancel")->assertOk();

        Event::assertDispatched(ShopQueueUpdated::class, fn (ShopQueueUpdated $e) => $e->reason === 'ticket_cancelled');
        Event::assertDispatched(TicketUpdated::class, fn (TicketUpdated $e) => $e->ticketUuid === $ticketUuid && $e->ticketPayload['status'] === 'cancelled');
    }

    public function test_staff_call_next_broadcasts_to_called_ticket_and_waiting_tickets_behind(): void
    {
        Event::fake([ShopQueueUpdated::class, TicketUpdated::class]);

        $shop = Shop::factory()->create();
        $staff = User::factory()->owner()->for($shop)->create();
        $queue = Queue::factory()->for($shop)->create();
        $service = Service::factory()->for($shop)->create(['avg_duration_minutes' => 15]);

        $t1 = Ticket::factory()->for($shop)->for($queue)->for($service)->create([
            'ticket_number' => 1,
            'sort_order' => 1,
            'status' => TicketStatus::Waiting,
        ]);
        $t2 = Ticket::factory()->for($shop)->for($queue)->for($service)->create([
            'ticket_number' => 2,
            'sort_order' => 2,
            'status' => TicketStatus::Waiting,
        ]);

        Sanctum::actingAs($staff);

        $this->postJson("/api/staff/queues/{$queue->id}/call-next")->assertOk();

        Event::assertDispatched(ShopQueueUpdated::class, fn (ShopQueueUpdated $e) => $e->shopId === $shop->id && $e->reason === 'ticket_called');

        // Called ticket gets status=called
        Event::assertDispatched(TicketUpdated::class, function (TicketUpdated $e) use ($t1) {
            return $e->ticketUuid === $t1->uuid
                && $e->ticketPayload['status'] === 'called'
                && $e->ticketPayload['position'] === 0;
        });

        // Waiting ticket behind moves up to position 1
        Event::assertDispatched(TicketUpdated::class, function (TicketUpdated $e) use ($t2) {
            return $e->ticketUuid === $t2->uuid
                && $e->ticketPayload['status'] === 'waiting'
                && $e->ticketPayload['position'] === 1
                && $e->ticketPayload['waiting_ahead'] === 0;
        });
    }

    public function test_private_shop_channel_authorization_enforces_shop_scoping(): void
    {
        config(['broadcasting.default' => 'reverb']);
        app(\Illuminate\Broadcasting\BroadcastManager::class)->purge();
        require base_path('routes/channels.php');

        $shopA = Shop::factory()->create();
        $shopB = Shop::factory()->create();
        $staffA = User::factory()->staff()->for($shopA)->create();

        // Unauthenticated rejected
        $this->postJson('/api/broadcasting/auth', [
            'socket_id' => '1234.5678',
            'channel_name' => "private-shop.{$shopA->id}",
        ])->assertUnauthorized();

        Sanctum::actingAs($staffA);

        // Own shop channel authorized
        $this->postJson('/api/broadcasting/auth', [
            'socket_id' => '1234.5678',
            'channel_name' => "private-shop.{$shopA->id}",
        ])
            ->assertOk()
            ->assertJsonStructure(['auth']);

        // Other shop channel forbidden
        $this->postJson('/api/broadcasting/auth', [
            'socket_id' => '1234.5678',
            'channel_name' => "private-shop.{$shopB->id}",
        ])->assertForbidden();
    }
}
