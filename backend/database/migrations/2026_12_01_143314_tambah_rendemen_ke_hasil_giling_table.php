<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        if (! Schema::hasTable('hasil_giling') || Schema::hasColumn('hasil_giling', 'rendemen_persen')) {
            return;
        }

        Schema::table('hasil_giling', function (Blueprint $table) {
            // Rendemen = (beras bersih / berat kering) x 100. Nullable karena berat kering bisa belum ada.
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
