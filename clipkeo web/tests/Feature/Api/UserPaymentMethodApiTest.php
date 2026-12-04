<?php

namespace Tests\Feature\Api;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Facades\Hash;
use Illuminate\Database\Schema\Blueprint;
use Tests\TestCase;

class UserPaymentMethodApiTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();

        // Production already has this table. Create the equivalent table only
        // for a fresh test database so the model contract can be exercised.
        if (!Schema::hasTable('user_payment_methods')) {
            Schema::create('user_payment_methods', function (Blueprint $table) {
                $table->id();
                $table->foreignId('user_id')->constrained()->cascadeOnDelete();
                $table->string('bank_name', 50);
                $table->string('account_number', 64);
                $table->string('account_name', 100);
                $table->boolean('is_primary')->default(false);
                $table->timestamps();
            });
        }
    }

    private function authenticatedHeaders(User $user): array
    {
        return [
            'Authorization' => 'Bearer ' . $user->createToken('payment-method-test')->plainTextToken,
        ];
    }

    public function test_payout_methods_api_returns_only_the_authenticated_users_bank_accounts(): void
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

        $this->getJson('/api/payout-methods', $this->authenticatedHeaders($owner))
            ->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.id', $ownedMethod->id)
            ->assertJsonPath('data.0.bank_name', 'BCA');
    }

    public function test_payout_methods_api_requires_authentication(): void
    {
        $this->getJson('/api/payout-methods')
            ->assertUnauthorized();
    }

    public function test_wallet_dashboard_includes_payment_methods_from_the_same_table(): void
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

    public function test_withdrawal_cannot_use_another_users_payment_method(): void
    {
        $user = User::factory()->create([
            'role' => 'clipper',
            'wallet_balance' => 100000,
            'security_pin' => Hash::make('123456'),
        ]);
        $otherUser = User::factory()->create(['role' => 'clipper']);

        $foreignMethod = $otherUser->payoutMethods()->create([
            'bank_name' => 'BNI',
            'account_number' => '9988776655',
            'account_name' => 'Foreign Account',
            'is_primary' => true,
        ]);

        $this->postJson('/api/wallet/withdraw', [
            'amount' => 50000,
            'payout_method_id' => $foreignMethod->id,
            'pin' => '123456',
        ], $this->authenticatedHeaders($user))
            ->assertStatus(400)
            ->assertJsonPath('status', 'error');

        $this->assertSame(100000.0, (float) $user->fresh()->wallet_balance);
        $this->assertDatabaseCount('withdrawal_requests', 0);
    }

    public function test_withdrawal_verifies_the_pin_again_on_the_server(): void
    {
        $user = User::factory()->create([
            'role' => 'clipper',
            'wallet_balance' => 100000,
            'security_pin' => Hash::make('123456'),
        ]);

        $method = $user->payoutMethods()->create([
            'bank_name' => 'BCA',
            'account_number' => '1234567890',
            'account_name' => 'Owner Account',
            'is_primary' => true,
        ]);

        $headers = $this->authenticatedHeaders($user);
        $payload = [
            'amount' => 50000,
            'payout_method_id' => $method->id,
        ];

        $this->postJson('/api/wallet/withdraw', $payload + ['pin' => '000000'], $headers)
            ->assertUnauthorized();

        $this->assertSame(100000.0, (float) $user->fresh()->wallet_balance);
        $this->assertDatabaseCount('withdrawal_requests', 0);

        $this->postJson('/api/wallet/withdraw', $payload + ['pin' => '123456'], $headers)
            ->assertOk()
            ->assertJsonPath('status', 'success');

        $this->assertSame(50000.0, (float) $user->fresh()->wallet_balance);
        $this->assertDatabaseCount('withdrawal_requests', 1);
    }

}
