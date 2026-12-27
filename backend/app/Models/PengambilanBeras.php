<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class PengambilanBeras extends Model
{
    protected $table = 'pengambilan_beras';

    protected $fillable = [
        'pelanggan_id', 'tanggal', 'jumlah_kg', 'catatan', 'dibuat_oleh',
    ];

    protected $casts = [
        'tanggal' => 'date',
        'jumlah_kg' => 'float',
    ];

    public function pelanggan(): BelongsTo
    {
        return $this->belongsTo(Pelanggan::class);
    }
}
