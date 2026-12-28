<?php

namespace App\Http\Resources;

use App\Enums\TicketStatus;
use App\Services\QueueService;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** @mixin \App\Models\Ticket */
class PublicTicketResource extends JsonResource
{
    public static $wrap = null;

    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $metrics = app(QueueService::class)->metricsFor($this->resource);

        return [
            'uuid' => $this->uuid,
            'ticket_number' => $this->ticket_number,
            'status' => $this->status->value,
            'customer_name' => $this->customer_name,
            'party_size' => $this->party_size,
            'position' => $metrics['position'],
            'waiting_ahead' => $metrics['waiting_ahead'],
            'estimated_wait_minutes' => $metrics['estimated_wait_minutes'],
            'can_cancel' => in_array($this->status, [TicketStatus::Waiting, TicketStatus::Called], true),
            'joined_at' => $this->joined_at?->toIso8601String(),
            'called_at' => $this->called_at?->toIso8601String(),
            'started_at' => $this->started_at?->toIso8601String(),
            'completed_at' => $this->completed_at?->toIso8601String(),
            'shop' => $this->whenLoaded('shop', fn () => [
                'name' => $this->shop->name,
                'slug' => $this->shop->slug,
                'type' => $this->shop->type->value,
                'no_show_minutes' => $this->shop->no_show_minutes,
                'notify_before_count' => $this->shop->notify_before_count ?? 1,
            ]),
            'queue' => $this->whenLoaded('queue', fn () => [
                'id' => $this->queue->id,
                'name' => $this->queue->name,
            ]),
            'service' => $this->whenLoaded('service', fn () => $this->service ? [
                'id' => $this->service->id,
                'name' => $this->service->name,
                'avg_duration_minutes' => $this->service->avg_duration_minutes,
            ] : null),
        ];
    }
}
