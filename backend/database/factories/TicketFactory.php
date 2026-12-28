<?php

namespace Database\Factories;

use App\Enums\TicketStatus;
use App\Models\Queue;
use App\Models\Shop;
use App\Models\Ticket;
use Illuminate\Database\Eloquent\Factories\Factory;
use Illuminate\Support\Str;

/**
 * @extends \Illuminate\Database\Eloquent\Factories\Factory<\App\Models\Ticket>
 */
class TicketFactory extends Factory
{
    protected $model = Ticket::class;

    public function definition(): array
    {
        $ticketNumber = fake()->unique()->numberBetween(1, 99999);

        return [
            'uuid' => (string) Str::uuid(),
            'shop_id' => Shop::factory(),
            'queue_id' => fn (array $attributes) => Queue::factory()->create([
                'shop_id' => $attributes['shop_id'],
            ])->id,
            'service_id' => null,
            'ticket_date' => today(),
            'ticket_number' => $ticketNumber,
            'sort_order' => $ticketNumber,
            'customer_name' => fake()->name(),
            'customer_phone' => fake()->e164PhoneNumber(),
            'device_token' => (string) Str::uuid(),
            'party_size' => 1,
            'status' => TicketStatus::Waiting,
            'joined_at' => now(),
            'called_at' => null,
            'started_at' => null,
            'completed_at' => null,
            'notes' => null,
        ];
    }

    public function called(): static
    {
        return $this->state(fn () => [
            'status' => TicketStatus::Called,
            'called_at' => now(),
        ]);
    }

    public function inService(): static
    {
        return $this->state(fn () => [
            'status' => TicketStatus::InService,
            'called_at' => now()->subMinutes(2),
            'started_at' => now(),
        ]);
    }

    public function done(): static
    {
        return $this->state(fn () => [
            'status' => TicketStatus::Done,
            'called_at' => now()->subMinutes(20),
            'started_at' => now()->subMinutes(18),
            'completed_at' => now(),
        ]);
    }

    public function cancelled(): static
    {
        return $this->state(fn () => [
            'status' => TicketStatus::Cancelled,
            'completed_at' => now(),
        ]);
    }
}
