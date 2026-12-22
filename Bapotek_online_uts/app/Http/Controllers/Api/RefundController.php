<?php

namespace App\Http\Controllers\Api;

use App\Models\Pesanan;
use App\Models\Refund;
use App\Models\SpayTransaction;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Str;

class RefundController extends BaseApiController
{
    public function store(Request $request, int $id): JsonResponse
    {
        $request->validate([
            'alasan' => 'required|string|max:1000',
            'foto_bukti' => 'nullable|image|mimes:jpg,jpeg,png,webp|max:5120',
        ]);

        $pesanan = Pesanan::find($id);
        if (! $pesanan || ! $this->milikSaya($request, (string) $pesanan->pelanggan_id)) {
            return $this->gagal('Pesanan tidak ditemukan', 404);
        }

        if (! in_array($pesanan->status, ['dibayar', 'diproses', 'dikirim', 'selesai'], true)) {
            return $this->gagal('Pesanan dengan status saat ini tidak dapat diajukan refund.', 409);
        }

        if (Refund::where('pesanan_id', $id)->exists()) {
            return $this->gagal('Pengajuan refund untuk pesanan ini sudah pernah dibuat.', 409);
        }

        $user = $request->user();
        $path = $request->hasFile('foto_bukti')
            ? $request->file('foto_bukti')->store('refund_bukti', config('filesystems.default'))
            : null;

        $nominal = (int) $pesanan->total;

        // Semua pengajuan refund menunggu persetujuan Admin terlebih dahulu
        $refund = Refund::create([
            'pesanan_id' => $pesanan->id,
            'user_id' => $user->id,
            'alasan' => $request->input('alasan'),
            'foto_bukti' => $path,
            'metode_pembayaran' => strtoupper((string) $pesanan->metode_pembayaran),
            'nominal' => $nominal,
            'status' => 'PENDING',
        ]);

        return $this->sukses(
            $refund,
            'Pengajuan refund dikirim. Menunggu persetujuan Admin.',
            201,
        );
    }
}
