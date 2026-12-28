<?php

namespace App\Http\Controllers\Api\Staff;

use App\Enums\ShopStatus;
use App\Enums\UserRole;
use App\Http\Controllers\Controller;
use App\Http\Requests\Staff\LoginRequest;
use App\Http\Requests\Staff\RegisterOwnerRequest;
use App\Http\Resources\StaffUserResource;
use App\Models\Queue;
use App\Models\Service;
use App\Models\Shop;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;

class AuthController extends Controller
{
    public function register(RegisterOwnerRequest $request): JsonResponse
    {
        $validated = $request->validated();

        $user = DB::transaction(function () use ($validated) {
            $timezone = $validated['timezone'] ?? 'UTC';
            $slug = ! empty($validated['shop_slug'])
                ? strtolower(trim($validated['shop_slug']))
                : $this->generateUniqueSlug($validated['shop_name']);

            $shop = Shop::create([
                'name' => trim($validated['shop_name']),
                'slug' => $slug,
                'type' => $validated['shop_type'],
                'timezone' => $timezone,
                'address' => isset($validated['address']) ? trim((string) $validated['address']) : null,
                'daily_code' => Shop::generateDailyCode(),
                'daily_code_date' => now($timezone)->toDateString(),
                'no_show_minutes' => (int) ($validated['no_show_minutes'] ?? 5),
                'notify_before_count' => (int) ($validated['notify_before_count'] ?? 1),
                'status' => ShopStatus::Active,
            ]);

            foreach ($validated['queues'] ?? [] as $queueData) {
                Queue::create([
                    'shop_id' => $shop->id,
                    'name' => trim($queueData['name']),
                    'is_active' => true,
                ]);
            }

            foreach ($validated['services'] ?? [] as $serviceData) {
                Service::create([
                    'shop_id' => $shop->id,
                    'name' => trim($serviceData['name']),
                    'avg_duration_minutes' => (int) $serviceData['avg_duration_minutes'],
                    'is_active' => true,
                ]);
            }

            return User::create([
                'shop_id' => $shop->id,
                'name' => trim($validated['name']),
                'email' => strtolower(trim($validated['email'])),
                'password' => $validated['password'],
                'role' => UserRole::Owner,
            ]);
        });

        $user->load('shop');
        $token = $user->createToken('staff-web')->plainTextToken;

        return response()->json([
            'token' => $token,
            'user' => new StaffUserResource($user),
        ], 201);
    }

    private function generateUniqueSlug(string $shopName): string
    {
        $base = Str::slug($shopName) ?: 'shop';
        $slug = $base;
        $counter = 2;

        while (Shop::where('slug', $slug)->exists()) {
            $slug = "{$base}-{$counter}";
            $counter++;
        }

        return $slug;
    }

    public function login(LoginRequest $request): JsonResponse
    {
        $email = strtolower(trim($request->string('email')->toString()));
        $user = User::with('shop')->whereRaw('LOWER(email) = ?', [$email])->first();

        if (! $user || ! Hash::check($request->string('password')->toString(), $user->password)) {
            throw ValidationException::withMessages([
                'email' => ['The provided credentials are incorrect.'],
            ]);
        }

        if (! $user->shop_id || ! $user->shop) {
            return response()->json([
                'message' => 'No shop is associated with this staff account.',
            ], 403);
        }

        $deviceName = $request->string('device_name')->toString() ?: 'staff-web';
        $token = $user->createToken($deviceName)->plainTextToken;

        return response()->json([
            'token' => $token,
            'user' => new StaffUserResource($user),
        ]);
    }

    public function logout(Request $request): JsonResponse
    {
        $request->user()->currentAccessToken()?->delete();

        return response()->json([
            'message' => 'Logged out successfully.',
        ]);
    }

    public function me(Request $request): JsonResponse
    {
        return response()->json([
            'user' => new StaffUserResource($request->user()),
        ]);
    }
}
