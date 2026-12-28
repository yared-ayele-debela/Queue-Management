<?php

namespace App\Console\Commands;

use App\Enums\TicketStatus;
use App\Models\Ticket;
use App\Services\QueueBroadcaster;
use Illuminate\Console\Command;

class ProcessNoShowTickets extends Command
{
    protected $signature = 'tickets:process-no-shows {--dry-run : Report overdue tickets without updating them}';

    protected $description = 'Auto-mark called tickets as no_show after the shop configured no_show_minutes timeout';

    public function handle(QueueBroadcaster $broadcaster): int
    {
        $dryRun = (bool) $this->option('dry-run');
        $now = now();
        $markedCount = 0;

        Ticket::query()
            ->with('shop')
            ->where('status', TicketStatus::Called)
            ->whereNotNull('called_at')
            ->orderBy('id')
            ->chunkById(200, function ($tickets) use ($broadcaster, $dryRun, $now, &$markedCount) {
                foreach ($tickets as $ticket) {
                    if (! $ticket->shop) {
                        continue;
                    }

                    $timeoutMinutes = max(1, (int) $ticket->shop->no_show_minutes);
                    $cutoff = $now->copy()->subMinutes($timeoutMinutes);

                    if ($ticket->called_at->gt($cutoff)) {
                        continue;
                    }

                    $markedCount++;

                    if ($dryRun) {
                        continue;
                    }

                    $ticket->update([
                        'status' => TicketStatus::NoShow,
                        'completed_at' => $now,
                    ]);

                    $broadcaster->broadcastQueueChange(
                        $ticket->shop_id,
                        $ticket->queue_id,
                        'ticket_no_show',
                        $ticket->fresh(['shop', 'queue', 'service'])
                    );
                }
            });

        $prefix = $dryRun ? '[Dry run] Would mark' : 'Marked';
        $this->info("{$prefix} {$markedCount} ticket(s) as no_show.");

        return self::SUCCESS;
    }
}
