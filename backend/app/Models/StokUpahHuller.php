<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class StokUpahHuller extends Model
{
    protected $table = 'stok_upah_huller';

    public const KUNCI_OWNER = 'upah_owner';

    public const KUNCI_OPERATOR = 'hak_operator';

    protected $fillable = ['kunci', 'saldo_kg'];

    protected $casts = [
        'saldo_kg' => 'float',
    ];
}
