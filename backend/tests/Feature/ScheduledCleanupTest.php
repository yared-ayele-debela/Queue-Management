<?php

namespace Tests\Feature;

use App\Enums\TicketStatus;
use App\Events\ShopQueueUpdated;
use App\Events\TicketUpdated;
use App\Models\Queue;
use App\Models\Shop;
use App\Models\Ticket;
use Illuminate\Console\Scheduling\Schedule;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Event;
use Illuminate\Support\Str;
use Tests\TestCase;

class ScheduledCleanupTest extends TestCase
{
    use RefreshDatabase;

    public function test_process_no_shows_marks_only_overdue_called_tickets_per_shop_config(): void
    {
        Event::fake([ShopQueueUpdated::class, TicketUpdated::class]);

        $fastShop = Shop::factory()->create(['no_show_minutes' => 3]);
        $slowShop = Shop::factory()->create(['no_show_minutes' => 10]);

        $fastQueue = Queue::factory()->for($fastShop)->create();
        $slowQueue = Queue::factory()->for($slowShop)->create();

        // Overdue (called 4m ago, shop timeout 3m) -> should become no_show
        $overdue = Ticket::factory()->for($fastShop)->for($fastQueue)->create([
            'status' => TicketStatus::Called,
            'called_at' => now()->subMinutes(4),
        ]);

        // Not overdue yet (called 6m ago, shop timeout 10m) -> stays called
        $stillValid = Ticket::factory()->for($slowShop)->for($slowQueue)->create([
            'status' => TicketStatus::Called,
            'called_at' => now()->subMinutes(6),
        ]);

        // Waiting ticket -> untouched
        $waiting = Ticket::factory()->for($fastShop)->for($fastQueue)->create([
            'status' => TicketStatus::Waiting,
        ]);

        // Dry run does not mutate
        $this->artisan('tickets:process-no-shows --dry-run')->assertExitCode(0);
        $this->assertEquals(TicketStatus::Called, $overdue->fresh()->status);

        // Real run marks overdue ticket as no_show and broadcasts update
        $this->artisan('tickets:process-no-shows')
            ->expectsOutput('Marked 1 ticket(s) as no_show.')
            ->assertExitCode(0);

        $this->assertEquals(TicketStatus::NoShow, $overdue->fresh()->status);
        $this->assertNotNull($overdue->fresh()->completed_at);
        $this->assertEquals(TicketStatus::Called, $stillValid->fresh()->status);
        $this->assertEquals(TicketStatus::Waiting, $waiting->fresh()->status);

        Event::assertDispatched(ShopQueueUpdated::class, fn ($e) => $e->shopId === $fastShop->id && $e->reason === 'ticket_no_show');
        Event::assertDispatched(TicketUpdated::class, fn ($e) => $e->ticketUuid === $overdue->uuid && $e->ticketPayload['status'] === 'no_show');
    }

    public function test_daily_reset_rotates_stale_codes_closes_previous_day_tickets_and_resets_numbering(): void
    {
        $shop = Shop::factory()->create([
            'slug' => 'morning-shop',
            'timezone' => 'UTC',
            'daily_code' => '1111',
            'daily_code_date' => now()->subDay()->toDateString(),
        ]);
        $queue = Queue::factory()->for($shop)->create();

        // Yesterday's tickets left open
        $yesterdayWaiting = Ticket::factory()->for($shop)->for($queue)->create([
            'ticket_date' => now()->subDay()->toDateString(),
            'ticket_number' => 15,
            'status' => TicketStatus::Waiting,
            'joined_at' => now()->subDay(),
        ]);
        $yesterdayCalled = Ticket::factory()->for($shop)->for($queue)->create([
            'ticket_date' => now()->subDay()->toDateString(),
            'ticket_number' => 16,
            'status' => TicketStatus::Called,
            'joined_at' => now()->subDay(),
            'called_at' => now()->subDay(),
        ]);

        // Shop already reset today should not rotate
        $upToDateShop = Shop::factory()->create([
            'timezone' => 'UTC',
            'daily_code' => '2222',
            'daily_code_date' => today()->toDateString(),
        ]);

        $this->artisan('queues:daily-reset')
            ->expectsOutput('Rotated daily codes for 1 shop(s) and closed 2 stale ticket(s).')
            ->assertExitCode(0);

        $shop->refresh();
        $this->assertNotEquals('1111', $shop->daily_code);
        $this->assertEquals(today()->toDateString(), $shop->daily_code_date->toDateString());
        $this->assertEquals('2222', $upToDateShop->fresh()->daily_code);

        $this->assertEquals(TicketStatus::Cancelled, $yesterdayWaiting->fresh()->status);
        $this->assertEquals(TicketStatus::NoShow, $yesterdayCalled->fresh()->status);

        // New ticket joined today starts at #1
        $this->postJson("/api/public/shops/{$shop->slug}/tickets", [
            'name' => 'First Today',
            'phone' => '+15551234567',
            'queue_id' => $queue->id,
            'device_token' => (string) Str::uuid(),
            'daily_code' => $shop->daily_code,
        ])
            ->assertCreated()
            ->assertJsonPath('ticket.ticket_number', 1);
    }

    public function test_anonymize_old_tickets_scrubs_pii_older_than_30_days_and_is_idempotent(): void
    {
        $shop = Shop::factory()->create();
        $queue = Queue::factory()->for($shop)->create();

        $oldTicket = Ticket::factory()->for($shop)->for($queue)->done()->create([
            'customer_name' => 'Old Customer',
            'customer_phone' => '+15551112222',
            'device_token' => (string) Str::uuid(),
            'notes' => 'Sensitive personal note',
            'ticket_date' => now()->subDays(31)->toDateString(),
            'joined_at' => now()->subDays(31),
        ]);

        $recentTicket = Ticket::factory()->for($shop)->for($queue)->done()->create([
            'customer_name' => 'Recent Customer',
            'customer_phone' => '+15553334444',
            'device_token' => (string) Str::uuid(),
            'notes' => 'Recent note',
            'ticket_date' => now()->subDays(10)->toDateString(),
            'joined_at' => now()->subDays(10),
        ]);

        // Dry run
        $this->artisan('tickets:anonymize-old --days=30 --dry-run')
            ->expectsOutput('[Dry run] Would anonymize 1 ticket(s) older than 30 days.')
            ->assertExitCode(0);
        $this->assertEquals('Old Customer', $oldTicket->fresh()->customer_name);

        // First real run
        $this->artisan('tickets:anonymize-old --days=30')
            ->expectsOutput('Anonymized 1 ticket(s) older than 30 days.')
            ->assertExitCode(0);

        $oldTicket->refresh();
        $this->assertEquals('Anonymized', $oldTicket->customer_name);
        $this->assertNull($oldTicket->customer_phone);
        $this->assertNull($oldTicket->device_token);
        $this->assertNull($oldTicket->notes);
        $this->assertEquals(TicketStatus::Done, $oldTicket->status);

        // Recent ticket untouched
        $recentTicket->refresh();
        $this->assertEquals('Recent Customer', $recentTicket->customer_name);
        $this->assertEquals('+15553334444', $recentTicket->customer_phone);

        // Second run is idempotent
        $this->artisan('tickets:anonymize-old --days=30')
            ->expectsOutput('Anonymized 0 ticket(s) older than 30 days.')
            ->assertExitCode(0);
    }

    public function test_scheduled_commands_are_registered(): void
    {
        $events = app(Schedule::class)->events();
        $commands = array_map(fn ($event) => $event->command, $events);
        $joined = implode("\n", $commands);

        $this->assertStringContainsString('tickets:process-no-shows', $joined);
        $this->assertStringContainsString('queues:daily-reset', $joined);
        $this->assertStringContainsString('tickets:anonymize-old --days=30', $joined);
    }
}
