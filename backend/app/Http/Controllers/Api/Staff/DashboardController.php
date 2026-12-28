<?php

namespace App\Http\Controllers\Api\Staff;

use App\Http\Controllers\Controller;
use App\Http\Resources\StaffQueueResource;
use App\Http\Resources\StaffServiceResource;
use App\Http\Resources\StaffShopResource;
use App\Models\Queue;
use App\Models\Service;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class DashboardController extends Controller
{
    public function show(Request $request): JsonResponse
    {
        $shop = $request->user()->shop;

        $queues = Queue::query()
            ->forShop($shop->id)
            ->orderBy('id')
            ->with([
                'tickets' => fn ($query) => $query
                    ->forShop($shop->id)
                    ->active()
                    ->with('service')
                    ->orderBy('sort_order')
                    ->orderBy('id'),
            ])
            ->get();

        $services = Service::query()
            ->forShop($shop->id)
            ->orderBy('id')
            ->get();

        return response()->json([
            'shop' => new StaffShopResource($shop),
            'queues' => StaffQueueResource::collection($queues),
            'services' => StaffServiceResource::collection($services),
        ]);
    }
}
