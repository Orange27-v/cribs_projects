<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class DeviceToken extends Model
{
    use HasFactory;

    protected $fillable = [
        'tokenable_id',
        'tokenable_type',
        'platform',
        'fcm_token',
        'last_seen_at',
    ];

    protected $casts = [
        'last_seen_at' => 'datetime',
    ];

    /**
     * Get the parent tokenable model (user or agent).
     */
    public function tokenable()
    {
        return $this->morphTo();
    }

    /**
     * Atomically bind an FCM token to a single owner without duplicate-key races.
     */
    public static function syncForEntity(
        int $tokenableId,
        string $tokenableType,
        ?string $fcmToken,
        ?string $platform = null
    ): void {
        $token = trim((string) $fcmToken);
        if ($tokenableId <= 0 || $token === '') {
            return;
        }

        $normalizedPlatform = in_array($platform, ['android', 'ios'], true)
            ? $platform
            : null;
        $now = now();

        // Prevent stale cross-account pushes if another account previously used this device.
        static::where('fcm_token', $token)
            ->where(function ($query) use ($tokenableId, $tokenableType) {
                $query->where('tokenable_id', '!=', $tokenableId)
                    ->orWhere('tokenable_type', '!=', $tokenableType);
            })
            ->delete();

        static::upsert(
            [[
                'tokenable_id' => $tokenableId,
                'tokenable_type' => $tokenableType,
                'fcm_token' => $token,
                'platform' => $normalizedPlatform,
                'last_seen_at' => $now,
                'created_at' => $now,
                'updated_at' => $now,
            ]],
            ['tokenable_id', 'tokenable_type', 'fcm_token'],
            ['platform', 'last_seen_at', 'updated_at']
        );
    }

    /**
     * Unbind an FCM token (or all tokens for this entity if omitted) on logout.
     */
    public static function removeForEntity(
        int $tokenableId,
        string $tokenableType,
        ?string $fcmToken = null
    ): void {
        if ($tokenableId <= 0) {
            return;
        }

        $query = static::where('tokenable_id', $tokenableId)
            ->where('tokenable_type', $tokenableType);

        $token = trim((string) $fcmToken);
        if ($token !== '') {
            $query->where('fcm_token', $token);
        }

        $query->delete();
    }
}
