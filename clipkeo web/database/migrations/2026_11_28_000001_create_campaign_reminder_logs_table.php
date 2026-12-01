<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('campaign_reminder_logs', function (Blueprint $table) {
            $table->id();
            $table->foreignId('bounty_id')->constrained('bounties')->cascadeOnDelete();
            $table->foreignId('clipper_id')->constrained('users')->cascadeOnDelete();
            $table->date('reminder_date');
            $table->string('reminder_slot', 5);
            $table->string('status', 16)->default('sending');
            $table->timestamp('sent_at')->nullable();
            $table->timestamps();

            // One reminder per campaign, clipper, date, and scheduled time slot.
            $table->unique(
                ['bounty_id', 'clipper_id', 'reminder_date', 'reminder_slot'],
                'campaign_reminder_unique'
            );
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('campaign_reminder_logs');
    }
};
