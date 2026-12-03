<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('campaign_batches', function (Blueprint $table) {
            $table->id();
            $table->string('batch_code', 40)->unique();
            $table->foreignId('publisher_id')->constrained('users')->restrictOnDelete();
            $table->foreignId('created_by_admin_id')->constrained('users')->restrictOnDelete();
            $table->unsignedTinyInteger('campaign_count');
            $table->decimal('total_budget', 15, 2);
            $table->string('currency', 3)->default('IDR');
            $table->timestamps();
        });

        Schema::table('bounties', function (Blueprint $table) {
            $table->foreignId('campaign_batch_id')
                ->nullable()
                ->after('publisher_id')
                ->constrained('campaign_batches')
                ->nullOnDelete();
        });
    }

    public function down(): void
    {
        Schema::table('bounties', function (Blueprint $table) {
            $table->dropConstrainedForeignId('campaign_batch_id');
        });

        Schema::dropIfExists('campaign_batches');
    }
};
