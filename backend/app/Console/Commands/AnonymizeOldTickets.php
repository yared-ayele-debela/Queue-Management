<?php

namespace App\Console\Commands;

use App\Models\Ticket;
use Illuminate\Console\Command;

class AnonymizeOldTickets extends Command
{
    protected $signature = 'tickets:anonymize-old
                            {--days=30 : Anonymize tickets older than this many days}
                            {--dry-run : Report matching tickets without modifying them}';

    protected $description = 'Anonymize customer PII on tickets older than 30 days while keeping aggregate analytics data';

    public function handle(): int
    {
        $days = max(1, (int) $this->option('days'));
        $dryRun = (bool) $this->option('dry-run');
        $cutoff = now()->subDays($days);
        $count = 0;

        $query = Ticket::query()
            ->where('joined_at', '<=', $cutoff)
            ->where(function ($q) {
                $q->where('customer_name', '!=', 'Anonymized')
                    ->orWhereNotNull('customer_phone')
                    ->orWhereNotNull('device_token')
                    ->orWhereNotNull('notes');
            });

        if ($dryRun) {
            $count = $query->count();
            $this->info("[Dry run] Would anonymize {$count} ticket(s) older than {$days} days.");

            return self::SUCCESS;
        }

        $query->orderBy('id')->chunkById(500, function ($tickets) use (&$count) {
            $ids = $tickets->pluck('id')->all();

            $updated = Ticket::query()
                ->whereIn('id', $ids)
                ->update([
                    'customer_name' => 'Anonymized',
                    'customer_phone' => null,
                    'device_token' => null,
                    'notes' => null,
                ]);

            $count += $updated;
        });

        $this->info("Anonymized {$count} ticket(s) older than {$days} days.");

        return self::SUCCESS;
    }
}
