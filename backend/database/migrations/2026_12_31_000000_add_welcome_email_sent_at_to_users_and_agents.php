<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up()
    {
        Schema::table('cribs_users', function (Blueprint $table) {
            if (!Schema::hasColumn('cribs_users', 'welcome_email_sent_at')) {
                $table->timestamp('welcome_email_sent_at')->nullable()->after('email_verified_at');
            }
        });

        Schema::table('cribs_agents', function (Blueprint $table) {
            if (!Schema::hasColumn('cribs_agents', 'welcome_email_sent_at')) {
                $table->timestamp('welcome_email_sent_at')->nullable()->after('email_verified_at');
            }
        });
    }

    public function down()
    {
        Schema::table('cribs_users', function (Blueprint $table) {
            if (Schema::hasColumn('cribs_users', 'welcome_email_sent_at')) {
                $table->dropColumn('welcome_email_sent_at');
            }
        });

        Schema::table('cribs_agents', function (Blueprint $table) {
            if (Schema::hasColumn('cribs_agents', 'welcome_email_sent_at')) {
                $table->dropColumn('welcome_email_sent_at');
            }
        });
    }
};
