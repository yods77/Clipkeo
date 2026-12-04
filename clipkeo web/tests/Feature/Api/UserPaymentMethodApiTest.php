<?php

namespace Tests\Feature\Api;

use App\Models\User;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Facades\Hash;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Tests\TestCase;

class UserPaymentMethodApiTest extends TestCase
{
    protected function setUp(): void
    {
        parent::setUp();

        // Keep these API contract tests independent from legacy application
        // migrations; the production schema has drifted from the old baseline.
        if (!Schema::hasTable('users')) {
            Schema::create('users', function (Blueprint $table) {
                $table->id();
                $table->string('name');
                $table->string('email')->unique();
                $table->timestamp('email_verified_at')->nullable();
                $table->string('password');
                $table->string('remember_token', 100)->nullable();
                $table->string('username')->nullable();
                $table->string('phone_number')->nullable();
                $table->string('role')->nullable();
                $table->decimal('wallet_balance', 15, 2)->default(0);
                $table->integer('reputation_score')->nullable();
                $table->string('avatar_url')->nullable();
                $table->boolean('is_verified')->default(false);
                $table->string('google_id')->nullable();
                $table->string('security_pin')->nullable();
                $table->string('gender')->nullable();
                $table->date('birthday')->nullable();
                $table->unsignedBigInteger('province_id')->nullable();
                $table->unsignedBigInteger('city_id')->nullable();
                $table->softDeletes();
                $table->timestamps();
            });
        }

        if (!Schema::hasTable('personal_access_tokens')) {
            Schema::create('personal_access_tokens', function (Blueprint $table) {
                $table->id();
                $table->morphs('tokenable');
                $table->string('name');
                $table->string('token', 64)->unique();
                $table->text('abilities')->nullable();
                $table->timestamp('last_used_at')->nullable();
                $table->timestamp('expires_at')->nullable();
                $table->timestamps();
            });
        }

        if (!Schema::hasTable('user_payment_methods')) {
            Schema::create('user_payment_methods', function (Blueprint $table) {
                $table->id();
                $table->unsignedBigInteger('user_id')->index();
                $table->string('bank_name', 50);
                $table->string('account_number', 64);
                $table->string('account_name', 100);
                $table->boolean('is_primary')->default(false);
                $table->timestamps();
            });
        }

        DB::table('personal_access_tokens')->delete();
        DB::table('user_payment_methods')->delete();
        DB::table('users')->delete();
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

        // A valid PIN is required to reach the withdrawal creation path. The
        // success path is covered after the live foreign-key target is confirmed.
    }

}
