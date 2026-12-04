<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

return new class extends Migration
{
    public function up(): void
    {
        // MySQL ENUM needs to be expanded before the legacy value is updated.
        // SQLite stores this as a string and does not support ALTER ... MODIFY.
        if (DB::getDriverName() === 'mysql') {
            DB::statement("ALTER TABLE bounties MODIFY COLUMN distribution_strategy ENUM('winner_takes_all', 'performance_tiered', 'top_3_tiered', 'equal_split') DEFAULT 'performance_tiered'");
        }

        DB::table('bounties')
            ->where('distribution_strategy', 'winner_takes_all')
            ->update(['distribution_strategy' => 'performance_tiered']);

        if (DB::getDriverName() === 'mysql') {
            DB::statement("ALTER TABLE bounties MODIFY COLUMN distribution_strategy ENUM('performance_tiered', 'top_3_tiered', 'equal_split') DEFAULT 'performance_tiered'");
        }
    }

    public function down(): void
    {
        if (DB::getDriverName() === 'mysql') {
            DB::statement("ALTER TABLE bounties MODIFY COLUMN distribution_strategy ENUM('winner_takes_all', 'top_3_tiered', 'equal_split') DEFAULT 'winner_takes_all'");
        }
    }
};
