<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('users', function (Blueprint $table) {
            if (! Schema::hasColumn('users', 'saldo_spay')) {
                $table->unsignedBigInteger('saldo_spay')->default(0)->after('role');
            }
        });

        Schema::create('spay_transactions', function (Blueprint $table) {
            $table->id();
            $table->unsignedBigInteger('user_id')->index();
            $table->string('external_id', 100)->unique();
            $table->unsignedBigInteger('nominal');
            $table->string('metode', 20); // BRI, BCA, MANDIRI, QRIS
            $table->string('status', 20)->default('PENDING'); // PENDING, PAID, EXPIRED
            $table->text('payment_code')->nullable(); // nomor VA atau string QRIS
            $table->string('xendit_id', 100)->nullable();
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('spay_transactions');
        Schema::table('users', function (Blueprint $table) {
            if (Schema::hasColumn('users', 'saldo_spay')) {
                $table->dropColumn('saldo_spay');
            }
        });
    }
};
