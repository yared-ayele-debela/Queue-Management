<?php

namespace App\Services;

use App\Enums\TicketStatus;
use App\Events\ShopQueueUpdated;
use App\Events\TicketUpdated;
use App\Models\Ticket;
use Illuminate\Broadcasting\BroadcastException;
use Illuminate\Support\Facades\Log;

class QueueBroadcaster
{
    public function __construct(
        private readonly QueueService $queueService,
        private readonly TicketNotificationService $notificationService,
    ) {}

    public function broadcastShopChange(int $shopId, ?int $queueId = null, string $reason = 'updated'): void
    {
        $this->safeDispatch(fn () => event(new ShopQueueUpdated($shopId, $queueId, $reason)));
    }

    /**
     * Broadcasts a shop dashboard update plus live position/status updates
     * to the affected ticket and all active tickets remaining in the same queue.
     */
    public function broadcastQueueChange(
        int $shopId,
        int $queueId,
        string $reason,
        ?Ticket $changedTicket = null,
    ): void {
        $this->broadcastShopChange($shopId, $queueId, $reason);

        $dispatchedUuids = [];

        if ($changedTicket) {
            $changedTicket->loadMissing(['shop', 'queue', 'service']);
            $this->dispatchTicketUpdate($changedTicket);
            $dispatchedUuids[$changedTicket->uuid] = true;
        }

        $activeTickets = Ticket::query()
            ->with(['shop', 'queue', 'service'])
            ->forShop($shopId)
            ->where('queue_id', $queueId)
            ->active()
            ->get();

        foreach ($activeTickets as $ticket) {
            if (isset($dispatchedUuids[$ticket->uuid])) {
                continue;
            }
            $this->dispatchTicketUpdate($ticket);
        }

        $this->notificationService->notifyForQueueChange($shopId, $queueId, $changedTicket);
    }

    private function dispatchTicketUpdate(Ticket $ticket): void
    {
        $metrics = $this->queueService->metricsFor($ticket);

        $payload = [
            'uuid' => $ticket->uuid,
            'ticket_number' => $ticket->ticket_number,
            'status' => $ticket->status->value,
            'position' => $metrics['position'],
            'waiting_ahead' => $metrics['waiting_ahead'],
            'estimated_wait_minutes' => $metrics['estimated_wait_minutes'],
            'can_cancel' => in_array($ticket->status, [TicketStatus::Waiting, TicketStatus::Called], true),
            'called_at' => $ticket->called_at?->toIso8601String(),
            'started_at' => $ticket->started_at?->toIso8601String(),
            'completed_at' => $ticket->completed_at?->toIso8601String(),
        ];

        $this->safeDispatch(fn () => event(new TicketUpdated($ticket->uuid, $payload)));
    }

    private function safeDispatch(callable $dispatcher): void
    {
        try {
            $dispatcher();
        } catch (BroadcastException $exception) {
            Log::warning('Broadcast failed (clients will fall back to polling)', [
                'error' => $exception->getMessage(),
            ]);
        }
    }
}
