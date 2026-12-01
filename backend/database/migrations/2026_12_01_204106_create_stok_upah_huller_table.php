<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('stok_upah_huller', function (Blueprint $table) {
            $table->id();
            $table->string('kunci', 50)->unique();
            $table->decimal('saldo_kg', 12, 2)->default(0);
            $table->timestamps();
        });

        $now = now();
        DB::table('stok_upah_huller')->insert([
            ['kunci' => 'upah_owner', 'saldo_kg' => 0, 'created_at' => $now, 'updated_at' => $now],
            ['kunci' => 'hak_operator', 'saldo_kg' => 0, 'created_at' => $now, 'updated_at' => $now],
        ]);
    }

    public function down(): void
    {
        Schema::dropIfExists('stok_upah_huller');
    }
};
