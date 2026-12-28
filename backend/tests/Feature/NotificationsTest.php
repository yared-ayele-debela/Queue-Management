<?php

namespace Tests\Feature;

use App\Contracts\NotificationChannel;
use App\Enums\TicketStatus;
use App\Jobs\SendTicketNotificationJob;
use App\Models\Queue as QueueModel;
use App\Models\Shop;
use App\Models\Ticket;
use App\Models\User;
use App\Services\Notifications\LogNotificationChannel;
use App\Services\Notifications\TwilioNotificationChannel;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Queue;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class NotificationsTest extends TestCase
{
    use RefreshDatabase;

    public function test_calling_next_queues_called_and_near_sms_and_respects_threshold(): void
    {
        Queue::fake();

        $shop = Shop::factory()->create(['notify_before_count' => 1]);
        $staff = User::factory()->owner()->for($shop)->create();
        $queue = QueueModel::factory()->for($shop)->create();

        $t1 = Ticket::factory()->for($shop)->for($queue)->create([
            'ticket_number' => 1,
            'sort_order' => 1,
            'customer_phone' => '+15551110001',
            'status' => TicketStatus::Waiting,
            'near_notified_at' => now()->subMinutes(5),
        ]);
        $t2 = Ticket::factory()->for($shop)->for($queue)->create([
            'ticket_number' => 2,
            'sort_order' => 2,
            'customer_phone' => '+15551110002',
            'status' => TicketStatus::Waiting,
        ]);
        $t3 = Ticket::factory()->for($shop)->for($queue)->create([
            'ticket_number' => 3,
            'sort_order' => 3,
            'customer_phone' => '+15551110003',
            'status' => TicketStatus::Waiting,
        ]);
        $t4 = Ticket::factory()->for($shop)->for($queue)->create([
            'ticket_number' => 4,
            'sort_order' => 4,
            'customer_phone' => '+15551110004',
            'status' => TicketStatus::Waiting,
        ]);

        Sanctum::actingAs($staff);

        // Call t1 -> t1 is called; t2 (0 ahead) and t3 (1 ahead) are <= threshold 1; t4 (2 ahead) is NOT notified yet
        $this->postJson("/api/staff/queues/{$queue->id}/call-next")->assertOk();

        Queue::assertPushed(SendTicketNotificationJob::class, fn ($job) => $job->ticketId === $t1->id && $job->type === 'called');
        Queue::assertPushed(SendTicketNotificationJob::class, fn ($job) => $job->ticketId === $t2->id && $job->type === 'near' && $job->waitingAhead === 0);
        Queue::assertPushed(SendTicketNotificationJob::class, fn ($job) => $job->ticketId === $t3->id && $job->type === 'near' && $job->waitingAhead === 1);
        Queue::assertNotPushed(SendTicketNotificationJob::class, fn ($job) => $job->ticketId === $t4->id);

        // Starting t1 does NOT duplicate near notifications for t2/t3
        Queue::fake();
        $this->postJson("/api/staff/tickets/{$t1->id}/start")->assertOk();
        Queue::assertNotPushed(SendTicketNotificationJob::class);
    }

    public function test_disabled_sms_config_does_not_queue_sms_notifications(): void
    {
        Queue::fake();
        config(['queue_notifications.sms_enabled' => false]);

        $shop = Shop::factory()->create(['notify_before_count' => 1]);
        $staff = User::factory()->owner()->for($shop)->create();
        $queue = QueueModel::factory()->for($shop)->create();

        Ticket::factory()->for($shop)->for($queue)->create([
            'ticket_number' => 1,
            'sort_order' => 1,
            'customer_phone' => '+15551110001',
            'status' => TicketStatus::Waiting,
        ]);

        Sanctum::actingAs($staff);

        $this->postJson("/api/staff/queues/{$queue->id}/call-next")->assertOk();

        Queue::assertNotPushed(SendTicketNotificationJob::class);
    }

    public function test_moving_called_ticket_back_allows_re_notifying_when_called_again(): void
    {
        Queue::fake();

        $shop = Shop::factory()->create(['notify_before_count' => 0]);
        $staff = User::factory()->owner()->for($shop)->create();
        $queue = QueueModel::factory()->for($shop)->create();

        $t1 = Ticket::factory()->for($shop)->for($queue)->called()->create([
            'ticket_number' => 1,
            'sort_order' => 1,
            'customer_phone' => '+15559990001',
            'called_notified_at' => now()->subMinutes(5),
            'near_notified_at' => now()->subMinutes(10),
        ]);

        Sanctum::actingAs($staff);

        // Move back clears called_notified_at
        $this->postJson("/api/staff/tickets/{$t1->id}/move-back", ['positions' => 1])->assertOk();
        $this->assertNull($t1->fresh()->called_notified_at);

        // Call next again -> queues a fresh 'called' SMS
        $this->postJson("/api/staff/queues/{$queue->id}/call-next")->assertOk();
        Queue::assertPushed(SendTicketNotificationJob::class, fn ($job) => $job->ticketId === $t1->id && $job->type === 'called');
    }

    public function test_log_notification_channel_driver_logs_sms_message(): void
    {
        config(['queue_notifications.driver' => 'log']);
        Log::spy();

        $shop = Shop::factory()->create(['name' => 'Classic Cuts']);
        $queue = QueueModel::factory()->for($shop)->create(['name' => 'Chair 1']);
        $ticket = Ticket::factory()->for($shop)->for($queue)->called()->create([
            'ticket_number' => 7,
            'customer_phone' => '+15551234567',
        ]);

        $channel = app(NotificationChannel::class);
        $this->assertInstanceOf(LogNotificationChannel::class, $channel);

        (new SendTicketNotificationJob($ticket->id, 'called'))->handle($channel);

        Log::shouldHaveReceived('info')
            ->once()
            ->withArgs(function (string $message, array $context) {
                return str_contains($message, 'SMS notification sent')
                    && $context['to'] === '+15551234567'
                    && str_contains($context['message'], 'Ticket #7')
                    && str_contains($context['message'], 'Chair 1');
            });
    }

    public function test_twilio_notification_channel_driver_sends_http_request(): void
    {
        config([
            'queue_notifications.driver' => 'twilio',
            'queue_notifications.twilio.account_sid' => 'AC1234567890',
            'queue_notifications.twilio.auth_token' => 'secret-token',
            'queue_notifications.twilio.from' => '+15550001111',
        ]);

        Http::fake([
            'https://api.twilio.com/*' => Http::response(['sid' => 'SM999'], 201),
        ]);

        $shop = Shop::factory()->create(['name' => 'Downtown Clinic']);
        $queue = QueueModel::factory()->for($shop)->create(['name' => 'Room A']);
        $ticket = Ticket::factory()->for($shop)->for($queue)->create([
            'ticket_number' => 12,
            'customer_phone' => '+15557654321',
            'status' => TicketStatus::Waiting,
        ]);

        $channel = app(NotificationChannel::class);
        $this->assertInstanceOf(TwilioNotificationChannel::class, $channel);

        (new SendTicketNotificationJob($ticket->id, 'near', 1))->handle($channel);

        Http::assertSent(function ($request) {
            return $request->url() === 'https://api.twilio.com/2010-04-01/Accounts/AC1234567890/Messages.json'
                && $request['To'] === '+15557654321'
                && $request['From'] === '+15550001111'
                && str_contains($request['Body'], 'Ticket #12')
                && str_contains($request['Body'], '1 person ahead');
        });
    }
}
