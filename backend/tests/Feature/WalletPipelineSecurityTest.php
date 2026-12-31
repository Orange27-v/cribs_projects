<?php

namespace Tests\Feature;

use App\Models\Agent;
use App\Models\TransferRecipient;
use App\Models\Wallet;
use App\Models\WalletTransaction;
use App\Models\WithdrawalRequest;
use Illuminate\Http\Client\ConnectionException;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Config;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Mail;
use Illuminate\Support\Facades\Schema;
use Illuminate\Database\Schema\Blueprint;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class WalletPipelineSecurityTest extends TestCase
{
    private const TEST_SECRET = 'sk_test_cribs_arena_secret_12345';

    protected function setUp(): void
    {
        parent::setUp();

        Config::set('database.default', 'sqlite');
        Config::set('database.connections.sqlite', [
            'driver' => 'sqlite',
            'database' => ':memory:',
            'prefix' => '',
            'foreign_key_constraints' => true,
        ]);
        Config::set('services.paystack.secret_key', self::TEST_SECRET);

        DB::purge('sqlite');
        DB::reconnect('sqlite');

        $this->createSchema();
        Mail::fake();
    }

    private function createSchema(): void
    {
        Schema::create('cribs_agents', function (Blueprint $table) {
            $table->id();
            $table->unsignedBigInteger('agent_id')->unique();
            $table->string('first_name')->nullable();
            $table->string('last_name')->nullable();
            $table->string('email')->unique();
            $table->string('password')->nullable();
            $table->integer('nin_verification')->default(0);
            $table->integer('bvn_verification')->default(0);
            $table->timestamps();
        });

        Schema::create('verifications', function (Blueprint $table) {
            $table->id();
            $table->string('receiver_id');
            $table->string('receiver_type');
            $table->string('type');
            $table->string('status');
            $table->timestamps();
        });

        Schema::create('wallets', function (Blueprint $table) {
            $table->id();
            $table->unsignedBigInteger('user_id');
            $table->string('user_type')->default('agent');
            $table->decimal('available_balance', 12, 2)->default(0);
            $table->decimal('pending_balance', 12, 2)->default(0);
            $table->decimal('total_earned', 12, 2)->default(0);
            $table->decimal('total_withdrawn', 12, 2)->default(0);
            $table->string('currency', 3)->default('NGN');
            $table->timestamps();
            $table->unique(['user_id', 'user_type']);
        });

        Schema::create('wallet_transactions', function (Blueprint $table) {
            $table->id();
            $table->unsignedBigInteger('wallet_id');
            $table->unsignedBigInteger('user_id');
            $table->string('user_type');
            $table->string('transaction_type');
            $table->decimal('amount', 12, 2);
            $table->decimal('fee', 10, 2)->default(0);
            $table->decimal('net_amount', 12, 2);
            $table->decimal('balance_before', 12, 2);
            $table->decimal('balance_after', 12, 2);
            $table->string('currency', 3)->default('NGN');
            $table->string('reference', 100)->unique();
            $table->string('paystack_reference', 100)->nullable();
            $table->string('recipient_code', 100)->nullable();
            $table->unsignedBigInteger('related_transaction_id')->nullable();
            $table->unsignedBigInteger('related_inspection_id')->nullable();
            $table->string('status')->default('pending');
            $table->text('failure_reason')->nullable();
            $table->string('description', 500)->nullable();
            $table->text('metadata')->nullable();
            $table->timestamps();
        });

        Schema::create('transfer_recipients', function (Blueprint $table) {
            $table->id();
            $table->unsignedBigInteger('user_id');
            $table->string('user_type')->default('agent');
            $table->string('recipient_code')->unique();
            $table->string('bank_code');
            $table->string('bank_name');
            $table->string('account_number');
            $table->string('account_name');
            $table->boolean('is_default')->default(true);
            $table->boolean('is_active')->default(true);
            $table->timestamps();
        });

        Schema::create('withdrawal_requests', function (Blueprint $table) {
            $table->id();
            $table->unsignedBigInteger('user_id');
            $table->string('user_type')->default('agent');
            $table->unsignedBigInteger('wallet_transaction_id')->nullable();
            $table->unsignedBigInteger('recipient_id');
            $table->decimal('amount', 12, 2);
            $table->decimal('fee', 10, 2)->default(0);
            $table->decimal('net_amount', 12, 2);
            $table->string('currency', 3)->default('NGN');
            $table->string('reference', 100)->unique();
            $table->string('paystack_transfer_code')->nullable();
            $table->string('paystack_reference')->nullable();
            $table->string('status')->default('pending');
            $table->text('failure_reason')->nullable();
            $table->timestamp('processed_at')->nullable();
            $table->timestamps();
        });

        Schema::create('platform_settings', function (Blueprint $table) {
            $table->id();
            $table->string('key_name')->unique();
            $table->decimal('value', 10, 2)->default(0);
            $table->string('description')->nullable();
            $table->timestamps();
        });

        Schema::create('platform_fee_logs', function (Blueprint $table) {
            $table->id();
            $table->string('transaction_reference');
            $table->string('source_app');
            $table->unsignedBigInteger('user_id');
            $table->decimal('amount', 10, 2);
            $table->string('description')->nullable();
            $table->timestamp('created_at')->nullable();
        });

        Schema::create('agent_notifications', function (Blueprint $table) {
            $table->id();
            $table->unsignedBigInteger('agent_id');
            $table->string('type');
            $table->string('title');
            $table->text('message');
            $table->text('data')->nullable();
            $table->boolean('is_read')->default(false);
            $table->timestamps();
        });

        Schema::create('notifications', function (Blueprint $table) {
            $table->id();
            $table->unsignedBigInteger('receiver_id');
            $table->string('receiver_type');
            $table->string('type');
            $table->string('title');
            $table->text('body');
            $table->text('data')->nullable();
            $table->boolean('is_read')->default(false);
            $table->timestamps();
        });

        Schema::create('device_tokens', function (Blueprint $table) {
            $table->id();
            $table->unsignedBigInteger('tokenable_id');
            $table->string('tokenable_type');
            $table->string('fcm_token');
            $table->string('platform')->nullable();
            $table->timestamps();
        });

        $migration = require database_path('migrations/2026_12_31_000001_harden_wallet_and_transfer_tables.php');
        $migration->up();

        DB::table('platform_settings')->insert([
            'key_name' => 'platform_fee',
            'value' => 100.00,
            'description' => 'Platform fee',
        ]);
    }

    private function createAgent(int $agentId, string $email, bool $verified = true): Agent
    {
        $agent = new Agent();
        $agent->agent_id = $agentId;
        $agent->first_name = 'Jane';
        $agent->last_name = 'Doe';
        $agent->email = $email;
        $agent->nin_verification = $verified ? 1 : 0;
        $agent->bvn_verification = $verified ? 1 : 0;
        $agent->save();
        return $agent;
    }

    private function actingAsAgent(Agent $agent): void
    {
        Sanctum::actingAs($agent, ['*']);
        Sanctum::actingAs($agent, ['*'], 'agent');
    }

    public function test_kobo_conversion_avoids_float_truncation(): void
    {
        $this->assertSame(199990, Wallet::toKobo(1999.90));
        $this->assertSame(220029, Wallet::toKobo(2500.29 - 300.00));
        $this->assertSame(0, Wallet::toKobo(NAN));
    }

    public function test_deposit_verify_blocks_cross_agent_theft_and_records_accurate_ledger_idempotently(): void
    {
        $owner = $this->createAgent(900001, 'owner@cribsarena.com');
        $attacker = $this->createAgent(900002, 'attacker@cribsarena.com');

        Http::fake([
            'https://api.paystack.co/transaction/verify/DEP_CROSS_1' => Http::response([
                'status' => true,
                'data' => [
                    'status' => 'success',
                    'reference' => 'DEP_CROSS_1',
                    'amount' => 510000, // 5100.00 NGN
                    'currency' => 'NGN',
                    'metadata' => [
                        'agent_id' => 900001,
                        'type' => 'wallet_deposit',
                        'wallet_amount' => 5100.00,
                    ],
                ],
            ], 200),
        ]);

        // Attacker tries to claim owner's payment reference -> 403
        $this->actingAsAgent($attacker);
        $attackerRes = $this->postJson('/api/agent/wallet/deposit/verify', [
            'reference' => 'DEP_CROSS_1',
        ]);
        $attackerRes->assertStatus(403);
        $this->assertNull(WalletTransaction::where('paystack_reference', 'DEP_CROSS_1')->first());

        // Real owner verifies -> 200, net credit 5000.00 with exact before/after snapshots
        $this->actingAsAgent($owner);
        $ownerRes = $this->postJson('/api/agent/wallet/deposit/verify', [
            'reference' => 'DEP_CROSS_1',
        ]);
        $ownerRes->assertStatus(200)
            ->assertJsonPath('data.net_amount', 5000);

        $wallet = Wallet::where('user_id', 900001)->firstOrFail();
        $this->assertSame(5000.0, (float) $wallet->available_balance);

        $tx = WalletTransaction::where('paystack_reference', 'DEP_CROSS_1')->firstOrFail();
        $this->assertSame(0.0, (float) $tx->balance_before);
        $this->assertSame(5000.0, (float) $tx->balance_after);

        // Second verify or webhook replay does not double-credit
        $replayPayload = json_encode([
            'event' => 'charge.success',
            'data' => [
                'status' => 'success',
                'reference' => 'DEP_CROSS_1',
                'amount' => 510000,
                'currency' => 'NGN',
                'metadata' => [
                    'agent_id' => 900001,
                    'type' => 'wallet_deposit',
                    'wallet_amount' => 5100.00,
                ],
            ],
        ]);
        $sig = hash_hmac('sha512', $replayPayload, self::TEST_SECRET);
        $webhookRes = $this->call(
            'POST',
            '/api/paystack/webhook',
            [],
            [],
            [],
            ['HTTP_X_PAYSTACK_SIGNATURE' => $sig, 'CONTENT_TYPE' => 'application/json'],
            $replayPayload
        );
        $webhookRes->assertStatus(200);

        $wallet->refresh();
        $this->assertSame(5000.0, (float) $wallet->available_balance);
        $this->assertSame(1, WalletTransaction::where('paystack_reference', 'DEP_CROSS_1')->count());
    }

    public function test_save_bank_account_ignores_spoofed_client_name_and_uses_paystack_resolved_name(): void
    {
        $agent = $this->createAgent(900003, 'bank@cribsarena.com');
        $this->actingAsAgent($agent);

        Http::fake([
            'https://api.paystack.co/bank/resolve*' => Http::response([
                'status' => true,
                'data' => [
                    'account_number' => '0123456789',
                    'account_name' => 'VERIFIED REAL ACCOUNT HOLDER',
                ],
            ], 200),
            'https://api.paystack.co/transferrecipient' => Http::response([
                'status' => true,
                'data' => [
                    'recipient_code' => 'RCP_real_123',
                ],
            ], 200),
        ]);

        $res = $this->postJson('/api/agent/bank-accounts', [
            'account_number' => '0123456789',
            'bank_code' => '058',
            'bank_name' => 'GTBank',
            'account_name' => 'ATTACKER SPOOFED NAME',
        ]);

        $res->assertStatus(201)
            ->assertJsonPath('data.bank_account.account_name', 'VERIFIED REAL ACCOUNT HOLDER');
    }

    public function test_withdrawal_enforces_two_phase_locking_timeout_safety_and_single_refund_on_webhook(): void
    {
        $agent = $this->createAgent(900004, 'withdraw@cribsarena.com');
        $wallet = Wallet::getOrCreate(900004, 'agent');
        $wallet->credit(5000.00);

        $recipient = TransferRecipient::create([
            'user_id' => 900004,
            'user_type' => 'agent',
            'recipient_code' => 'RCP_wdr_001',
            'bank_code' => '058',
            'bank_name' => 'GTBank',
            'account_number' => '0123456789',
            'account_name' => 'JANE DOE',
            'is_default' => true,
            'is_active' => true,
        ]);

        $this->actingAsAgent($agent);

        // 1. Simulate Paystack HTTP timeout: balance stays debited & withdrawal stays pending (no false rollback!)
        Http::fake([
            'https://api.paystack.co/transfer' => function () {
                throw new ConnectionException('Connection timed out');
            },
        ]);

        $timeoutRes = $this->postJson('/api/agent/withdraw', [
            'amount' => 2500.00,
            'recipient_id' => $recipient->id,
        ]);
        $timeoutRes->assertStatus(200)
            ->assertJsonPath('data.withdrawal.net_amount', 2400)
            ->assertJsonPath('data.new_balance', 2500);

        $wallet->refresh();
        $this->assertSame(2500.0, (float) $wallet->available_balance);
        $this->assertSame(2500.0, (float) $wallet->total_withdrawn);

        $wdr = WithdrawalRequest::where('user_id', 900004)->firstOrFail();
        $wdrTx = WalletTransaction::findOrFail($wdr->wallet_transaction_id);
        $this->assertSame(5000.0, (float) $wdrTx->balance_before);
        $this->assertSame(2500.0, (float) $wdrTx->balance_after);

        // 2. approveTransfer validates exact kobo net_amount and blocks tampering
        $badApprovalBody = json_encode([
            'event' => 'transfer.approval',
            'data' => [
                'reference' => $wdr->reference,
                'amount' => 999900, // tampered!
                'recipient' => ['recipient_code' => 'RCP_wdr_001'],
            ],
        ]);
        $this->call(
            'POST',
            '/api/paystack/approve-transfer',
            [],
            [],
            [],
            [
                'HTTP_X_PAYSTACK_SIGNATURE' => hash_hmac('sha512', $badApprovalBody, self::TEST_SECRET),
                'CONTENT_TYPE' => 'application/json',
            ],
            $badApprovalBody
        )->assertStatus(400);

        $goodApprovalBody = json_encode([
            'event' => 'transfer.approval',
            'data' => [
                'reference' => $wdr->reference,
                'amount' => 240000,
                'recipient' => ['recipient_code' => 'RCP_wdr_001'],
            ],
        ]);
        $this->call(
            'POST',
            '/api/paystack/approve-transfer',
            [],
            [],
            [],
            [
                'HTTP_X_PAYSTACK_SIGNATURE' => hash_hmac('sha512', $goodApprovalBody, self::TEST_SECRET),
                'CONTENT_TYPE' => 'application/json',
            ],
            $goodApprovalBody
        )->assertStatus(200);

        // 3. Duplicate transfer.failed webhook only refunds ONCE and records accurate before/after
        $failPayload = json_encode([
            'event' => 'transfer.failed',
            'data' => [
                'reference' => $wdr->reference,
                'reason' => 'Bank timeout',
            ],
        ]);
        $failSig = hash_hmac('sha512', $failPayload, self::TEST_SECRET);

        $this->call(
            'POST',
            '/api/paystack/webhook',
            [],
            [],
            [],
            ['HTTP_X_PAYSTACK_SIGNATURE' => $failSig, 'CONTENT_TYPE' => 'application/json'],
            $failPayload
        )->assertStatus(200);

        // Replay exact same failed webhook
        $this->call(
            'POST',
            '/api/paystack/webhook',
            [],
            [],
            [],
            ['HTTP_X_PAYSTACK_SIGNATURE' => $failSig, 'CONTENT_TYPE' => 'application/json'],
            $failPayload
        )->assertStatus(200);

        $wallet->refresh();
        $this->assertSame(5000.0, (float) $wallet->available_balance);
        $this->assertSame(0.0, (float) $wallet->total_withdrawn);
        $this->assertSame(1, WalletTransaction::where('transaction_type', WalletTransaction::TYPE_REFUND)->count());

        $refundTx = WalletTransaction::where('transaction_type', WalletTransaction::TYPE_REFUND)->firstOrFail();
        $this->assertSame(2500.0, (float) $refundTx->balance_before);
        $this->assertSame(5000.0, (float) $refundTx->balance_after);
    }

    public function test_definitive_paystack_4xx_rejection_refunds_immediately_without_free_money_bug(): void
    {
        $agent = $this->createAgent(900005, 'reject@cribsarena.com');
        $wallet = Wallet::getOrCreate(900005, 'agent');
        $wallet->credit(3000.00);

        $recipient = TransferRecipient::create([
            'user_id' => 900005,
            'user_type' => 'agent',
            'recipient_code' => 'RCP_reject_1',
            'bank_code' => '058',
            'bank_name' => 'GTBank',
            'account_number' => '0123456789',
            'account_name' => 'JANE DOE',
            'is_default' => true,
            'is_active' => true,
        ]);

        $this->actingAsAgent($agent);

        Http::fake([
            'https://api.paystack.co/transfer' => Http::response([
                'status' => false,
                'message' => 'Your balance is not enough to fulfil this request',
            ], 400),
        ]);

        $res = $this->postJson('/api/agent/withdraw', [
            'amount' => 2000.00,
            'recipient_id' => $recipient->id,
        ]);
        $res->assertStatus(400);

        $wallet->refresh();
        $this->assertSame(3000.0, (float) $wallet->available_balance);
        $this->assertSame(0.0, (float) $wallet->total_withdrawn);
        $this->assertSame('failed', WithdrawalRequest::where('user_id', 900005)->firstOrFail()->status);
    }
}
