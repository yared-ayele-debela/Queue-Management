<?php

namespace App\Http\Resources;

use App\Enums\TicketStatus;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** @mixin \App\Models\Queue */
class StaffQueueResource extends JsonResource
{
    public static $wrap = null;

    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $tickets = $this->whenLoaded('tickets');

        return [
            'id' => $this->id,
            'shop_id' => $this->shop_id,
            'name' => $this->name,
            'is_active' => $this->is_active,
            'tickets' => $this->whenLoaded('tickets', function () use ($tickets) {
                $statusPriority = [
                    TicketStatus::InService->value => 0,
                    TicketStatus::Called->value => 1,
                    TicketStatus::Waiting->value => 2,
                ];

                $sorted = $tickets->sort(function ($a, $b) use ($statusPriority) {
                    $pa = $statusPriority[$a->status->value] ?? 9;
                    $pb = $statusPriority[$b->status->value] ?? 9;
                    if ($pa !== $pb) {
                        return $pa <=> $pb;
                    }
                    if ($a->sort_order !== $b->sort_order) {
                        return $a->sort_order <=> $b->sort_order;
                    }

                    return $a->id <=> $b->id;
                })->values();

                return StaffTicketResource::collection($sorted);
            }),
        ];
    }
}
