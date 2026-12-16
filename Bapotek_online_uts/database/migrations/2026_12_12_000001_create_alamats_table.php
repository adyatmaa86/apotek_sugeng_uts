<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('alamats', function (Blueprint $table) {
            $table->id();
            $table->string('pelanggan_id')->index();
            $table->string('nama_penerima');
            $table->string('no_hp', 30);
            $table->text('alamat_detail');
            $table->string('kode_pos', 20)->nullable();
            $table->json('provinsi')->nullable();
            $table->json('kota')->nullable();
            $table->json('kecamatan')->nullable();
            $table->json('desa')->nullable();
            $table->decimal('latitude', 10, 7)->nullable();
            $table->decimal('longitude', 10, 7)->nullable();
            $table->boolean('is_utama')->default(false);
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('alamats');
    }
};
