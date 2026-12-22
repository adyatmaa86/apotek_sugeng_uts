<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class Pesanan extends Model
{
    use HasFactory;

    protected $table = 'pesanans';

    protected $fillable = [
        'nomor_pesanan',
        'pelanggan_id',
        'nama_penerima',
        'alamat',
        'kurir_id',
        'ongkos_kirim',
        'subtotal',
        'total',
        'metode_pembayaran',
        'status',
        'nomor_resep',
        'foto_resep',
        'rajaongkir_service',
        'xendit_invoice_id',
        'xendit_payment_url',
        'xendit_status',
        'kurir_user_id',
        'kurir_nama',
        'kurir_no_hp',
        'kurir_lat',
        'kurir_lng',
        'foto_bukti_sampai',
    ];

    protected $casts = [
        'ongkos_kirim' => 'integer',
        'subtotal' => 'integer',
        'total' => 'integer',
    ];

    protected $appends = ['refund_status'];

    public function refund()
    {
        return $this->hasOne(Refund::class, 'pesanan_id');
    }

    public function getRefundStatusAttribute(): ?string
    {
        if ($this->relationLoaded('refund')) {
            return $this->refund?->status;
        }
        return null;
    }

    public function kurir()
    {
        return $this->belongsTo(Kurir::class, 'kurir_id');
    }

    public function details()
    {
        return $this->hasMany(PesananDetail::class, 'pesanan_id');
    }

    public function kunciIdempoten()
    {
        return $this->hasOne(KunciIdempoten::class, 'pesanan_id');
    }
}
