<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up()
    {
        if (!Schema::hasTable('client_reports')) {
            Schema::create('client_reports', function (Blueprint $table) {
                $table->id();
                $table->string('agent_id', 64)->index();
                $table->unsignedBigInteger('reported_user_id')->nullable()->index();
                $table->string('issue', 255);
                $table->text('details')->nullable();
                $table->enum('status', ['pending', 'in_progress', 'resolved'])->default('pending');
                $table->timestamps();
            });
        }
    }

    public function down()
    {
        Schema::dropIfExists('client_reports');
    }
};
