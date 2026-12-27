<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class MutasiStokUpah extends Model
{
    public const UPDATED_AT = null;

    protected $table = 'mutasi_stok_upah';

    protected $fillable = [
        'stok_upah_huller_id', 'padi_masuk_id', 'jenis', 'jumlah_kg',
        'saldo_sebelum_kg', 'saldo_sesudah_kg', 'keterangan', 'dibuat_oleh',
    ];

    protected $casts = [
        'jumlah_kg' => 'float',
        'saldo_sebelum_kg' => 'float',
        'saldo_sesudah_kg' => 'float',
    ];

    public function stok(): BelongsTo
    {
        return $this->belongsTo(StokUpahHuller::class, 'stok_upah_huller_id');
    }

    public function padiMasuk(): BelongsTo
    {
        return $this->belongsTo(PadiMasuk::class, 'padi_masuk_id');
    }

    public function pembuat(): BelongsTo
    {
        return $this->belongsTo(User::class, 'dibuat_oleh');
    }
}
