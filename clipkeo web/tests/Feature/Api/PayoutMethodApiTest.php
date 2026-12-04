<?php

namespace Tests\Feature\Api;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Tests\TestCase;

class PayoutMethodApiTest extends TestCase
{
    use RefreshDatabase;

    private function authenticatedHeaders(User $user): array
    {
        return [
            'Authorization' => 'Bearer ' . $user->createToken('payout-method-test')->plainTextToken,
        ];
    }

    public function test_payout_methods_endpoint_reads_from_payout_methods_and_scopes_to_the_authenticated_user(): void
    {
        $owner = User::factory()->create(['role' => 'clipper']);
        $otherUser = User::factory()->create(['role' => 'clipper']);

        $ownedMethod = $owner->payoutMethods()->create([
            'bank_name' => 'BCA',
            'account_number' => '1234567890',
            'account_name' => 'Owner Account',
            'is_primary' => true,
        ]);

        $otherUser->payoutMethods()->create([
            'bank_name' => 'BRI',
            'account_number' => '9876543210',
            'account_name' => 'Other Account',
            'is_primary' => true,
        ]);

        // A legacy row in user_payout_methods must not be used by the current API.
        DB::table('user_payout_methods')->insert([
            'user_id' => $owner->id,
            'provider_code' => 'DANA',
            'account_number' => '081234567890',
            'account_holder_name' => 'Legacy Account',
            'is_primary' => 0,
            'created_at' => now(),
            'updated_at' => now(),
        ]);

        $this->getJson('/api/payout-methods', $this->authenticatedHeaders($owner))
            ->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.id', $ownedMethod->id)
            ->assertJsonPath('data.0.bank_name', 'BCA')
            ->assertJsonPath('data.0.account_number', '1234567890')
            ->assertJsonPath('data.0.account_name', 'Owner Account');

        $this->assertDatabaseHas('payout_methods', [
            'id' => $ownedMethod->id,
            'user_id' => $owner->id,
        ]);
    }

    public function test_wallet_dashboard_includes_the_authenticated_users_payout_methods(): void
    {
        $user = User::factory()->create(['role' => 'clipper']);

        $method = $user->payoutMethods()->create([
            'bank_name' => 'Mandiri',
            'account_number' => '1122334455',
            'account_name' => 'Wallet Account',
            'is_primary' => true,
        ]);

        $this->getJson('/api/wallet/dashboard', $this->authenticatedHeaders($user))
            ->assertOk()
            ->assertJsonPath('data.payout_methods.0.id', $method->id)
            ->assertJsonPath('data.payout_methods.0.bank_name', 'Mandiri');
    }

    public function test_payout_methods_endpoint_requires_authentication(): void
    {
        $this->getJson('/api/payout-methods')
            ->assertUnauthorized();
    }
}
