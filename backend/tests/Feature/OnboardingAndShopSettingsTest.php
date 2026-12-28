<?php

namespace Tests\Feature;

use App\Enums\ShopType;
use App\Enums\UserRole;
use App\Models\Shop;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class OnboardingAndShopSettingsTest extends TestCase
{
    use RefreshDatabase;

    public function test_owner_can_register_new_shop_with_queues_and_services(): void
    {
        $response = $this->postJson('/api/staff/register', [
            'name' => 'Maya Clinic Owner',
            'email' => 'maya@cityclinic.test',
            'password' => 'strongpass123',
            'password_confirmation' => 'strongpass123',
            'shop_name' => 'City Health Clinic',
            'shop_type' => ShopType::Clinic->value,
            'timezone' => 'America/New_York',
            'address' => '450 Health Blvd',
            'queues' => [
                ['name' => 'Dr. Patel'],
                ['name' => 'Nurse Station'],
            ],
            'services' => [
                ['name' => 'General Checkup', 'avg_duration_minutes' => 20],
                ['name' => 'Vaccination', 'avg_duration_minutes' => 10],
            ],
        ]);

        $response
            ->assertCreated()
            ->assertJsonStructure([
                'token',
                'user' => ['id', 'shop_id', 'name', 'email', 'role', 'shop' => ['id', 'slug', 'daily_code']],
            ])
            ->assertJsonPath('user.role', UserRole::Owner->value)
            ->assertJsonPath('user.shop.slug', 'city-health-clinic')
            ->assertJsonPath('user.shop.sms_enabled', true);

        $shop = Shop::where('slug', 'city-health-clinic')->firstOrFail();
        $this->assertMatchesRegularExpression('/^\d{4}$/', $shop->daily_code);
        $this->assertEquals(2, $shop->queues()->count());
        $this->assertEquals(2, $shop->services()->count());

        // Registering a second shop with the same name auto-suffixes the slug
        $second = $this->postJson('/api/staff/register', [
            'name' => 'Second Owner',
            'email' => 'second@cityclinic.test',
            'password' => 'strongpass123',
            'password_confirmation' => 'strongpass123',
            'shop_name' => 'City Health Clinic',
            'shop_type' => ShopType::Clinic->value,
        ])->assertCreated();

        $this->assertEquals('city-health-clinic-2', $second->json('user.shop.slug'));
    }

    public function test_register_validates_duplicate_email_and_slug(): void
    {
        $existingShop = Shop::factory()->create(['slug' => 'taken-slug']);
        User::factory()->for($existingShop)->create(['email' => 'taken@example.test']);

        $this->postJson('/api/staff/register', [
            'name' => 'Dup Test',
            'email' => 'taken@example.test',
            'password' => 'strongpass123',
            'password_confirmation' => 'strongpass123',
            'shop_name' => 'Another Shop',
            'shop_slug' => 'taken-slug',
            'shop_type' => ShopType::Barbershop->value,
        ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['email', 'shop_slug']);
    }

    public function test_owner_can_update_shop_settings_but_regular_staff_cannot(): void
    {
        $shop = Shop::factory()->create(['name' => 'Old Name', 'no_show_minutes' => 5]);
        $owner = User::factory()->owner()->for($shop)->create();
        $staff = User::factory()->staff()->for($shop)->create();

        Sanctum::actingAs($staff);
        $this->patchJson('/api/staff/shop', ['name' => 'Unauthorized Rename'])
            ->assertForbidden();

        Sanctum::actingAs($owner);
        $this->patchJson('/api/staff/shop', [
            'name' => 'Updated Name',
            'no_show_minutes' => 8,
            'notify_before_count' => 2,
            'address' => '999 Oak Ave',
        ])
            ->assertOk()
            ->assertJsonPath('shop.name', 'Updated Name')
            ->assertJsonPath('shop.no_show_minutes', 8)
            ->assertJsonPath('shop.notify_before_count', 2)
            ->assertJsonPath('shop.address', '999 Oak Ave');
    }
}
