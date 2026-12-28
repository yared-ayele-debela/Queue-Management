<?php

namespace App\Services;

use App\Enums\TicketStatus;
use App\Models\Service;
use App\Models\Ticket;

class QueueService
{
    public const SOFT_GEO_RADIUS_METERS = 150.0;

    public const DEFAULT_SERVICE_DURATION_MINUTES = 15;

    public function normalizePhone(string $phone): string
    {
        $trimmed = trim($phone);
        $hasPlus = str_starts_with($trimmed, '+');
        $digits = preg_replace('/\D+/', '', $trimmed) ?? '';

        return ($hasPlus ? '+' : '').$digits;
    }

    public function distanceMeters(float $lat1, float $lng1, float $lat2, float $lng2): float
    {
        $earthRadius = 6371000.0;

        $dLat = deg2rad($lat2 - $lat1);
        $dLng = deg2rad($lng2 - $lng1);

        $a = sin($dLat / 2) ** 2
            + cos(deg2rad($lat1)) * cos(deg2rad($lat2)) * sin($dLng / 2) ** 2;

        $c = 2 * atan2(sqrt($a), sqrt(1 - $a));

        return round($earthRadius * $c, 1);
    }

    public function waitingAheadCount(Ticket $ticket): int
    {
        return Ticket::query()
            ->where('shop_id', $ticket->shop_id)
            ->where('queue_id', $ticket->queue_id)
            ->whereDate('ticket_date', $ticket->ticket_date->toDateString())
            ->where('status', TicketStatus::Waiting)
            ->where(function ($query) use ($ticket) {
                $query->where('sort_order', '<', $ticket->sort_order)
                    ->orWhere(function ($sameOrder) use ($ticket) {
                        $sameOrder->where('sort_order', $ticket->sort_order)
                            ->where('id', '<', $ticket->id);
                    });
            })
            ->count();
    }

    public function averageDurationMinutes(Ticket $ticket): int
    {
        if ($ticket->service_id) {
            $service = $ticket->relationLoaded('service') ? $ticket->service : $ticket->service()->first();
            if ($service && $service->avg_duration_minutes > 0) {
                return $service->avg_duration_minutes;
            }
        }

        $shopAvg = Service::query()
            ->where('shop_id', $ticket->shop_id)
            ->where('is_active', true)
            ->avg('avg_duration_minutes');

        return $shopAvg ? (int) round((float) $shopAvg) : self::DEFAULT_SERVICE_DURATION_MINUTES;
    }

    /**
     * @return array{position: ?int, waiting_ahead: ?int, estimated_wait_minutes: ?int}
     */
    public function metricsFor(Ticket $ticket): array
    {
        if ($ticket->status === TicketStatus::Waiting) {
            $waitingAhead = $this->waitingAheadCount($ticket);
            $avgDuration = $this->averageDurationMinutes($ticket);

            return [
                'position' => $waitingAhead + 1,
                'waiting_ahead' => $waitingAhead,
                'estimated_wait_minutes' => $waitingAhead * $avgDuration,
            ];
        }

        if (in_array($ticket->status, [TicketStatus::Called, TicketStatus::InService], true)) {
            return [
                'position' => 0,
                'waiting_ahead' => 0,
                'estimated_wait_minutes' => 0,
            ];
        }

        return [
            'position' => null,
            'waiting_ahead' => null,
            'estimated_wait_minutes' => null,
        ];
    }
}
