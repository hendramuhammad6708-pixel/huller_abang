<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class HasilGiling extends Model
{
    protected $table = 'hasil_giling';

    protected $fillable = [
        'padi_masuk_id', 'tanggal_giling', 'berat_beras_bersih_kg', 'operator_id',
        'catatan', 'persen_upah', 'persen_hak_operator', 'upah_kotor_kg',
        'hak_operator_kg', 'upah_owner_kg', 'bagian_pelanggan_kg', 'rendemen_persen', 'dibuat_oleh',
    ];

    protected $casts = [
        'tanggal_giling' => 'date',
        'berat_beras_bersih_kg' => 'float',
        'persen_upah' => 'float',
        'persen_hak_operator' => 'float',
        'upah_kotor_kg' => 'float',
        'hak_operator_kg' => 'float',
        'upah_owner_kg' => 'float',
        'bagian_pelanggan_kg' => 'float',
        'rendemen_persen' => 'float',
    ];

    public function padiMasuk(): BelongsTo
    {
        return $this->belongsTo(PadiMasuk::class);
    }

    public function operator(): BelongsTo
    {
        // Operator yang dihapus tetap tampil pada riwayat hasil giling.
        return $this->belongsTo(User::class, 'operator_id')->withTrashed();
    }
}
