<?php

namespace App\Console\Commands;

use App\Models\Bounty;
use App\Models\User;
use App\Services\CampaignReminderSender;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Throwable;

class SendCampaignReminders extends Command
{
    protected $signature = 'campaigns:send-reminders';

    protected $description = 'Send campaign reminders to eligible clippers at 12:00 and 18:00 WIB';

    private const REMINDER_SLOTS = ['12:00', '18:00'];

    public function handle(CampaignReminderSender $sender): int
    {
        $now = now('Asia/Jakarta');
        $slot = $now->format('H:i');

        if (!in_array($slot, self::REMINDER_SLOTS, true)) {
            $this->info("Tidak ada slot Campaign Reminder pada {$slot} WIB.");
            return self::SUCCESS;
        }

        $date = $now->toDateString();
        $sent = 0;
        $skipped = 0;
        $failed = 0;

        Bounty::query()
            ->where('status', 'active')
            ->where('remaining_budget', '>', 100)
            ->where(function ($query) use ($now) {
                $query->whereNull('deadline_at')
                    ->orWhere('deadline_at', '>=', $now->toDateTimeString());
            })
            ->orderBy('id')
            ->chunkById(100, function ($campaigns) use (
                $sender,
                $now,
                $date,
                $slot,
                &$sent,
                &$skipped,
                &$failed
            ) {
                foreach ($campaigns as $campaign) {
                    User::query()
                        ->select(['id', 'name', 'fcm_token'])
                        ->where('role', 'clipper')
                        ->whereNotNull('fcm_token')
                        ->where('fcm_token', '<>', '')
                        ->whereDoesntHave('submissions', function ($query) use ($campaign) {
                            $query->where('bounty_id', $campaign->id);
                        })
                        ->orderBy('id')
                        ->chunkById(100, function ($clippers) use (
                            $sender,
                            $campaign,
                            $now,
                            $date,
                            $slot,
                            &$sent,
                            &$skipped,
                            &$failed
                        ) {
                            foreach ($clippers as $clipper) {
                                $logKey = [
                                    'bounty_id' => $campaign->id,
                                    'clipper_id' => $clipper->id,
                                    'reminder_date' => $date,
                                    'reminder_slot' => $slot,
                                ];

                                // Atomically reserve this recipient/slot to prevent duplicate sends.
                                $claimed = DB::table('campaign_reminder_logs')->insertOrIgnore(array_merge(
                                    $logKey,
                                    [
                                        'status' => 'sending',
                                        'sent_at' => null,
                                        'created_at' => $now,
                                        'updated_at' => $now,
                                    ]
                                ));

                                if ($claimed === 0) {
                                    $skipped++;
                                    continue;
                                }

                                try {
                                    if (!$sender->send($clipper, $campaign)) {
                                        DB::table('campaign_reminder_logs')
                                            ->where($logKey)
                                            ->where('status', 'sending')
                                            ->delete();

                                        $failed++;
                                        continue;
                                    }

                                    DB::table('campaign_reminder_logs')
                                        ->where($logKey)
                                        ->where('status', 'sending')
                                        ->update([
                                            'status' => 'sent',
                                            'sent_at' => $now,
                                            'updated_at' => $now,
                                        ]);

                                    $sent++;
                                } catch (Throwable $exception) {
                                    DB::table('campaign_reminder_logs')
                                        ->where($logKey)
                                        ->where('status', 'sending')
                                        ->delete();

                                    Log::warning('Campaign reminder delivery failed.', [
                                        'campaign_id' => $campaign->id,
                                        'clipper_id' => $clipper->id,
                                        'exception' => get_class($exception),
                                    ]);

                                    $failed++;
                                }
                            }
                        });
                }
            });

        $this->info("Campaign Reminder {$slot} WIB: {$sent} terkirim, {$skipped} dilewati, {$failed} gagal.");

        return self::SUCCESS;
    }
}
