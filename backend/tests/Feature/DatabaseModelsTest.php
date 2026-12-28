<?php

namespace Tests\Feature;

use App\Enums\ShopType;
use App\Enums\TicketStatus;
use App\Enums\UserRole;
use App\Models\Queue;
use App\Models\Service;
use App\Models\Shop;
use App\Models\Ticket;
use App\Models\User;
use Database\Seeders\DemoShopSeeder;
use Illuminate\Database\QueryException;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class DatabaseModelsTest extends TestCase
{
    use RefreshDatabase;

    public function test_shop_relationships_and_scoping_work(): void
    {
        $shop = Shop::factory()->create(['type' => ShopType::Barbershop]);
        $otherShop = Shop::factory()->create();

        $owner = User::factory()->owner()->for($shop)->create();
        $staff = User::factory()->staff()->for($shop)->create();
        $queue = Queue::factory()->for($shop)->create(['name' => 'Chair 1']);
        $service = Service::factory()->for($shop)->create(['name' => 'Haircut', 'avg_duration_minutes' => 30]);
        $ticket = Ticket::factory()->for($shop)->for($queue)->for($service)->create();

        Queue::factory()->for($otherShop)->create(['name' => 'Other Chair']);
        Ticket::factory()->for($otherShop)->create();

        $this->assertTrue($owner->isOwner());
        $this->assertTrue($staff->isStaff());
        $this->assertEquals(2, $shop->users()->count());
        $this->assertEquals(1, $shop->queues()->count());
        $this->assertEquals(1, $shop->services()->count());
        $this->assertEquals(1, $shop->tickets()->count());

        $this->assertEquals($shop->id, $ticket->shop->id);
        $this->assertEquals($queue->id, $ticket->queue->id);
        $this->assertEquals($service->id, $ticket->service->id);

        $this->assertEquals(1, Queue::forShop($shop->id)->count());
        $this->assertEquals(1, Ticket::forShop($shop->id)->count());
    }

    public function test_ticket_auto_generates_uuid_and_enforces_daily_number_uniqueness_per_shop(): void
    {
        $shop = Shop::factory()->create();
        $queue = Queue::factory()->for($shop)->create();

        $ticket = Ticket::create([
            'shop_id' => $shop->id,
            'queue_id' => $queue->id,
            'ticket_number' => 1,
            'customer_name' => 'Jane Doe',
            'customer_phone' => '+15551234567',
        ]);

        $this->assertNotEmpty($ticket->uuid);
        $this->assertEquals(TicketStatus::Waiting, $ticket->status);
        $this->assertEquals(today()->toDateString(), $ticket->ticket_date->toDateString());

        $this->expectException(QueryException::class);

        Ticket::create([
            'shop_id' => $shop->id,
            'queue_id' => $queue->id,
            'ticket_date' => today(),
            'ticket_number' => 1,
            'customer_name' => 'Duplicate Number',
        ]);
    }

    public function test_ticket_active_scope_filters_active_statuses(): void
    {
        $shop = Shop::factory()->create();
        $queue = Queue::factory()->for($shop)->create();

        Ticket::factory()->for($shop)->for($queue)->create(['status' => TicketStatus::Waiting]);
        Ticket::factory()->for($shop)->for($queue)->called()->create();
        Ticket::factory()->for($shop)->for($queue)->inService()->create();
        Ticket::factory()->for($shop)->for($queue)->done()->create();
        Ticket::factory()->for($shop)->for($queue)->cancelled()->create();

        $this->assertEquals(3, Ticket::forShop($shop->id)->active()->count());
    }

    public function test_demo_shop_seeder_creates_demo_barbershop_and_is_idempotent(): void
    {
        $this->seed(DemoShopSeeder::class);
        $this->seed(DemoShopSeeder::class);

        $this->assertDatabaseCount('shops', 1);
        $this->assertDatabaseCount('queues', 2);
        $this->assertDatabaseCount('services', 3);
        $this->assertDatabaseCount('users', 1);

        $shop = Shop::where('slug', 'classic-cuts')->firstOrFail();

        $this->assertEquals(ShopType::Barbershop, $shop->type);
        $this->assertEquals(['Chair 1', 'Chair 2'], $shop->queues()->orderBy('name')->pluck('name')->all());
        $this->assertEquals(
            ['Beard Trim', 'Classic Haircut', 'Haircut & Beard'],
            $shop->services()->orderBy('name')->pluck('name')->all()
        );

        $staffUser = $shop->users()->firstOrFail();
        $this->assertEquals('owner@classiccuts.test', $staffUser->email);
        $this->assertEquals(UserRole::Owner, $staffUser->role);
    }
}
