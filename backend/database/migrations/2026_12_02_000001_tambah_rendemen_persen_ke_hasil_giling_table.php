<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * Mengamankan database yang sudah terlanjur menjalankan
 * 2026_12_01_143314_tambah_rendemen_ke_hasil_giling_table sebelum tabel
 * hasil_giling dibuat (migrasi itu kembali lebih awal karena tabel belum ada).
 */
return new class extends Migration
{
    public function up(): void
    {
        if (! Schema::hasTable('hasil_giling') || Schema::hasColumn('hasil_giling', 'rendemen_persen')) {
            return;
        }

        Schema::table('hasil_giling', function (Blueprint $table) {
            $table->decimal('rendemen_persen', 6, 2)->nullable()->after('bagian_pelanggan_kg');
        });
    }

    public function down(): void
    {
        if (Schema::hasColumn('hasil_giling', 'rendemen_persen')) {
            Schema::table('hasil_giling', function (Blueprint $table) {
                $table->dropColumn('rendemen_persen');
            });
        }
    }
};
