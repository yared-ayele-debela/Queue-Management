<?php

namespace App\Http\Controllers\Api\Staff;

use App\Enums\ShopStatus;
use App\Enums\TicketStatus;
use App\Http\Controllers\Controller;
use App\Http\Requests\Staff\MoveBackTicketRequest;
use App\Http\Requests\Staff\StoreWalkInTicketRequest;
use App\Http\Resources\StaffTicketResource;
use App\Models\Queue;
use App\Models\Service;
use App\Models\Shop;
use App\Models\Ticket;
use App\Services\QueueBroadcaster;
use App\Services\QueueService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Gate;
use Illuminate\Validation\ValidationException;

class TicketController extends Controller
{
    public function walkIn(StoreWalkInTicketRequest $request, QueueService $queueService): JsonResponse
    {
        Gate::authorize('create', Ticket::class);

        /** @var Shop $shop */
        $shop = $request->user()->shop;

        if ($shop->status !== ShopStatus::Active) {
            return response()->json([
                'message' => 'This shop is not currently open to add new tickets.',
            ], 403);
        }

        $validated = $request->validated();

        $queue = Queue::query()
            ->forShop($shop->id)
            ->where('id', $validated['queue_id'])
            ->where('is_active', true)
            ->first();

        if (! $queue) {
            throw ValidationException::withMessages([
                'queue_id' => ['The selected queue is not active for your shop.'],
            ]);
        }

        $service = null;
        if (! empty($validated['service_id'])) {
            $service = Service::query()
                ->forShop($shop->id)
                ->where('id', $validated['service_id'])
                ->where('is_active', true)
                ->first();

            if (! $service) {
                throw ValidationException::withMessages([
                    'service_id' => ['The selected service is not active for your shop.'],
                ]);
            }
        }

        $normalizedPhone = null;
        if (! empty($validated['customer_phone'])) {
            $normalizedPhone = $queueService->normalizePhone($validated['customer_phone']);
            if (strlen(ltrim($normalizedPhone, '+')) < 7) {
                throw ValidationException::withMessages([
                    'customer_phone' => ['Please enter a valid phone number.'],
                ]);
            }
        }

        $ticket = DB::transaction(function () use ($shop, $queue, $service, $validated, $normalizedPhone) {
            Shop::whereKey($shop->id)->lockForUpdate()->first();

            $now = now();
            $ticketDate = $now->copy()->timezone($shop->timezone ?: 'UTC')->toDateString();

            $nextTicketNumber = (int) Ticket::query()
                ->forShop($shop->id)
                ->whereDate('ticket_date', $ticketDate)
                ->max('ticket_number') + 1;

            $nextSortOrder = (int) Ticket::query()
                ->forShop($shop->id)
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
                'customer_name' => trim($validated['customer_name']),
                'customer_phone' => $normalizedPhone,
                'device_token' => null,
                'party_size' => (int) ($validated['party_size'] ?? 1),
                'status' => TicketStatus::Waiting,
                'joined_at' => $now,
                'notes' => isset($validated['notes']) ? trim((string) $validated['notes']) : null,
            ]);
        });

        $ticket->load('service');
        app(QueueBroadcaster::class)->broadcastQueueChange(
            $shop->id,
            $queue->id,
            'walk_in_added',
            $ticket
        );

        return response()->json([
            'ticket' => new StaffTicketResource($ticket),
        ], 201);
    }

    public function callNext(Request $request, Queue $queue): JsonResponse
    {
        Gate::authorize('update', $queue);

        $ticket = DB::transaction(function () use ($queue) {
            $next = Ticket::query()
                ->forShop($queue->shop_id)
                ->where('queue_id', $queue->id)
                ->where('status', TicketStatus::Waiting)
                ->orderBy('sort_order')
                ->orderBy('id')
                ->lockForUpdate()
                ->first();

            if (! $next) {
                return null;
            }

            $next->update([
                'status' => TicketStatus::Called,
                'called_at' => now(),
            ]);

            return $next;
        });

        if (! $ticket) {
            return response()->json([
                'message' => 'No waiting customers in this queue.',
            ], 422);
        }

        $ticket->load('service');
        app(QueueBroadcaster::class)->broadcastQueueChange(
            $queue->shop_id,
            $queue->id,
            'ticket_called',
            $ticket
        );

        return response()->json([
            'ticket' => new StaffTicketResource($ticket),
        ]);
    }

    public function start(Ticket $ticket): JsonResponse
    {
        Gate::authorize('update', $ticket);

        if (! in_array($ticket->status, [TicketStatus::Waiting, TicketStatus::Called], true)) {
            return response()->json([
                'message' => 'Only waiting or called tickets can be started.',
            ], 422);
        }

        $now = now();
        $ticket->update([
            'status' => TicketStatus::InService,
            'called_at' => $ticket->called_at ?? $now,
            'started_at' => $now,
        ]);

        $fresh = $ticket->fresh(['service']);
        app(QueueBroadcaster::class)->broadcastQueueChange(
            $fresh->shop_id,
            $fresh->queue_id,
            'ticket_started',
            $fresh
        );

        return response()->json([
            'ticket' => new StaffTicketResource($fresh),
        ]);
    }

    public function done(Ticket $ticket): JsonResponse
    {
        Gate::authorize('update', $ticket);

        if (! in_array($ticket->status, [TicketStatus::Called, TicketStatus::InService], true)) {
            return response()->json([
                'message' => 'Only called or in-service tickets can be marked done.',
            ], 422);
        }

        $now = now();
        $ticket->update([
            'status' => TicketStatus::Done,
            'started_at' => $ticket->started_at ?? $now,
            'completed_at' => $now,
        ]);

        $fresh = $ticket->fresh(['service']);
        app(QueueBroadcaster::class)->broadcastQueueChange(
            $fresh->shop_id,
            $fresh->queue_id,
            'ticket_done',
            $fresh
        );

        return response()->json([
            'ticket' => new StaffTicketResource($fresh),
        ]);
    }

    public function skip(Ticket $ticket): JsonResponse
    {
        Gate::authorize('update', $ticket);

        if (! in_array($ticket->status, [TicketStatus::Waiting, TicketStatus::Called], true)) {
            return response()->json([
                'message' => 'Only waiting or called tickets can be skipped.',
            ], 422);
        }

        $ticket->update([
            'status' => TicketStatus::Skipped,
            'completed_at' => now(),
        ]);

        $fresh = $ticket->fresh(['service']);
        app(QueueBroadcaster::class)->broadcastQueueChange(
            $fresh->shop_id,
            $fresh->queue_id,
            'ticket_skipped',
            $fresh
        );

        return response()->json([
            'ticket' => new StaffTicketResource($fresh),
        ]);
    }

    public function moveBack(MoveBackTicketRequest $request, Ticket $ticket): JsonResponse
    {
        Gate::authorize('update', $ticket);

        if (! in_array($ticket->status, [TicketStatus::Waiting, TicketStatus::Called], true)) {
            return response()->json([
                'message' => 'Only waiting or called tickets can be moved back.',
            ], 422);
        }

        $positions = (int) ($request->validated('positions') ?? 2);

        $updated = DB::transaction(function () use ($ticket, $positions) {
            $wasWaiting = $ticket->status === TicketStatus::Waiting;
            $ticketDate = $ticket->ticket_date->toDateString();

            $others = Ticket::query()
                ->forShop($ticket->shop_id)
                ->where('queue_id', $ticket->queue_id)
                ->whereDate('ticket_date', $ticketDate)
                ->where('status', TicketStatus::Waiting)
                ->where('id', '!=', $ticket->id)
                ->orderBy('sort_order')
                ->orderBy('id')
                ->lockForUpdate()
                ->get();

            if ($wasWaiting) {
                $currentIndex = $others->filter(function (Ticket $other) use ($ticket) {
                    return $other->sort_order < $ticket->sort_order
                        || ($other->sort_order === $ticket->sort_order && $other->id < $ticket->id);
                })->count();

                $insertIndex = min($currentIndex + $positions, $others->count());
            } else {
                $insertIndex = min($positions, $others->count());
            }

            $ordered = $others->all();
            array_splice($ordered, $insertIndex, 0, [$ticket]);

            foreach ($ordered as $index => $item) {
                $attributes = ['sort_order' => $index + 1];
                if ($item->id === $ticket->id) {
                    $attributes['status'] = TicketStatus::Waiting;
                    $attributes['called_at'] = null;
                    $attributes['called_notified_at'] = null;
                }
                $item->update($attributes);
            }

            return $ticket->fresh(['service']);
        });

        app(QueueBroadcaster::class)->broadcastQueueChange(
            $updated->shop_id,
            $updated->queue_id,
            'ticket_moved_back',
            $updated
        );

        return response()->json([
            'ticket' => new StaffTicketResource($updated),
        ]);
    }

    public function destroy(Ticket $ticket): JsonResponse
    {
        Gate::authorize('delete', $ticket);

        if (! $ticket->status->isActive()) {
            return response()->json([
                'message' => 'Ticket is already closed.',
            ], 422);
        }

        $ticket->update([
            'status' => TicketStatus::Cancelled,
            'completed_at' => now(),
        ]);

        $fresh = $ticket->fresh(['service']);
        app(QueueBroadcaster::class)->broadcastQueueChange(
            $fresh->shop_id,
            $fresh->queue_id,
            'ticket_removed',
            $fresh
        );

        return response()->json([
            'ticket' => new StaffTicketResource($fresh),
            'message' => 'Ticket removed from queue.',
        ]);
    }
}
