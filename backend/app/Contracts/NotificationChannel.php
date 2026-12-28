<?php

namespace App\Contracts;

interface NotificationChannel
{
    /**
     * Send a notification message to the given recipient (e.g. phone number).
     *
     * @param  array<string, mixed>  $context
     */
    public function send(string $to, string $message, array $context = []): bool;
}
