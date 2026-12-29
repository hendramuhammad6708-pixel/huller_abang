<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class KelasPadi extends Model
{
    protected $table = 'kelas_padi';

    protected $fillable = ['nama_kelas', 'jenis_beras', 'rendemen_persen'];

    protected $casts = [
        'jenis_beras' => 'array',
        'rendemen_persen' => 'float',
    ];
}
