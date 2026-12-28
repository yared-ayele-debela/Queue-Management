<?php

namespace App\Services\Notifications;

use App\Contracts\NotificationChannel;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;
use RuntimeException;

class TwilioNotificationChannel implements NotificationChannel
{
    public function __construct(
        private readonly string $accountSid,
        private readonly string $authToken,
        private readonly string $from,
    ) {}

    public function send(string $to, string $message, array $context = []): bool
    {
        if ($this->accountSid === '' || $this->authToken === '' || $this->from === '') {
            throw new RuntimeException('Twilio SMS driver is missing credentials (TWILIO_ACCOUNT_SID, TWILIO_AUTH_TOKEN, TWILIO_FROM).');
        }

        $url = sprintf(
            'https://api.twilio.com/2010-04-01/Accounts/%s/Messages.json',
            $this->accountSid
        );

        $response = Http::withBasicAuth($this->accountSid, $this->authToken)
            ->asForm()
            ->timeout(10)
            ->post($url, [
                'From' => $this->from,
                'To' => $to,
                'Body' => $message,
            ]);

        if ($response->failed()) {
            Log::error('Twilio SMS delivery failed', [
                'to' => $to,
                'status' => $response->status(),
                'body' => $response->body(),
                'context' => $context,
            ]);

            return false;
        }

        return true;
    }
}
