<?php

namespace App\Jobs;

use App\Contracts\NotificationChannel;
use App\Enums\TicketStatus;
use App\Models\Ticket;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Queue\Queueable;

class SendTicketNotificationJob implements ShouldQueue
{
    use Queueable;

    public int $tries = 3;

    /**
     * @var list<int>
     */
    public array $backoff = [10, 30, 60];

    public function __construct(
        public readonly int $ticketId,
        public readonly string $type,
        public readonly ?int $waitingAhead = null,
    ) {}

    public function handle(NotificationChannel $channel): void
    {
        $ticket = Ticket::query()
            ->with(['shop', 'queue'])
            ->find($this->ticketId);

        if (! $ticket || ! $ticket->customer_phone || ! $ticket->shop) {
            return;
        }

        if (! $ticket->shop->smsEnabled()) {
            return;
        }

        if ($this->type === 'called' && $ticket->status !== TicketStatus::Called) {
            return;
        }

        if ($this->type === 'near' && $ticket->status !== TicketStatus::Waiting) {
            return;
        }

        $message = $this->buildMessage($ticket);

        $channel->send($ticket->customer_phone, $message, [
            'ticket_id' => $ticket->id,
            'shop_id' => $ticket->shop_id,
            'type' => $this->type,
        ]);
    }

    private function buildMessage(Ticket $ticket): string
    {
        $shopName = $ticket->shop->name;
        $queueName = $ticket->queue?->name ?? 'the counter';
        $number = $ticket->ticket_number;

        if ($this->type === 'called') {
            return "{$shopName}: Ticket #{$number} — it's your turn! Please head to {$queueName} now.";
        }

        $ahead = $this->waitingAhead ?? 0;
        $aheadText = match (true) {
            $ahead <= 0 => "You're next in line!",
            $ahead === 1 => '1 person ahead of you.',
            default => "{$ahead} people ahead of you.",
        };

        return "{$shopName}: Ticket #{$number} — your turn is near ({$aheadText}) Please stay close to {$queueName}.";
    }
}
