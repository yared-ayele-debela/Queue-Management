<?php

namespace App\Services;

use App\Enums\TicketStatus;
use App\Jobs\SendTicketNotificationJob;
use App\Models\Shop;
use App\Models\Ticket;

class TicketNotificationService
{
    public function __construct(
        private readonly QueueService $queueService,
    ) {}

    /**
     * Evaluate a queue after a change and dispatch queued SMS jobs for:
     * - any newly called ticket not yet notified for this call
     * - any waiting ticket within the shop's configurable notify_before_count threshold
     */
    public function notifyForQueueChange(int $shopId, int $queueId, ?Ticket $changedTicket = null): void
    {
        $shop = Shop::find($shopId);
        if (! $shop) {
            return;
        }

        $smsEnabled = $shop->smsEnabled();
        $threshold = max(0, (int) ($shop->notify_before_count ?? 1));

        if (
            $changedTicket
            && $changedTicket->status === TicketStatus::Called
            && $changedTicket->called_notified_at === null
        ) {
            $updated = Ticket::query()
                ->whereKey($changedTicket->id)
                ->whereNull('called_notified_at')
                ->update(['called_notified_at' => now()]);

            if ($updated > 0 && $smsEnabled && ! empty($changedTicket->customer_phone)) {
                SendTicketNotificationJob::dispatch($changedTicket->id, 'called');
            }
        }

        $waitingTickets = Ticket::query()
            ->forShop($shopId)
            ->where('queue_id', $queueId)
            ->where('status', TicketStatus::Waiting)
            ->whereNull('near_notified_at')
            ->orderBy('sort_order')
            ->orderBy('id')
            ->get();

        foreach ($waitingTickets as $ticket) {
            $waitingAhead = $this->queueService->waitingAheadCount($ticket);

            if ($waitingAhead > $threshold) {
                continue;
            }

            $updated = Ticket::query()
                ->whereKey($ticket->id)
                ->whereNull('near_notified_at')
                ->update(['near_notified_at' => now()]);

            if ($updated > 0 && $smsEnabled && ! empty($ticket->customer_phone)) {
                SendTicketNotificationJob::dispatch($ticket->id, 'near', $waitingAhead);
            }
        }
    }
}
