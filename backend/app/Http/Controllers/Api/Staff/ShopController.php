<?php

namespace App\Http\Controllers\Api\Staff;

use App\Http\Controllers\Controller;
use App\Http\Requests\Staff\UpdateShopRequest;
use App\Http\Resources\StaffShopResource;
use App\Models\Shop;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Gate;

class ShopController extends Controller
{
    public function update(UpdateShopRequest $request): JsonResponse
    {
        /** @var Shop $shop */
        $shop = $request->user()->shop;
        Gate::authorize('update', $shop);

        $validated = $request->validated();
        if (array_key_exists('name', $validated)) {
            $validated['name'] = trim($validated['name']);
        }
        if (array_key_exists('address', $validated) && $validated['address'] !== null) {
            $validated['address'] = trim($validated['address']);
        }

        $shop->update($validated);

        return response()->json([
            'shop' => new StaffShopResource($shop->fresh()),
        ]);
    }

    public function regenerateDailyCode(Request $request): JsonResponse
    {
        /** @var Shop $shop */
        $shop = $request->user()->shop;
        Gate::authorize('view', $shop);

        $previous = $shop->daily_code;
        do {
            $newCode = Shop::generateDailyCode();
        } while ($newCode === $previous);

        $shop->update([
            'daily_code' => $newCode,
            'daily_code_date' => now($shop->timezone ?: 'UTC')->toDateString(),
        ]);

        return response()->json([
            'shop' => new StaffShopResource($shop->fresh()),
        ]);
    }
}
