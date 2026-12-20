<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('kurirs', function (Blueprint $table) {
            $cols = array_filter(
                ['wilayah', 'tarif', 'estimasi'],
                fn ($c) => Schema::hasColumn('kurirs', $c),
            );
            if (! empty($cols)) {
                $table->dropColumn(array_values($cols));
            }
        });
    }

    public function down(): void
    {
        Schema::table('kurirs', function (Blueprint $table) {
            if (! Schema::hasColumn('kurirs', 'wilayah')) {
                $table->string('wilayah')->nullable();
            }
            if (! Schema::hasColumn('kurirs', 'tarif')) {
                $table->integer('tarif')->default(0);
            }
            if (! Schema::hasColumn('kurirs', 'estimasi')) {
                $table->string('estimasi', 100)->nullable();
            }
        });
    }
};
