<?php

namespace Tests\Feature\Api;

use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class SubmissionApiAuthenticationTest extends TestCase
{
    use RefreshDatabase;

    public function test_mobile_submission_endpoint_requires_a_sanctum_session(): void
    {
        $this->postJson('/api/campaigns/1/submit', [
            'video_link' => 'https://www.youtube.com/watch?v=abcdefghijk',
            'current_views' => 1000,
            'linked_account_id' => 1,
        ])->assertUnauthorized();
    }
}
