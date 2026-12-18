<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class PesananTracking extends Model
{
    protected $table = 'pesanan_trackings';

    protected $fillable = [
        'pesanan_id',
        'judul',
        'deskripsi',
        'latitude',
        'longitude',
    ];

    protected $casts = [
        'latitude' => 'float',
        'longitude' => 'float',
    ];
}
