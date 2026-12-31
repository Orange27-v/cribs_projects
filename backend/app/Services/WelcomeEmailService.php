<?php

namespace App\Services;

use App\Mail\AgentWelcomeMail;
use App\Mail\WelcomeMail;
use App\Models\Agent;
use App\Models\User;
use Illuminate\Mail\Mailable;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Mail;

/**
 * Coordinates idempotent, non-blocking welcome email delivery for seekers and agents.
 */
class WelcomeEmailService
{
    /**
     * Dispatch the Cribs Arena welcome email once for a verified seeker.
     */
    public static function sendUserWelcomeIfNeeded(User $user): void
    {
        $displayName = trim("{$user->first_name} {$user->last_name}");
        if ($displayName === '') {
            $displayName = explode('@', (string) $user->email)[0] ?: 'there';
        }

        self::dispatchOnce(
            table: 'cribs_users',
            recordId: (int) $user->id,
            email: (string) $user->email,
            mailable: new WelcomeMail($displayName),
            roleLabel: 'user'
        );
    }

    /**
     * Dispatch the Cribs Agents welcome email once for a verified agent.
     */
    public static function sendAgentWelcomeIfNeeded(Agent $agent): void
    {
        $displayName = trim("{$agent->first_name} {$agent->last_name}");
        if ($displayName === '') {
            $displayName = explode('@', (string) $agent->email)[0] ?: 'Agent';
        }

        self::dispatchOnce(
            table: 'cribs_agents',
            recordId: (int) $agent->id,
            email: (string) $agent->email,
            mailable: new AgentWelcomeMail($displayName),
            roleLabel: 'agent'
        );
    }

    /**
     * Atomically claim welcome_email_sent_at and dispatch sending after the HTTP response.
     */
    private static function dispatchOnce(
        string $table,
        int $recordId,
        string $email,
        Mailable $mailable,
        string $roleLabel
    ): void {
        $recipient = trim($email);
        if ($recordId <= 0 || $recipient === '' || !filter_var($recipient, FILTER_VALIDATE_EMAIL)) {
            return;
        }

        $claimed = DB::table($table)
            ->where('id', $recordId)
            ->whereNull('welcome_email_sent_at')
            ->update(['welcome_email_sent_at' => now()]);

        if ($claimed !== 1) {
            return;
        }

        dispatch(function () use ($table, $recordId, $recipient, $mailable, $roleLabel) {
            try {
                Mail::to($recipient)->send($mailable);
            } catch (\Throwable $e) {
                // Release claim on transient transport failure so a retry can still deliver.
                try {
                    DB::table($table)
                        ->where('id', $recordId)
                        ->update(['welcome_email_sent_at' => null]);
                } catch (\Throwable) {}

                Log::error("Failed to send {$roleLabel} welcome email: " . $e->getMessage());
            }
        })->afterResponse();
    }
}
