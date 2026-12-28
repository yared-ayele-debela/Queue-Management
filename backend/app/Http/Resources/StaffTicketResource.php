<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** @mixin \App\Models\Ticket */
class StaffTicketResource extends JsonResource
{
    public static $wrap = null;

    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'uuid' => $this->uuid,
            'shop_id' => $this->shop_id,
            'queue_id' => $this->queue_id,
            'service_id' => $this->service_id,
            'ticket_number' => $this->ticket_number,
            'sort_order' => $this->sort_order,
            'customer_name' => $this->customer_name,
            'customer_phone' => $this->customer_phone,
            'party_size' => $this->party_size,
            'status' => $this->status->value,
            'is_walk_in' => $this->device_token === null,
            'notes' => $this->notes,
            'joined_at' => $this->joined_at?->toIso8601String(),
            'called_at' => $this->called_at?->toIso8601String(),
            'started_at' => $this->started_at?->toIso8601String(),
            'completed_at' => $this->completed_at?->toIso8601String(),
            'service' => $this->whenLoaded('service', fn () => $this->service ? [
                'id' => $this->service->id,
                'name' => $this->service->name,
                'avg_duration_minutes' => $this->service->avg_duration_minutes,
            ] : null),
        ];
    }
}
