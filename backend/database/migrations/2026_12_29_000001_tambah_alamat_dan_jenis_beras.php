<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('pelanggan', function (Blueprint $table) {
            $table->string('alamat', 255)->nullable()->after('kontak');
        });

        // Daftar nama jenis beras yang termasuk dalam satu kelas
        Schema::table('kelas_padi', function (Blueprint $table) {
            $table->json('jenis_beras')->nullable()->after('nama_kelas');
        });
    }

    public function down(): void
    {
        Schema::table('pelanggan', fn (Blueprint $table) => $table->dropColumn('alamat'));
        Schema::table('kelas_padi', fn (Blueprint $table) => $table->dropColumn('jenis_beras'));
    }
};
