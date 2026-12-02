<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class LogPadiMasuk extends Model
{
    public const UPDATED_AT = null;

    protected $table = 'log_padi_masuk';

    protected $fillable = ['padi_masuk_id', 'user_id', 'aksi', 'keterangan'];

    public function user(): BelongsTo
    {
        // Nama pengguna pada jejak audit tetap ada meskipun akun dihapus.
        return $this->belongsTo(User::class)->withTrashed();
    }
}
