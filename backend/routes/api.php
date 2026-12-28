<?php

use App\Http\Controllers\Api\HealthController;
use App\Http\Controllers\Api\PublicShopController;
use App\Http\Controllers\Api\PublicTicketController;
use App\Http\Controllers\Api\Staff\AuthController;
use App\Http\Controllers\Api\Staff\DashboardController;
use App\Http\Controllers\Api\Staff\QueueController;
use App\Http\Controllers\Api\Staff\ServiceController;
use App\Http\Controllers\Api\Staff\ShopController;
use App\Http\Controllers\Api\Staff\TicketController;
use Illuminate\Support\Facades\Route;

Route::get('/health', HealthController::class);

// Staff authentication & dashboard (Steps 3, 6 & 10)
Route::prefix('staff')->group(function () {
    Route::post('/register', [AuthController::class, 'register'])->middleware('throttle:staff-register');
    Route::post('/login', [AuthController::class, 'login'])->middleware('throttle:staff-login');

    Route::middleware(['auth:sanctum', 'staff.shop'])->group(function () {
        Route::post('/logout', [AuthController::class, 'logout']);
        Route::get('/me', [AuthController::class, 'me']);

        // Dashboard snapshot & shop settings / daily code
        Route::get('/dashboard', [DashboardController::class, 'show']);
        Route::patch('/shop', [ShopController::class, 'update']);
        Route::post('/shop/daily-code', [ShopController::class, 'regenerateDailyCode']);

        // Queue management
        Route::get('/queues', [QueueController::class, 'index']);
        Route::post('/queues', [QueueController::class, 'store']);
        Route::patch('/queues/{queue}', [QueueController::class, 'update']);
        Route::delete('/queues/{queue}', [QueueController::class, 'destroy']);
        Route::post('/queues/{queue}/call-next', [TicketController::class, 'callNext']);

        // Service management
        Route::get('/services', [ServiceController::class, 'index']);
        Route::post('/services', [ServiceController::class, 'store']);
        Route::patch('/services/{service}', [ServiceController::class, 'update']);
        Route::delete('/services/{service}', [ServiceController::class, 'destroy']);

        // Ticket actions & walk-ins
        Route::post('/tickets/walk-in', [TicketController::class, 'walkIn']);
        Route::post('/tickets/{ticket}/start', [TicketController::class, 'start']);
        Route::post('/tickets/{ticket}/done', [TicketController::class, 'done']);
        Route::post('/tickets/{ticket}/skip', [TicketController::class, 'skip']);
        Route::post('/tickets/{ticket}/move-back', [TicketController::class, 'moveBack']);
        Route::delete('/tickets/{ticket}', [TicketController::class, 'destroy']);
    });
});

// Public customer queue flow (Step 4)
Route::prefix('public')->group(function () {
    Route::get('/shops/{slug}', [PublicShopController::class, 'show'])
        ->middleware('throttle:public-ticket');

    Route::post('/shops/{slug}/tickets', [PublicTicketController::class, 'store'])
        ->middleware('throttle:public-join');

    Route::get('/tickets/{ticket_uuid}', [PublicTicketController::class, 'show'])
        ->middleware('throttle:public-ticket');

    Route::post('/tickets/{ticket_uuid}/cancel', [PublicTicketController::class, 'cancel'])
        ->middleware('throttle:public-cancel');
});
