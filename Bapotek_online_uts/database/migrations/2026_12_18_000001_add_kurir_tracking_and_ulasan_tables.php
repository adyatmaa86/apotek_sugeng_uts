<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('users', function (Blueprint $table) {
            if (! Schema::hasColumn('users', 'no_hp')) {
                $table->string('no_hp', 30)->nullable()->after('email');
            }
            if (! Schema::hasColumn('users', 'role')) {
                $table->string('role', 30)->default('pelanggan')->after('no_hp');
            }
        });

        Schema::table('pesanans', function (Blueprint $table) {
            if (! Schema::hasColumn('pesanans', 'kurir_user_id')) {
                $table->unsignedBigInteger('kurir_user_id')->nullable()->after('kurir_id');
                $table->string('kurir_nama')->nullable()->after('kurir_user_id');
                $table->string('kurir_no_hp', 30)->nullable()->after('kurir_nama');
                $table->decimal('kurir_lat', 10, 7)->nullable()->after('kurir_no_hp');
                $table->decimal('kurir_lng', 10, 7)->nullable()->after('kurir_lat');
                $table->string('foto_bukti_sampai')->nullable()->after('foto_resep');
            }
        });

        Schema::create('pesanan_trackings', function (Blueprint $table) {
            $table->id();
            $table->foreignId('pesanan_id')->constrained('pesanans')->cascadeOnDelete();
            $table->string('judul');
            $table->text('deskripsi')->nullable();
            $table->decimal('latitude', 10, 7)->nullable();
            $table->decimal('longitude', 10, 7)->nullable();
            $table->timestamps();
        });

        Schema::create('ulasans', function (Blueprint $table) {
            $table->id();
            $table->foreignId('pesanan_id')->constrained('pesanans')->cascadeOnDelete();
            $table->foreignId('produk_id')->constrained('produks')->cascadeOnDelete();
            $table->foreignId('user_id')->constrained('users')->cascadeOnDelete();
            $table->unsignedTinyInteger('rating');
            $table->text('komentar')->nullable();
            $table->timestamps();
            $table->unique(['pesanan_id', 'produk_id', 'user_id']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('ulasans');
        Schema::dropIfExists('pesanan_trackings');
        Schema::table('pesanans', function (Blueprint $table) {
            $table->dropColumn([
                'kurir_user_id',
                'kurir_nama',
                'kurir_no_hp',
                'kurir_lat',
                'kurir_lng',
                'foto_bukti_sampai',
            ]);
        });
        Schema::table('users', function (Blueprint $table) {
            $table->dropColumn(['no_hp', 'role']);
        });
    }
};
