<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    /**
     * Add database-level uniqueness guards on wallet settlement and withdrawal references.
     */
    public function up(): void
    {
        if (Schema::hasTable('wallet_transactions') && !$this->indexExists('wallet_transactions', 'wt_paystack_ref_type_unique')) {
            Schema::table('wallet_transactions', function (Blueprint $table) {
                $table->unique(['paystack_reference', 'transaction_type'], 'wt_paystack_ref_type_unique');
            });
        }

        if (Schema::hasTable('withdrawal_requests') && !$this->indexExists('withdrawal_requests', 'wr_paystack_ref_unique')) {
            Schema::table('withdrawal_requests', function (Blueprint $table) {
                $table->unique('paystack_reference', 'wr_paystack_ref_unique');
            });
        }
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        if (Schema::hasTable('wallet_transactions') && $this->indexExists('wallet_transactions', 'wt_paystack_ref_type_unique')) {
            Schema::table('wallet_transactions', function (Blueprint $table) {
                $table->dropUnique('wt_paystack_ref_type_unique');
            });
        }

        if (Schema::hasTable('withdrawal_requests') && $this->indexExists('withdrawal_requests', 'wr_paystack_ref_unique')) {
            Schema::table('withdrawal_requests', function (Blueprint $table) {
                $table->dropUnique('wr_paystack_ref_unique');
            });
        }
    }

    private function indexExists(string $table, string $indexName): bool
    {
        $driver = DB::getDriverName();
        if ($driver === 'sqlite') {
            $indexes = DB::select("PRAGMA index_list('{$table}')");
            foreach ($indexes as $idx) {
                if (($idx->name ?? null) === $indexName) {
                    return true;
                }
            }
            return false;
        }

        $rows = DB::select("SHOW INDEX FROM `{$table}` WHERE Key_name = ?", [$indexName]);
        return count($rows) > 0;
    }
};
