<?php

use Illuminate\Foundation\Inspiring;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\Schedule;

Artisan::command('inspire', function () {
    $this->comment(Inspiring::quote());
})->purpose('Display an inspiring quote');

// Step 9: No-show handling, daily queue reset, and 30-day PII anonymization
Schedule::command('tickets:process-no-shows')
    ->everyMinute()
    ->withoutOverlapping();

Schedule::command('queues:daily-reset')
    ->hourly()
    ->withoutOverlapping();

Schedule::command('tickets:anonymize-old --days=30')
    ->dailyAt('02:00')
    ->withoutOverlapping();
