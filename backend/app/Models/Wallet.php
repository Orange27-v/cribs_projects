<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\QueryException;
use Illuminate\Support\Facades\DB;

class Wallet extends Model
{
    protected $table = 'wallets';

    protected $fillable = [
        'user_id',
        'user_type',
        'available_balance',
        'pending_balance',
        'total_earned',
        'total_withdrawn',
        'currency',
    ];

    protected $casts = [
        'available_balance' => 'float',
        'pending_balance' => 'float',
        'total_earned' => 'float',
        'total_withdrawn' => 'float',
    ];

    /**
     * Get wallet transactions
     */
    public function transactions(): HasMany
    {
        return $this->hasMany(WalletTransaction::class, 'wallet_id');
    }

    /**
     * Convert decimal Naira amount safely into integer kobo without float truncation drift.
     */
    public static function toKobo(float|int|string $amount): int
    {
        if (!is_numeric($amount)) {
            return 0;
        }
        $normalized = (float) $amount;
        if (!is_finite($normalized)) {
            return 0;
        }
        return (int) round($normalized * 100);
    }

    /**
     * Fetch current non-negative platform fee from settings consistently across all wallet flows.
     */
    public static function currentPlatformFee(float $default = 0.0): float
    {
        $rawFee = DB::table('platform_settings')
            ->where('key_name', 'platform_fee')
            ->value('value');

        if ($rawFee === null || !is_numeric($rawFee)) {
            return max(0.0, round($default, 2));
        }

        return max(0.0, round((float) $rawFee, 2));
    }

    /**
     * Acquire a row-level FOR UPDATE lock on the owner's wallet inside an active DB transaction.
     */
    public static function lockForOwner(int $userId, string $userType = 'agent'): self
    {
        $wallet = self::where('user_id', $userId)
            ->where('user_type', $userType)
            ->lockForUpdate()
            ->first();

        if ($wallet) {
            return $wallet;
        }

        try {
            self::create([
                'user_id' => $userId,
                'user_type' => $userType,
                'available_balance' => 0.00,
                'pending_balance' => 0.00,
                'total_earned' => 0.00,
                'total_withdrawn' => 0.00,
                'currency' => 'NGN',
            ]);
        } catch (QueryException) {
            // Another concurrent transaction inserted the wallet row first.
        }

        return self::where('user_id', $userId)
            ->where('user_type', $userType)
            ->lockForUpdate()
            ->firstOrFail();
    }

    /**
     * Get or create wallet for a user/agent
     */
    public static function getOrCreate(int $userId, string $userType = 'agent'): self
    {
        return self::firstOrCreate(
            [
                'user_id' => $userId,
                'user_type' => $userType,
            ],
            [
                'available_balance' => 0.00,
                'pending_balance' => 0.00,
                'total_earned' => 0.00,
                'total_withdrawn' => 0.00,
                'currency' => 'NGN',
            ]
        );
    }

    /**
     * Add funds to available balance
     */
    public function credit(float $amount): bool
    {
        if ($amount <= 0 || !is_finite($amount)) {
            return false;
        }

        $rounded = round($amount, 2);
        $this->available_balance = round(((float) $this->available_balance) + $rounded, 2);
        $this->total_earned = round(((float) $this->total_earned) + $rounded, 2);
        return $this->save();
    }

    /**
     * Deduct funds from available balance
     */
    public function debit(float $amount): bool
    {
        if ($amount <= 0 || !is_finite($amount) || !$this->canWithdraw($amount)) {
            return false;
        }

        $this->available_balance = round(((float) $this->available_balance) - round($amount, 2), 2);
        return $this->save();
    }

    /**
     * Move funds to pending (escrow hold)
     */
    public function holdInEscrow(float $amount): bool
    {
        if ($amount <= 0 || !is_finite($amount) || !$this->canWithdraw($amount)) {
            return false;
        }

        $rounded = round($amount, 2);
        $this->available_balance = round(((float) $this->available_balance) - $rounded, 2);
        $this->pending_balance = round(((float) $this->pending_balance) + $rounded, 2);
        return $this->save();
    }

    /**
     * Release funds from pending to available
     */
    public function releaseFromEscrow(float $amount): bool
    {
        if ($amount <= 0 || !is_finite($amount)) {
            return false;
        }

        if (self::toKobo((float) $this->pending_balance) < self::toKobo($amount)) {
            return false;
        }

        $rounded = round($amount, 2);
        $this->pending_balance = round(((float) $this->pending_balance) - $rounded, 2);
        $this->available_balance = round(((float) $this->available_balance) + $rounded, 2);
        return $this->save();
    }

    /**
     * Record a withdrawal
     */
    public function recordWithdrawal(float $amount): bool
    {
        if ($amount <= 0 || !is_finite($amount)) {
            return false;
        }

        $this->total_withdrawn = round(((float) $this->total_withdrawn) + round($amount, 2), 2);
        return $this->save();
    }

    /**
     * Refund a failed withdrawal
     */
    public function refundWithdrawal(float $amount): bool
    {
        if ($amount <= 0 || !is_finite($amount)) {
            return false;
        }

        $rounded = round($amount, 2);
        $this->available_balance = round(((float) $this->available_balance) + $rounded, 2);
        $this->total_withdrawn = max(0.0, round(((float) $this->total_withdrawn) - $rounded, 2));
        return $this->save();
    }


    /**
     * Check if user can withdraw specified amount (comparing integer kobo avoids float edge drift).
     */
    public function canWithdraw(float $amount): bool
    {
        if ($amount <= 0 || !is_finite($amount)) {
            return false;
        }

        return self::toKobo((float) $this->available_balance) >= self::toKobo($amount);
    }

    /**
     * Get total balance (available + pending)
     */
    public function getTotalBalanceAttribute(): float
    {
        return round(((float) $this->available_balance) + ((float) $this->pending_balance), 2);
    }
}
