<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class PaymentLog extends Model
{
    protected $table = 'payment_logs';

    protected $fillable = [
        'nomor_pesanan',
        'external_id',
        'status',
        'metode',
        'payload',
    ];

    protected $casts = [
        'payload' => 'array',
    ];
}
