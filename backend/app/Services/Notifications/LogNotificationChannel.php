<?php

namespace App\Services\Notifications;

use App\Contracts\NotificationChannel;
use Illuminate\Support\Facades\Log;

class LogNotificationChannel implements NotificationChannel
{
    public function send(string $to, string $message, array $context = []): bool
    {
        Log::info('SMS notification sent (log driver)', [
            'to' => $to,
            'message' => $message,
            'context' => $context,
        ]);

        return true;
    }
}
