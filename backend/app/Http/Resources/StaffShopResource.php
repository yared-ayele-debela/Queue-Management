<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** @mixin \App\Models\Shop */
class StaffShopResource extends JsonResource
{
    public static $wrap = null;

    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'name' => $this->name,
            'slug' => $this->slug,
            'type' => $this->type->value,
            'timezone' => $this->timezone,
            'address' => $this->address,
            'daily_code' => $this->daily_code,
            'daily_code_date' => $this->daily_code_date?->toDateString(),
            'no_show_minutes' => $this->no_show_minutes,
            'notify_before_count' => $this->notify_before_count ?? 1,
            'status' => $this->status->value,
            'sms_enabled' => $this->smsEnabled(),
        ];
    }
}
