<?php

namespace App\Http\Controllers\Api;

use App\Models\Pesanan;
use App\Models\Ulasan;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class UlasanController extends BaseApiController
{
    /**
     * GET /api/produk/{id}/ulasan
     */
    public function indexByProduk(int $id): JsonResponse
    {
        $list = Ulasan::with('user:id,name')
            ->where('produk_id', $id)
            ->latest()
            ->get();

        return $this->sukses($list, 'Daftar ulasan produk berhasil dimuat');
    }

    /**
     * POST /api/pesanan/{id}/ulasan
     */
    public function store(Request $request, int $id): JsonResponse
    {
        $request->validate([
            'rating' => 'required|integer|min:1|max:5',
            'komentar' => 'nullable|string|max:1000',
        ]);

        $user = $request->user();
        $pesanan = Pesanan::with('details')->find($id);
        if (! $pesanan) {
            return $this->gagal('Pesanan tidak ditemukan', 404);
        }

        if ($pesanan->status !== 'selesai') {
            return $this->gagal('Ulasan hanya dapat diberikan setelah pesanan selesai.', 422);
        }

        $tersimpan = [];
        foreach ($pesanan->details as $detail) {
            $tersimpan[] = Ulasan::updateOrCreate(
                [
                    'pesanan_id' => $pesanan->id,
                    'produk_id' => $detail->produk_id,
                    'user_id' => $user->id,
                ],
                [
                    'rating' => (int) $request->input('rating'),
                    'komentar' => $request->input('komentar', ''),
                ]
            );
        }

        return $this->sukses($tersimpan, 'Terima kasih atas ulasan Anda!', 201);
    }
}
