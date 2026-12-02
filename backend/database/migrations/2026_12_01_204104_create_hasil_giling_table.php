<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('hasil_giling', function (Blueprint $table) {
            $table->id();
            $table->foreignId('padi_masuk_id')->unique()->constrained('padi_masuk');
            $table->date('tanggal_giling')->index();
            $table->decimal('berat_beras_bersih_kg', 10, 2);
            $table->foreignId('operator_id')->constrained('users');
            $table->string('catatan', 255)->nullable();

            // Snapshot perhitungan saat giling disimpan (audit, tidak ikut berubah bila pengaturan berubah)
            $table->decimal('persen_upah', 5, 2);
            $table->decimal('persen_hak_operator', 5, 2);
            $table->decimal('upah_kotor_kg', 10, 2);
            $table->decimal('hak_operator_kg', 10, 2);
            $table->decimal('upah_owner_kg', 10, 2);
            $table->decimal('bagian_pelanggan_kg', 10, 2);
            // Rendemen = (beras bersih / berat kering) x 100. Nullable karena berat kering bisa belum ada.
            $table->decimal('rendemen_persen', 6, 2)->nullable();

            $table->foreignId('dibuat_oleh')->nullable()->constrained('users');
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('hasil_giling');
    }
};
