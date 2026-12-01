<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('mutasi_saldo_pelanggan', function (Blueprint $table) {
            $table->id();
            $table->foreignId('pelanggan_id')->constrained('pelanggan');
            $table->foreignId('padi_masuk_id')->nullable()->constrained('padi_masuk');
            $table->string('jenis', 30);
            $table->decimal('jumlah_kg', 10, 2);
            $table->decimal('saldo_sebelum_kg', 12, 2);
            $table->decimal('saldo_sesudah_kg', 12, 2);
            $table->string('keterangan', 255)->nullable();
            $table->foreignId('dibuat_oleh')->nullable()->constrained('users');
            $table->timestamp('created_at')->useCurrent();

            $table->index(['pelanggan_id', 'created_at']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('mutasi_saldo_pelanggan');
    }
};
