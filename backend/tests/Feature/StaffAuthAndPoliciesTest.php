<?php

namespace Tests\Feature;

use App\Models\Queue;
use App\Models\Service;
use App\Models\Shop;
use App\Models\Ticket;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Gate;
use Illuminate\Support\Facades\Hash;
use Tests\TestCase;

class StaffAuthAndPoliciesTest extends TestCase
{
    use RefreshDatabase;

    public function test_staff_can_login_access_me_and_logout(): void
    {
        $shop = Shop::factory()->create(['name' => 'Sharp Blades', 'daily_code' => '7711']);
        $user = User::factory()->owner()->for($shop)->create([
            'email' => 'boss@sharpblades.test',
            'password' => Hash::make('secret123'),
        ]);

        // Login
        $loginResponse = $this->postJson('/api/staff/login', [
            'email' => 'BOSS@sharpblades.test',
            'password' => 'secret123',
        ]);

        $loginResponse
            ->assertOk()
            ->assertJsonStructure([
                'token',
                'user' => ['id', 'shop_id', 'name', 'email', 'role', 'shop' => ['id', 'name', 'slug', 'daily_code']],
            ])
            ->assertJsonPath('user.id', $user->id)
            ->assertJsonPath('user.shop.id', $shop->id)
            ->assertJsonPath('user.shop.daily_code', '7711');

        $token = $loginResponse->json('token');

        // /me with token
        $this->withToken($token)
            ->getJson('/api/staff/me')
            ->assertOk()
            ->assertJsonPath('user.email', 'boss@sharpblades.test')
            ->assertJsonPath('user.shop.slug', $shop->slug);

        // Logout revokes token
        $this->withToken($token)
            ->postJson('/api/staff/logout')
            ->assertOk();

        $this->assertDatabaseCount('personal_access_tokens', 0);

        // Clear cached auth guard state and verify revoked token fails
        $this->app['auth']->forgetGuards();

        $this->withToken($token)
            ->getJson('/api/staff/me')
            ->assertUnauthorized();
    }

    public function test_login_fails_with_invalid_credentials(): void
    {
        $shop = Shop::factory()->create();
        User::factory()->for($shop)->create([
            'email' => 'staff@example.test',
            'password' => Hash::make('correct-password'),
        ]);

        $this->postJson('/api/staff/login', [
            'email' => 'staff@example.test',
            'password' => 'wrong-password',
        ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['email']);
    }

    public function test_staff_without_shop_is_blocked_on_login_and_by_middleware(): void
    {
        $userWithoutShop = User::factory()->create([
            'shop_id' => null,
            'email' => 'orphan@example.test',
            'password' => Hash::make('password'),
        ]);

        $this->postJson('/api/staff/login', [
            'email' => 'orphan@example.test',
            'password' => 'password',
        ])->assertForbidden();

        $token = $userWithoutShop->createToken('test')->plainTextToken;

        $this->withToken($token)
            ->getJson('/api/staff/me')
            ->assertForbidden();
    }

    public function test_unauthenticated_request_to_me_returns_401(): void
    {
        $this->getJson('/api/staff/me')->assertUnauthorized();
    }

    public function test_policies_enforce_shop_id_multi_tenant_scoping(): void
    {
        $shopA = Shop::factory()->create();
        $shopB = Shop::factory()->create();

        $ownerA = User::factory()->owner()->for($shopA)->create();
        $staffA = User::factory()->staff()->for($shopA)->create();

        $queueA = Queue::factory()->for($shopA)->create();
        $queueB = Queue::factory()->for($shopB)->create();

        $serviceA = Service::factory()->for($shopA)->create();
        $serviceB = Service::factory()->for($shopB)->create();

        $ticketA = Ticket::factory()->for($shopA)->for($queueA)->create();
        $ticketB = Ticket::factory()->for($shopB)->for($queueB)->create();

        // ShopPolicy
        $this->assertTrue(Gate::forUser($ownerA)->allows('view', $shopA));
        $this->assertTrue(Gate::forUser($ownerA)->allows('update', $shopA));
        $this->assertTrue(Gate::forUser($staffA)->allows('view', $shopA));
        $this->assertFalse(Gate::forUser($staffA)->allows('update', $shopA));
        $this->assertFalse(Gate::forUser($ownerA)->allows('view', $shopB));
        $this->assertFalse(Gate::forUser($ownerA)->allows('update', $shopB));

        // QueuePolicy
        $this->assertTrue(Gate::forUser($staffA)->allows('view', $queueA));
        $this->assertTrue(Gate::forUser($staffA)->allows('update', $queueA));
        $this->assertTrue(Gate::forUser($staffA)->allows('delete', $queueA));
        $this->assertFalse(Gate::forUser($staffA)->allows('view', $queueB));
        $this->assertFalse(Gate::forUser($staffA)->allows('update', $queueB));
        $this->assertFalse(Gate::forUser($staffA)->allows('delete', $queueB));

        // ServicePolicy
        $this->assertTrue(Gate::forUser($staffA)->allows('view', $serviceA));
        $this->assertTrue(Gate::forUser($staffA)->allows('update', $serviceA));
        $this->assertFalse(Gate::forUser($staffA)->allows('view', $serviceB));
        $this->assertFalse(Gate::forUser($staffA)->allows('delete', $serviceB));

        // TicketPolicy
        $this->assertTrue(Gate::forUser($staffA)->allows('view', $ticketA));
        $this->assertTrue(Gate::forUser($staffA)->allows('update', $ticketA));
        $this->assertFalse(Gate::forUser($staffA)->allows('view', $ticketB));
        $this->assertFalse(Gate::forUser($staffA)->allows('update', $ticketB));
        $this->assertFalse(Gate::forUser($staffA)->allows('delete', $ticketB));
    }
}
