<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class MutasiSaldoPelanggan extends Model
{
    public const UPDATED_AT = null;

    protected $table = 'mutasi_saldo_pelanggan';

    protected $fillable = [
        'pelanggan_id', 'padi_masuk_id', 'jenis', 'jumlah_kg',
        'saldo_sebelum_kg', 'saldo_sesudah_kg', 'keterangan', 'dibuat_oleh',
    ];

    protected $casts = [
        'jumlah_kg' => 'float',
        'saldo_sebelum_kg' => 'float',
        'saldo_sesudah_kg' => 'float',
    ];
}
