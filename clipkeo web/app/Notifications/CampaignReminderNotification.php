<?php

namespace App\Notifications;

use App\Models\Bounty;
use Illuminate\Bus\Queueable;
use Illuminate\Notifications\Notification;

class CampaignReminderNotification extends Notification
{
    use Queueable;

    public function __construct(
        public Bounty $campaign,
        public string $title,
        public string $message
    ) {
    }

    public function via($notifiable): array
    {
        return ['database'];
    }

    public function toArray($notifiable): array
    {
        return [
            'type' => 'campaign_reminder',
            'title' => $this->title,
            'message' => $this->message,
            'icon' => 'fire',
            'color' => 'text-orange-500',
            'link' => route('bounties.show', $this->campaign->id),
            'data_id' => $this->campaign->id,
            'campaign_id' => $this->campaign->id,
            'timestamp' => now()->toIso8601String(),
        ];
    }
}
