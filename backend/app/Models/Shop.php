<?php

namespace App\Models;

use App\Enums\ShopStatus;
use App\Enums\ShopType;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Shop extends Model
{
    /** @use HasFactory<\Database\Factories\ShopFactory> */
    use HasFactory;

    protected $fillable = [
        'name',
        'slug',
        'type',
        'timezone',
        'address',
        'latitude',
        'longitude',
        'daily_code',
        'daily_code_date',
        'no_show_minutes',
        'notify_before_count',
        'status',
    ];

    protected function casts(): array
    {
        return [
            'type' => ShopType::class,
            'status' => ShopStatus::class,
            'latitude' => 'float',
            'longitude' => 'float',
            'daily_code_date' => 'date',
            'no_show_minutes' => 'integer',
            'notify_before_count' => 'integer',
        ];
    }

    public function users(): HasMany
    {
        return $this->hasMany(User::class);
    }

    public function queues(): HasMany
    {
        return $this->hasMany(Queue::class);
    }

    public function services(): HasMany
    {
        return $this->hasMany(Service::class);
    }

    public function tickets(): HasMany
    {
        return $this->hasMany(Ticket::class);
    }

    public function smsEnabled(): bool
    {
        if ($this->status !== ShopStatus::Active) {
            return false;
        }

        return (bool) config('queue_notifications.sms_enabled', true);
    }

    public static function generateDailyCode(): string
    {
        return str_pad((string) random_int(0, 9999), 4, '0', STR_PAD_LEFT);
    }
}
