<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('kelas_padi', function (Blueprint $table) {
            // Target/standar rendemen per kelas padi (persen). Opsional.
            $table->decimal('rendemen_persen', 5, 2)->nullable()->after('nama_kelas');
        });
    }

    public function down(): void
    {
        Schema::table('kelas_padi', function (Blueprint $table) {
            $table->dropColumn('rendemen_persen');
        });
    }
};
