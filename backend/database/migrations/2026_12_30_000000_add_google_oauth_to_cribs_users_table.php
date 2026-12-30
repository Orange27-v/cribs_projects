<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up()
    {
        Schema::table('cribs_users', function (Blueprint $table) {
            if (!Schema::hasColumn('cribs_users', 'google_id')) {
                $table->string('google_id', 255)->nullable()->unique()->after('email');
            }
            if (!Schema::hasColumn('cribs_users', 'auth_provider')) {
                $table->string('auth_provider', 32)->default('email')->after('google_id');
            }
        });

        // Allow Google-first accounts before phone onboarding or passwordless creation.
        if (in_array(DB::getDriverName(), ['mysql', 'mariadb'], true)) {
            DB::statement('ALTER TABLE `cribs_users` MODIFY `phone` VARCHAR(255) NULL DEFAULT NULL');
            DB::statement('ALTER TABLE `cribs_users` MODIFY `password` VARCHAR(255) NULL DEFAULT NULL');
        }
    }

    public function down()
    {
        Schema::table('cribs_users', function (Blueprint $table) {
            if (Schema::hasColumn('cribs_users', 'auth_provider')) {
                $table->dropColumn('auth_provider');
            }
            if (Schema::hasColumn('cribs_users', 'google_id')) {
                $table->dropUnique(['google_id']);
                $table->dropColumn('google_id');
            }
        });
    }
};
