<?php

namespace App\Services;

use App\Helpers\FcmHelper;
use App\Models\Bounty;
use App\Models\User;
use App\Notifications\CampaignReminderNotification;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Str;

class CampaignReminderSender
{
    /**
     * Send the push notification and persist it in the user's notification inbox.
     *
     * A successful FCM v1 response contains a message resource name.
     */
    public function send(User $clipper, Bounty $campaign): bool
    {
        $title = 'Campaign masih aktif!';
        $campaignTitle = Str::limit($campaign->title, 55);

        $message = 'Campaign "' . $campaignTitle . '" masih tersedia. Yuk, kirim video dan raih reward!';
        if ($campaign->deadline_at) {
            $deadline = $campaign->deadline_at
                ->copy()
                ->timezone('Asia/Jakarta')
                ->format('d M Y, H:i');

            $message = 'Campaign "' . $campaignTitle . '" masih tersedia. Kirim video sebelum ' . $deadline . ' WIB dan raih reward!';
        }

        $response = FcmHelper::sendToUser(
            $clipper,
            $title,
            $message,
            [
                'type' => 'campaign_reminder',
                'data_id' => (string) $campaign->id,
                'campaign_id' => (string) $campaign->id,
                'screen' => 'campaign_detail',
            ]
        );

        if (!is_object($response) || empty($response->name) || isset($response->error)) {
            return false;
        }

        // FCM is the delivery channel; keep an in-app copy as well.
        // A database-notification failure must not cause the push to be sent again.
        try {
            $clipper->notify(new CampaignReminderNotification($campaign, $title, $message));
        } catch (\Throwable $exception) {
            Log::warning('Campaign reminder push sent but inbox notification could not be stored.', [
                'campaign_id' => $campaign->id,
                'clipper_id' => $clipper->id,
                'exception' => get_class($exception),
            ]);
        }

        return true;
    }
}
