<?php

namespace Tests\Feature\Api;

use App\Models\User;
use App\Models\WithdrawalRequest;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Hash;
use Tests\TestCase;

class WalletWithdrawalPinTest extends TestCase
{
    use RefreshDatabase;

    public function test_api_withdrawal_requires_the_correct_server_verified_pin(): void
    {
        $user = User::factory()->create([
            'role' => 'clipper',
            'wallet_balance' => 100000,
            'security_pin' => Hash::make('123456'),
        ]);

        $payoutMethod = $user->payoutMethods()->create([
            'bank_name' => 'Bank Test',
            'account_number' => '1234567890',
            'account_name' => 'Test Account',
            'is_primary' => true,
        ]);

        $token = $user->createToken('withdraw-pin-test')->plainTextToken;
        $headers = [
            'Authorization' => 'Bearer ' . $token,
            'Idempotency-Key' => '11111111-1111-4111-8111-111111111111',
        ];
        $payload = [
            'amount' => 50000,
            'payout_method_id' => $payoutMethod->id,
        ];

        $this->postJson('/api/wallet/withdraw', $payload, $headers)
            ->assertUnprocessable();

        $this->assertDatabaseCount('withdrawal_requests', 0);
        $this->assertSame(100000.0, (float) $user->fresh()->wallet_balance);

        $this->postJson('/api/wallet/withdraw', $payload + ['pin' => '000000'], $headers)
            ->assertUnauthorized();

        $this->assertDatabaseCount('withdrawal_requests', 0);
        $this->assertSame(100000.0, (float) $user->fresh()->wallet_balance);

        $this->postJson('/api/wallet/withdraw', $payload + ['pin' => '123456'], $headers)
            ->assertOk()
            ->assertJsonPath('status', 'success');

        $this->assertDatabaseHas('withdrawal_requests', [
            'user_id' => $user->id,
            'amount_requested' => 50000,
            'admin_fee' => 5000,
            'status' => 'pending',
        ]);

        $withdrawal = WithdrawalRequest::where('user_id', $user->id)->firstOrFail();

        $this->assertDatabaseHas('transactions', [
            'user_id' => $user->id,
            'withdrawal_request_id' => $withdrawal->id,
            'type' => 'withdrawal',
            'amount' => 45000,
            'reference_id' => 'WD-' . $withdrawal->id,
            'status' => 'pending',
        ]);

        $this->assertDatabaseHas('transactions', [
            'user_id' => $user->id,
            'type' => 'platform_fee',
            'amount' => 5000,
            'reference_id' => 'FEE-WD-' . $withdrawal->id,
            'status' => 'pending',
        ]);

        $this->assertSame(50000.0, (float) $user->fresh()->wallet_balance);
    }

    public function test_api_pin_setup_is_allowed_only_once(): void
    {
        $user = User::factory()->create([
            'role' => 'clipper',
            'security_pin' => null,
        ]);
        $headers = [
            'Authorization' => 'Bearer ' . $user->createToken('pin-setup-test')->plainTextToken,
        ];

        $this->postJson('/api/wallet/setup-pin', [
            'pin' => '123456',
            'pin_confirmation' => '123456',
        ], $headers)->assertOk()->assertJsonPath('status', 'success');

        $originalHash = $user->fresh()->security_pin;
        $this->assertTrue(Hash::check('123456', $originalHash));

        $this->postJson('/api/wallet/setup-pin', [
            'pin' => '654321',
            'pin_confirmation' => '654321',
        ], $headers)->assertStatus(409)->assertJsonPath('status', 'error');

        $this->assertSame($originalHash, $user->fresh()->security_pin);
    }

    public function test_api_pin_setup_requires_authentication(): void
    {
        $this->postJson('/api/wallet/setup-pin', [
            'pin' => '123456',
            'pin_confirmation' => '123456',
        ])->assertUnauthorized();
    }

    public function test_web_pin_setup_cannot_replace_an_existing_pin(): void
    {
        $originalHash = Hash::make('123456');
        $user = User::factory()->create([
            'role' => 'clipper',
            'security_pin' => $originalHash,
        ]);

        $this->actingAs($user)->get(route('pin.setup'))
            ->assertRedirect(route('dashboard'));

        $this->post(route('pin.store'), [
            'pin' => '654321',
            'pin_confirmation' => '654321',
        ])->assertRedirect(route('dashboard'))->assertSessionHas('error');

        $this->assertSame($originalHash, $user->fresh()->security_pin);
    }

    public function test_web_initial_pin_setup_remains_available(): void
    {
        $user = User::factory()->create([
            'role' => 'clipper',
            'security_pin' => null,
        ]);

        $this->actingAs($user)->post(route('pin.store'), [
            'pin' => '123456',
            'pin_confirmation' => '123456',
        ])->assertRedirect(route('dashboard'))->assertSessionHas('success');

        $this->assertTrue(Hash::check('123456', $user->fresh()->security_pin));
    }
}
