<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('pengambilan_beras', function (Blueprint $table) {
            $table->id();
            $table->foreignId('pelanggan_id')->constrained('pelanggan');
            $table->date('tanggal');
            $table->decimal('jumlah_kg', 10, 2);
            $table->string('catatan', 255)->nullable();
            $table->foreignId('dibuat_oleh')->nullable()->constrained('users');
            $table->timestamps();

            $table->index(['pelanggan_id', 'tanggal']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('pengambilan_beras');
    }
};
