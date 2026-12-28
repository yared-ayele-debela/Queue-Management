<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('tickets', function (Blueprint $table) {
            $table->id();
            $table->uuid('uuid')->unique();
            $table->foreignId('shop_id')->constrained('shops')->cascadeOnDelete();
            $table->foreignId('queue_id')->constrained('queues')->cascadeOnDelete();
            $table->foreignId('service_id')->nullable()->constrained('services')->nullOnDelete();
            $table->date('ticket_date');
            $table->unsignedInteger('ticket_number');
            $table->unsignedInteger('sort_order')->default(0);
            $table->string('customer_name');
            $table->string('customer_phone', 32)->nullable();
            $table->string('device_token', 64)->nullable();
            $table->unsignedSmallInteger('party_size')->default(1);
            $table->string('status', 32)->default('waiting');
            $table->timestamp('joined_at');
            $table->timestamp('called_at')->nullable();
            $table->timestamp('started_at')->nullable();
            $table->timestamp('completed_at')->nullable();
            $table->text('notes')->nullable();
            $table->timestamps();

            $table->unique(['shop_id', 'ticket_date', 'ticket_number']);
            $table->index(['shop_id', 'queue_id', 'status']);
            $table->index(['shop_id', 'device_token', 'status']);
            $table->index(['shop_id', 'customer_phone', 'status']);
            $table->index('joined_at');
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('tickets');
    }
};
