<?php

namespace App\Enums;

enum TicketStatus: string
{
    case Waiting = 'waiting';
    case Called = 'called';
    case InService = 'in_service';
    case Done = 'done';
    case Skipped = 'skipped';
    case Cancelled = 'cancelled';
    case NoShow = 'no_show';

    /**
     * Statuses that count as an active ticket in the queue.
     *
     * @return list<self>
     */
    public static function active(): array
    {
        return [
            self::Waiting,
            self::Called,
            self::InService,
        ];
    }

    /**
     * @return list<string>
     */
    public static function activeValues(): array
    {
        return array_map(static fn (self $status) => $status->value, self::active());
    }

    public function isActive(): bool
    {
        return in_array($this, self::active(), true);
    }
}
