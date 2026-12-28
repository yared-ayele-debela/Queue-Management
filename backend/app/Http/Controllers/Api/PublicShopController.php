<?php

namespace App\Http\Controllers\Api;

use App\Enums\TicketStatus;
use App\Http\Controllers\Controller;
use App\Http\Resources\PublicShopResource;
use App\Models\Shop;
use App\Models\Ticket;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Str;

class PublicShopController extends Controller
{
    public function show(Request $request, string $slug): JsonResponse
    {
        $shop = Shop::query()
            ->with([
                'queues' => fn ($query) => $query
                    ->where('is_active', true)
                    ->orderBy('id')
                    ->withCount([
                        'tickets as waiting_tickets_count' => fn ($tickets) => $tickets
                            ->where('status', TicketStatus::Waiting),
                    ]),
                'services' => fn ($query) => $query
                    ->where('is_active', true)
                    ->orderBy('id'),
            ])
            ->where('slug', $slug)
            ->firstOrFail();

        $activeTicketUuid = null;
        $deviceToken = $request->query('device_token') ?? $request->header('X-Device-Token');

        if (is_string($deviceToken) && Str::isUuid($deviceToken)) {
            $activeTicketUuid = Ticket::query()
                ->where('shop_id', $shop->id)
                ->where('device_token', $deviceToken)
                ->active()
                ->latest('id')
                ->value('uuid');
        }

        return response()->json([
            'shop' => new PublicShopResource($shop, $activeTicketUuid),
        ]);
    }
}
