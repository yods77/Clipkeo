<?php

namespace Tests\Feature;

use App\Models\Bounty;
use App\Models\Submission;
use App\Models\User;
use App\Services\CampaignReminderSender;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Carbon;
use Illuminate\Support\Str;
use Tests\TestCase;

class CampaignReminderTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();

        Carbon::setTestNow(Carbon::parse('2026-11-28 12:00:00', 'Asia/Jakarta'));
    }

    protected function tearDown(): void
    {
        Carbon::setTestNow();

        parent::tearDown();
    }

    public function test_sends_only_to_clippers_without_a_submission_for_eligible_campaigns(): void
    {
        $publisher = User::factory()->create(['role' => 'publisher']);
        $campaign = $this->createCampaign($publisher);

        $eligibleClipper = User::factory()->create([
            'role' => 'clipper',
            'fcm_token' => 'eligible-fcm-token',
        ]);

        $clipperWithSubmission = User::factory()->create([
            'role' => 'clipper',
            'fcm_token' => 'submitted-fcm-token',
        ]);

        User::factory()->create([
            'role' => 'clipper',
            'fcm_token' => null,
        ]);

        Submission::create([
            'bounty_id' => $campaign->id,
            'clipper_id' => $clipperWithSubmission->id,
            'video_url' => 'https://www.tiktok.com/@clipper/video/1234567890123456789',
            'verification_code' => 'TEST-CODE',
            'status' => 'pending',
        ]);

        $this->createCampaign($publisher, [
            'deadline_at' => now('Asia/Jakarta')->subMinute(),
        ]);
        $this->createCampaign($publisher, [
            'remaining_budget' => 100,
        ]);
        $this->createCampaign($publisher, [
            'status' => 'completed',
        ]);

        $this->mock(CampaignReminderSender::class, function ($mock) use ($eligibleClipper, $campaign) {
            $mock->shouldReceive('send')
                ->once()
                ->withArgs(fn (User $clipper, Bounty $bounty) =>
                    $clipper->id === $eligibleClipper->id && $bounty->id === $campaign->id
                )
                ->andReturn(true);
        });

        $this->artisan('campaigns:send-reminders')->assertExitCode(0);

        $this->assertDatabaseHas('campaign_reminder_logs', [
            'bounty_id' => $campaign->id,
            'clipper_id' => $eligibleClipper->id,
            'reminder_date' => '2026-11-28',
            'reminder_slot' => '12:00',
            'status' => 'sent',
        ]);

        $this->assertDatabaseCount('campaign_reminder_logs', 1);
    }

    public function test_running_the_command_twice_in_the_same_slot_does_not_send_duplicate_reminders(): void
    {
        $publisher = User::factory()->create(['role' => 'publisher']);
        $campaign = $this->createCampaign($publisher);
        $clipper = User::factory()->create([
            'role' => 'clipper',
            'fcm_token' => 'clipper-fcm-token',
        ]);

        $this->mock(CampaignReminderSender::class, function ($mock) use ($clipper, $campaign) {
            $mock->shouldReceive('send')
                ->once()
                ->withArgs(fn (User $user, Bounty $bounty) =>
                    $user->id === $clipper->id && $bounty->id === $campaign->id
                )
                ->andReturn(true);
        });

        $this->artisan('campaigns:send-reminders')->assertExitCode(0);
        $this->artisan('campaigns:send-reminders')->assertExitCode(0);

        $this->assertDatabaseCount('campaign_reminder_logs', 1);
    }

    public function test_sends_reminders_during_the_evening_slot(): void
    {
        Carbon::setTestNow(Carbon::parse('2026-11-28 18:00:00', 'Asia/Jakarta'));

        $publisher = User::factory()->create(['role' => 'publisher']);
        $campaign = $this->createCampaign($publisher);
        $clipper = User::factory()->create([
            'role' => 'clipper',
            'fcm_token' => 'clipper-fcm-token',
        ]);

        $this->mock(CampaignReminderSender::class, function ($mock) use ($clipper, $campaign) {
            $mock->shouldReceive('send')
                ->once()
                ->withArgs(fn (User $user, Bounty $bounty) =>
                    $user->id === $clipper->id && $bounty->id === $campaign->id
                )
                ->andReturn(true);
        });

        $this->artisan('campaigns:send-reminders')->assertExitCode(0);

        $this->assertDatabaseHas('campaign_reminder_logs', [
            'bounty_id' => $campaign->id,
            'clipper_id' => $clipper->id,
            'reminder_slot' => '18:00',
            'status' => 'sent',
        ]);
    }

    public function test_skips_execution_outside_the_configured_reminder_slots(): void
    {
        Carbon::setTestNow(Carbon::parse('2026-11-28 13:00:00', 'Asia/Jakarta'));

        $publisher = User::factory()->create(['role' => 'publisher']);
        $this->createCampaign($publisher);
        User::factory()->create([
            'role' => 'clipper',
            'fcm_token' => 'clipper-fcm-token',
        ]);

        $this->mock(CampaignReminderSender::class, function ($mock) {
            $mock->shouldNotReceive('send');
        });

        $this->artisan('campaigns:send-reminders')->assertExitCode(0);

        $this->assertDatabaseCount('campaign_reminder_logs', 0);
    }

    private function createCampaign(User $publisher, array $overrides = []): Bounty
    {
        return Bounty::create(array_merge([
            'publisher_id' => $publisher->id,
            'title' => 'Campaign Reminder Test',
            'slug' => 'campaign-' . Str::uuid(),
            'description' => 'Campaign used for reminder tests.',
            'source_link' => 'https://www.tiktok.com/@brand/video/1234567890123456789',
            'platform' => ['tiktok'],
            'reward_amount' => 100000,
            'min_views' => 1000,
            'remaining_budget' => 50000,
            'currency' => 'IDR',
            'winner_count' => 1,
            'distribution_strategy' => 'performance_tiered',
            'status' => 'active',
            'rules' => [],
            'deadline_at' => now('Asia/Jakarta')->addDays(2),
        ], $overrides));
    }
}
