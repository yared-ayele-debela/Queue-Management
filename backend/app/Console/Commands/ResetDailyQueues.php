<?php

namespace App\Console\Commands;

use App\Enums\ShopStatus;
use App\Enums\TicketStatus;
use App\Models\Shop;
use App\Models\Ticket;
use App\Services\QueueBroadcaster;
use Illuminate\Console\Command;

class ResetDailyQueues extends Command
{
    protected $signature = 'queues:daily-reset {--dry-run : Preview daily resets without modifying records}';

    protected $description = 'Rotate daily check-in codes and close previous-day stale tickets per shop timezone so daily numbering resets cleanly';

    public function handle(QueueBroadcaster $broadcaster): int
    {
        $dryRun = (bool) $this->option('dry-run');
        $now = now();
        $rotatedShops = 0;
        $closedTickets = 0;

        Shop::query()
            ->where('status', ShopStatus::Active)
            ->orderBy('id')
            ->chunkById(100, function ($shops) use ($broadcaster, $dryRun, $now, &$rotatedShops, &$closedTickets) {
                foreach ($shops as $shop) {
                    $shopToday = $now->copy()->timezone($shop->timezone ?: 'UTC')->toDateString();
                    $codeDate = $shop->daily_code_date?->toDateString();

                    if ($codeDate === null || $codeDate < $shopToday) {
                        $rotatedShops++;

                        if (! $dryRun) {
                            $previous = $shop->daily_code;
                            do {
                                $newCode = Shop::generateDailyCode();
                            } while ($newCode === $previous);

                            $shop->update([
                                'daily_code' => $newCode,
                                'daily_code_date' => $shopToday,
                            ]);
                        }
                    }

                    $staleTickets = Ticket::query()
                        ->forShop($shop->id)
                        ->whereDate('ticket_date', '<', $shopToday)
                        ->whereIn('status', [TicketStatus::Waiting->value, TicketStatus::Called->value])
                        ->get();

                    if ($staleTickets->isEmpty()) {
                        continue;
                    }

                    $closedTickets += $staleTickets->count();

                    if ($dryRun) {
                        continue;
                    }

                    $affectedQueueIds = [];
                    foreach ($staleTickets as $ticket) {
                        $newStatus = $ticket->status === TicketStatus::Called
                            ? TicketStatus::NoShow
                            : TicketStatus::Cancelled;

                        $ticket->update([
                            'status' => $newStatus,
                            'completed_at' => $now,
                        ]);

                        $affectedQueueIds[$ticket->queue_id] = true;
                    }

                    foreach (array_keys($affectedQueueIds) as $queueId) {
                        $broadcaster->broadcastShopChange($shop->id, (int) $queueId, 'daily_reset');
                    }
                }
            });

        $prefix = $dryRun ? '[Dry run] Would rotate' : 'Rotated';
        $this->info("{$prefix} daily codes for {$rotatedShops} shop(s) and closed {$closedTickets} stale ticket(s).");

        return self::SUCCESS;
    }
}
