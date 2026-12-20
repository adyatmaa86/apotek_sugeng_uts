<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class SpayTransaction extends Model
{
    protected $fillable = [
        'user_id',
        'external_id',
        'nominal',
        'metode',
        'status',
        'payment_code',
        'xendit_id',
    ];

    protected $casts = [
        'nominal' => 'integer',
    ];
}
