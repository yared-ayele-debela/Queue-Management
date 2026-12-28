<?php

namespace Tests\Feature;

use Illuminate\Support\Facades\DB;
use RuntimeException;
use Tests\TestCase;

class HealthCheckTest extends TestCase
{
    public function test_health_endpoint_returns_ok_when_database_is_connected(): void
    {
        $response = $this->getJson('/api/health');

        $response
            ->assertStatus(200)
            ->assertJsonStructure([
                'status',
                'app',
                'database',
                'timestamp',
            ])
            ->assertJson([
                'status' => 'ok',
                'database' => 'connected',
            ]);
    }

    public function test_health_endpoint_includes_cors_headers_for_allowed_origin(): void
    {
        $response = $this->withHeaders([
            'Origin' => 'http://localhost:5174',
        ])->getJson('/api/health');

        $response
            ->assertStatus(200)
            ->assertHeader('Access-Control-Allow-Origin', 'http://localhost:5174');
    }

    public function test_health_endpoint_returns_503_when_database_connection_fails(): void
    {
        DB::shouldReceive('connection')
            ->once()
            ->andThrow(new RuntimeException('Database unavailable'));

        $response = $this->getJson('/api/health');

        $response
            ->assertStatus(503)
            ->assertJson([
                'status' => 'degraded',
                'database' => 'disconnected',
            ]);
    }
}
