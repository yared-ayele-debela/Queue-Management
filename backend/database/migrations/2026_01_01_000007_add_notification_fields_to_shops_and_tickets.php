<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('shops', function (Blueprint $table) {
            $table->unsignedSmallInteger('notify_before_count')
                ->default(1)
                ->after('no_show_minutes');
        });

        Schema::table('tickets', function (Blueprint $table) {
            $table->timestamp('near_notified_at')->nullable()->after('completed_at');
            $table->timestamp('called_notified_at')->nullable()->after('near_notified_at');
        });
    }

    public function down(): void
    {
        Schema::table('tickets', function (Blueprint $table) {
            $table->dropColumn(['near_notified_at', 'called_notified_at']);
        });

        Schema::table('shops', function (Blueprint $table) {
            $table->dropColumn('notify_before_count');
        });
    }
};
