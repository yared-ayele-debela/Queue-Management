<?php

namespace App\Http\Resources;

use App\Enums\ShopStatus;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** @mixin \App\Models\Shop */
class PublicShopResource extends JsonResource
{
    public static $wrap = null;

    public function __construct(
        $resource,
        private readonly ?string $activeTicketUuid = null,
    ) {
        parent::__construct($resource);
    }

    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $acceptingTickets = $this->status === ShopStatus::Active;

        return [
            'id' => $this->id,
            'name' => $this->name,
            'slug' => $this->slug,
            'type' => $this->type->value,
            'timezone' => $this->timezone,
            'address' => $this->address,
            'no_show_minutes' => $this->no_show_minutes,
            'status' => $this->status->value,
            'accepting_tickets' => $acceptingTickets,
            'has_location' => $this->latitude !== null && $this->longitude !== null,
            'active_ticket_uuid' => $this->activeTicketUuid,
            'queues' => $this->queues->map(fn ($queue) => [
                'id' => $queue->id,
                'name' => $queue->name,
                'waiting_count' => (int) ($queue->waiting_tickets_count ?? 0),
            ])->values(),
            'services' => $this->services->map(fn ($service) => [
                'id' => $service->id,
                'name' => $service->name,
                'avg_duration_minutes' => $service->avg_duration_minutes,
            ])->values(),
        ];
    }
}
