<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Alamat extends Model
{
    protected $table = 'alamats';

    protected $fillable = [
        'pelanggan_id',
        'nama_penerima',
        'no_hp',
        'alamat_detail',
        'kode_pos',
        'provinsi',
        'kota',
        'kecamatan',
        'desa',
        'latitude',
        'longitude',
        'is_utama',
    ];

    protected $casts = [
        'provinsi' => 'array',
        'kota' => 'array',
        'kecamatan' => 'array',
        'desa' => 'array',
        'latitude' => 'float',
        'longitude' => 'float',
        'is_utama' => 'boolean',
    ];
}
