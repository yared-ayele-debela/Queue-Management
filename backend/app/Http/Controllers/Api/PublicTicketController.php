<?php

namespace App\Http\Controllers\Api;

use App\Enums\ShopStatus;
use App\Enums\TicketStatus;
use App\Http\Controllers\Controller;
use App\Http\Requests\Public\CancelTicketRequest;
use App\Http\Requests\Public\JoinQueueRequest;
use App\Http\Resources\PublicTicketResource;
use App\Models\Queue;
use App\Models\Service;
use App\Models\Shop;
use App\Models\Ticket;
use App\Services\QueueBroadcaster;
use App\Services\QueueService;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Illuminate\Validation\ValidationException;

class PublicTicketController extends Controller
{
    public function store(JoinQueueRequest $request, string $slug, QueueService $queueService): JsonResponse
    {
        $shop = Shop::where('slug', $slug)->firstOrFail();

        if ($shop->status !== ShopStatus::Active) {
            return response()->json([
                'message' => 'This shop is not currently open for queue check-ins.',
            ], 403);
        }

        $validated = $request->validated();

        // Physical presence check: mandatory daily code match
        $expectedCode = strtolower(trim((string) $shop->daily_code));
        $providedCode = strtolower(trim((string) $validated['daily_code']));

        if ($expectedCode === '' || ! hash_equals($expectedCode, $providedCode)) {
            throw ValidationException::withMessages([
                'daily_code' => ['Invalid daily code. Please enter the code shown inside the shop.'],
            ]);
        }

        // Soft geolocation check (~150m): never blocks joining on its own
        $locationCheck = null;
        if (
            isset($validated['lat'], $validated['lng'])
            && $shop->latitude !== null
            && $shop->longitude !== null
        ) {
            $distance = $queueService->distanceMeters(
                (float) $shop->latitude,
                (float) $shop->longitude,
                (float) $validated['lat'],
                (float) $validated['lng']
            );
            $withinRange = $distance <= QueueService::SOFT_GEO_RADIUS_METERS;
            $locationCheck = [
                'checked' => true,
                'distance_meters' => $distance,
                'within_range' => $withinRange,
            ];

            if (! $withinRange) {
                Log::info('Customer joined outside soft geolocation radius', [
                    'shop_id' => $shop->id,
                    'distance_meters' => $distance,
                ]);
            }
        }

        $queue = Queue::query()
            ->where('id', $validated['queue_id'])
            ->where('shop_id', $shop->id)
            ->where('is_active', true)
            ->first();

        if (! $queue) {
            throw ValidationException::withMessages([
                'queue_id' => ['The selected queue is not available for this shop.'],
            ]);
        }

        $service = null;
        if (! empty($validated['service_id'])) {
            $service = Service::query()
                ->where('id', $validated['service_id'])
                ->where('shop_id', $shop->id)
                ->where('is_active', true)
                ->first();

            if (! $service) {
                throw ValidationException::withMessages([
                    'service_id' => ['The selected service is not available for this shop.'],
                ]);
            }
        }

        $normalizedPhone = $queueService->normalizePhone($validated['phone']);
        if (strlen(ltrim($normalizedPhone, '+')) < 7) {
            throw ValidationException::withMessages([
                'phone' => ['Please enter a valid phone number.'],
            ]);
        }

        $deviceToken = $validated['device_token'];

        // Duplicate prevention: one active ticket per device token and per phone per shop
        $existingTicket = Ticket::query()
            ->with(['shop', 'queue', 'service'])
            ->where('shop_id', $shop->id)
            ->active()
            ->where(function ($query) use ($deviceToken, $normalizedPhone) {
                $query->where('device_token', $deviceToken)
                    ->orWhere('customer_phone', $normalizedPhone);
            })
            ->latest('id')
            ->first();

        if ($existingTicket) {
            return response()->json([
                'ticket' => new PublicTicketResource($existingTicket),
                'already_in_queue' => true,
                'location_check' => $locationCheck,
            ], 200);
        }

        $ticket = DB::transaction(function () use ($shop, $queue, $service, $validated, $normalizedPhone, $deviceToken) {
            Shop::whereKey($shop->id)->lockForUpdate()->first();

            $now = now();
            $ticketDate = $now->copy()->timezone($shop->timezone ?: 'UTC')->toDateString();

            $nextTicketNumber = (int) Ticket::query()
                ->where('shop_id', $shop->id)
                ->whereDate('ticket_date', $ticketDate)
                ->max('ticket_number') + 1;

            $nextSortOrder = (int) Ticket::query()
                ->where('shop_id', $shop->id)
                ->where('queue_id', $queue->id)
                ->whereDate('ticket_date', $ticketDate)
                ->max('sort_order') + 1;

            return Ticket::create([
                'shop_id' => $shop->id,
                'queue_id' => $queue->id,
                'service_id' => $service?->id,
                'ticket_date' => $ticketDate,
                'ticket_number' => $nextTicketNumber,
                'sort_order' => $nextSortOrder,
                'customer_name' => trim($validated['name']),
                'customer_phone' => $normalizedPhone,
                'device_token' => $deviceToken,
                'party_size' => (int) ($validated['party_size'] ?? 1),
                'status' => TicketStatus::Waiting,
                'joined_at' => $now,
            ]);
        });

        $ticket->load(['shop', 'queue', 'service']);
        app(QueueBroadcaster::class)->broadcastQueueChange(
            $shop->id,
            $queue->id,
            'ticket_joined',
            $ticket
        );

        return response()->json([
            'ticket' => new PublicTicketResource($ticket),
            'already_in_queue' => false,
            'location_check' => $locationCheck,
        ], 201);
    }

    public function show(string $ticketUuid): JsonResponse
    {
        $ticket = Ticket::query()
            ->with(['shop', 'queue', 'service'])
            ->where('uuid', $ticketUuid)
            ->firstOrFail();

        return response()->json([
            'ticket' => new PublicTicketResource($ticket),
        ]);
    }

    public function cancel(CancelTicketRequest $request, string $ticketUuid): JsonResponse
    {
        $ticket = Ticket::query()
            ->with(['shop', 'queue', 'service'])
            ->where('uuid', $ticketUuid)
            ->firstOrFail();

        $providedToken = $request->validated('device_token');
        if ($providedToken && $ticket->device_token && ! hash_equals($ticket->device_token, $providedToken)) {
            return response()->json([
                'message' => 'You are not authorized to cancel this ticket.',
            ], 403);
        }

        if ($ticket->status === TicketStatus::Cancelled) {
            return response()->json([
                'ticket' => new PublicTicketResource($ticket),
            ]);
        }

        if (! in_array($ticket->status, [TicketStatus::Waiting, TicketStatus::Called], true)) {
            return response()->json([
                'message' => 'This ticket can no longer be cancelled.',
            ], 422);
        }

        $ticket->update([
            'status' => TicketStatus::Cancelled,
            'completed_at' => now(),
        ]);

        $fresh = $ticket->fresh(['shop', 'queue', 'service']);
        app(QueueBroadcaster::class)->broadcastQueueChange(
            $fresh->shop_id,
            $fresh->queue_id,
            'ticket_cancelled',
            $fresh
        );

        return response()->json([
            'ticket' => new PublicTicketResource($fresh),
        ]);
    }
}
