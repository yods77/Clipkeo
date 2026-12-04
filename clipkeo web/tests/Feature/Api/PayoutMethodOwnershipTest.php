<?php

namespace Tests\Feature\Api;

use App\Models\User;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;
use Tests\TestCase;

class PayoutMethodOwnershipTest extends TestCase
{
    protected function setUp(): void
    {
        parent::setUp();

        // Isolated API contract fixtures; never touch a configured external database.
        config(['database.default' => 'sqlite', 'database.connections.sqlite.database' => ':memory:']);
        DB::purge('sqlite');

        Schema::create('users', function (Blueprint $table) {
            $table->id();
            $table->string('name');
            $table->string('email')->unique();
            $table->timestamps();
            $table->softDeletes();
        });
        Schema::create('payout_methods', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id');
            $table->string('bank_name');
            $table->string('account_number');
            $table->string('account_name');
            $table->boolean('is_primary')->default(false);
            $table->timestamps();
        });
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

    private function user(string $name): User
    {
        return User::create(['name' => $name, 'email' => $name . '@example.test']);
    }

    private function bank(User $user, string $name, bool $primary = false)
    {
        return $user->payoutMethods()->create([
            'bank_name' => $name,
            'account_number' => '0001234567',
            'account_name' => 'Fixture',
            'is_primary' => $primary,
        ]);
    }

    private function headers(User $user): array
    {
        return ['Authorization' => 'Bearer ' . $user->createToken('test')->plainTextToken];
    }

    public function test_android_bearer_token_returns_only_owned_banks_without_user_id(): void
    {
        $owner = $this->user('owner');
        $other = $this->user('other');
        $secondary = $this->bank($owner, 'BRI');
        $primary = $this->bank($owner, 'BCA', true);
        $this->bank($other, 'Mandiri', true);

        $this->getJson('/api/payout-methods', $this->headers($owner))
            ->assertOk()->assertJsonPath('success', true)
            ->assertJsonCount(2, 'data')
            ->assertJsonPath('data.0.id', $primary->id)
            ->assertJsonPath('data.0.account_number', '0001234567')
            ->assertJsonPath('data.1.id', $secondary->id);
    }

    public function test_query_user_id_cannot_override_authenticated_owner(): void
    {
        $owner = $this->user('owner');
        $other = $this->user('other');
        $bank = $this->bank($owner, 'BCA');
        $this->bank($other, 'BRI');

        $this->getJson('/api/payout-methods?user_id=' . $other->id, $this->headers($owner))
            ->assertOk()->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.id', $bank->id);
    }

    public function test_authenticated_user_without_bank_receives_empty_list(): void
    {
        $owner = $this->user('owner');
        $this->bank($this->user('other'), 'BCA');

        $this->getJson('/api/payout-methods', $this->headers($owner))
            ->assertOk()->assertExactJson(['success' => true, 'data' => []]);
    }

    public function test_guest_cannot_request_another_users_bank_details(): void
    {
        $owner = $this->user('owner');
        $this->bank($owner, 'BCA');

        $this->getJson('/api/payout-methods?user_id=' . $owner->id)->assertUnauthorized();
    }
}
