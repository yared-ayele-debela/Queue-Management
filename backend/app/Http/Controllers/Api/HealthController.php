<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\HealthResource;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\DB;
use Throwable;

class HealthController extends Controller
{
    public function __invoke(): JsonResponse
    {
        $dbConnected = true;

        try {
            DB::connection()->getPdo();
        } catch (Throwable) {
            $dbConnected = false;
        }

        $payload = [
            'status' => $dbConnected ? 'ok' : 'degraded',
            'app' => config('app.name'),
            'database' => $dbConnected ? 'connected' : 'disconnected',
            'timestamp' => now()->toIso8601String(),
        ];

        return (new HealthResource($payload))
            ->response()
            ->setStatusCode($dbConnected ? 200 : 503);
    }
}
