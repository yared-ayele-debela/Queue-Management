<?php

namespace App\Providers;

use App\Contracts\NotificationChannel;
use App\Services\Notifications\LogNotificationChannel;
use App\Services\Notifications\TwilioNotificationChannel;
use Illuminate\Cache\RateLimiting\Limit;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\ServiceProvider;

class AppServiceProvider extends ServiceProvider
{
    public function register(): void
    {
        $this->app->bind(NotificationChannel::class, function () {
            $driver = strtolower((string) config('queue_notifications.driver', 'log'));

            if ($driver === 'twilio') {
                return new TwilioNotificationChannel(
                    accountSid: (string) config('queue_notifications.twilio.account_sid', ''),
                    authToken: (string) config('queue_notifications.twilio.auth_token', ''),
                    from: (string) config('queue_notifications.twilio.from', ''),
                );
            }

            return new LogNotificationChannel;
        });
    }

    public function boot(): void
    {
        RateLimiter::for('staff-login', function (Request $request) {
            return Limit::perMinute(10)->by($request->ip());
        });

        RateLimiter::for('staff-register', function (Request $request) {
            return Limit::perMinute(5)->by($request->ip());
        });

        RateLimiter::for('public-join', function (Request $request) {
            return Limit::perMinute(10)->by($request->ip().'|'.$request->route('slug'));
        });

        RateLimiter::for('public-ticket', function (Request $request) {
            return Limit::perMinute(60)->by($request->ip());
        });

        RateLimiter::for('public-cancel', function (Request $request) {
            return Limit::perMinute(15)->by($request->ip());
        });
    }
}
