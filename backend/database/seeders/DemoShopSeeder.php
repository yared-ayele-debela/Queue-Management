<?php

namespace Database\Seeders;

use App\Enums\ShopStatus;
use App\Enums\ShopType;
use App\Enums\UserRole;
use App\Models\Queue;
use App\Models\Service;
use App\Models\Shop;
use App\Models\User;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\Hash;

class DemoShopSeeder extends Seeder
{
    public function run(): void
    {
        $shop = Shop::updateOrCreate(
            ['slug' => 'classic-cuts'],
            [
                'name' => 'Classic Cuts Barbershop',
                'type' => ShopType::Barbershop,
                'timezone' => 'UTC',
                'address' => '123 Main St, Downtown',
                'latitude' => 40.7128000,
                'longitude' => -74.0060000,
                'daily_code' => '4821',
                'daily_code_date' => today(),
                'no_show_minutes' => 5,
                'status' => ShopStatus::Active,
            ]
        );

        foreach (['Chair 1', 'Chair 2'] as $queueName) {
            Queue::firstOrCreate(
                ['shop_id' => $shop->id, 'name' => $queueName],
                ['is_active' => true]
            );
        }

        $services = [
            ['name' => 'Classic Haircut', 'avg_duration_minutes' => 30],
            ['name' => 'Beard Trim', 'avg_duration_minutes' => 15],
            ['name' => 'Haircut & Beard', 'avg_duration_minutes' => 45],
        ];

        foreach ($services as $service) {
            Service::updateOrCreate(
                ['shop_id' => $shop->id, 'name' => $service['name']],
                [
                    'avg_duration_minutes' => $service['avg_duration_minutes'],
                    'is_active' => true,
                ]
            );
        }

        User::firstOrCreate(
            ['email' => 'owner@classiccuts.test'],
            [
                'shop_id' => $shop->id,
                'name' => 'Alex Barber',
                'password' => Hash::make('password'),
                'role' => UserRole::Owner,
                'email_verified_at' => now(),
            ]
        );
    }
}
