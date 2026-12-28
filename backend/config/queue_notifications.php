<?php

return [

    /*
    |--------------------------------------------------------------------------
    | SMS Driver ("log" | "twilio")
    |--------------------------------------------------------------------------
    */
    'driver' => env('SMS_DRIVER', 'log'),

    /*
    |--------------------------------------------------------------------------
    | Enable / Disable Outbound SMS Notifications
    |--------------------------------------------------------------------------
    */
    'sms_enabled' => filter_var(env('SMS_ENABLED', true), FILTER_VALIDATE_BOOLEAN),

    /*
    |--------------------------------------------------------------------------
    | Twilio Configuration
    |--------------------------------------------------------------------------
    */
    'twilio' => [
        'account_sid' => env('TWILIO_ACCOUNT_SID'),
        'auth_token' => env('TWILIO_AUTH_TOKEN'),
        'from' => env('TWILIO_FROM'),
    ],

];
