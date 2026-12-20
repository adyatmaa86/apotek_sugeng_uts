<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Refund extends Model
{
    protected $fillable = [
        'pesanan_id',
        'user_id',
        'alasan',
        'foto_bukti',
        'metode_pembayaran',
        'nominal',
        'status',
        'catatan_admin',
    ];

    protected $casts = [
        'nominal' => 'integer',
    ];

    public function pesanan()
    {
        return $this->belongsTo(Pesanan::class, 'pesanan_id');
    }

    public function user()
    {
        return $this->belongsTo(User::class, 'user_id');
    }
}
