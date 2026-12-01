<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class KelasPadi extends Model
{
    protected $table = 'kelas_padi';

    protected $fillable = ['nama_kelas', 'rendemen_persen'];

    protected $casts = [
        'rendemen_persen' => 'float',
    ];
}
