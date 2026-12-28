<?php

namespace Database\Factories;

use App\Enums\ShopStatus;
use App\Enums\ShopType;
use App\Models\Shop;
use Illuminate\Database\Eloquent\Factories\Factory;
use Illuminate\Support\Str;

/**
 * @extends \Illuminate\Database\Eloquent\Factories\Factory<\App\Models\Shop>
 */
class ShopFactory extends Factory
{
    protected $model = Shop::class;

    public function definition(): array
    {
        $name = fake()->company();

        return [
            'name' => $name,
            'slug' => Str::slug($name).'-'.fake()->unique()->numberBetween(100, 9999),
            'type' => fake()->randomElement(ShopType::cases()),
            'timezone' => 'UTC',
            'address' => fake()->streetAddress(),
            'latitude' => fake()->latitude(),
            'longitude' => fake()->longitude(),
            'daily_code' => Shop::generateDailyCode(),
            'daily_code_date' => today(),
            'no_show_minutes' => 5,
            'status' => ShopStatus::Active,
        ];
    }

    public function inactive(): static
    {
        return $this->state(fn () => [
            'status' => ShopStatus::Inactive,
        ]);
    }
}
