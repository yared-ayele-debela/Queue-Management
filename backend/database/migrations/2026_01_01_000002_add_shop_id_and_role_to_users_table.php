<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('users', function (Blueprint $table) {
            $table->foreignId('shop_id')
                ->nullable()
                ->after('id')
                ->constrained('shops')
                ->cascadeOnDelete();
            $table->string('role', 32)->default('staff')->after('password');

            $table->index(['shop_id', 'role']);
        });
    }

    public function down(): void
    {
        Schema::table('users', function (Blueprint $table) {
            $table->dropIndex(['shop_id', 'role']);
            $table->dropConstrainedForeignId('shop_id');
            $table->dropColumn('role');
        });
    }
};
