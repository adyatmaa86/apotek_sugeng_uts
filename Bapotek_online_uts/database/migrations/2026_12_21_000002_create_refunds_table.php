<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('refunds', function (Blueprint $table) {
            $table->id();
            $table->unsignedBigInteger('pesanan_id')->index();
            $table->unsignedBigInteger('user_id')->index();
            $table->text('alasan');
            $table->string('foto_bukti')->nullable();
            $table->string('metode_pembayaran', 40);
            $table->unsignedBigInteger('nominal');
            $table->string('status', 20)->default('PENDING'); // PENDING, APPROVED, REJECTED
            $table->string('catatan_admin')->nullable();
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('refunds');
    }
};
