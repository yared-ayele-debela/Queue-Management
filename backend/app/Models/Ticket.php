<?php

namespace App\Models;

use App\Enums\TicketStatus;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Support\Str;

class Ticket extends Model
{
    /** @use HasFactory<\Database\Factories\TicketFactory> */
    use HasFactory;

    protected $fillable = [
        'uuid',
        'shop_id',
        'queue_id',
        'service_id',
        'ticket_date',
        'ticket_number',
        'sort_order',
        'customer_name',
        'customer_phone',
        'device_token',
        'party_size',
        'status',
        'joined_at',
        'called_at',
        'started_at',
        'completed_at',
        'near_notified_at',
        'called_notified_at',
        'notes',
    ];

    protected function casts(): array
    {
        return [
            'ticket_date' => 'date',
            'ticket_number' => 'integer',
            'sort_order' => 'integer',
            'party_size' => 'integer',
            'status' => TicketStatus::class,
            'joined_at' => 'datetime',
            'called_at' => 'datetime',
            'started_at' => 'datetime',
            'completed_at' => 'datetime',
            'near_notified_at' => 'datetime',
            'called_notified_at' => 'datetime',
        ];
    }

    protected static function booted(): void
    {
        static::creating(function (Ticket $ticket) {
            if (empty($ticket->uuid)) {
                $ticket->uuid = (string) Str::uuid();
            }

            if (empty($ticket->joined_at)) {
                $ticket->joined_at = now();
            }

            if (empty($ticket->ticket_date)) {
                $ticket->ticket_date = $ticket->joined_at->toDateString();
            }

            if (empty($ticket->status)) {
                $ticket->status = TicketStatus::Waiting;
            }
        });
    }

    public function shop(): BelongsTo
    {
        return $this->belongsTo(Shop::class);
    }

    public function queue(): BelongsTo
    {
        return $this->belongsTo(Queue::class);
    }

    public function service(): BelongsTo
    {
        return $this->belongsTo(Service::class);
    }

    public function scopeForShop(Builder $query, int $shopId): Builder
    {
        return $query->where('shop_id', $shopId);
    }

    public function scopeActive(Builder $query): Builder
    {
        return $query->whereIn('status', TicketStatus::activeValues());
    }
}
