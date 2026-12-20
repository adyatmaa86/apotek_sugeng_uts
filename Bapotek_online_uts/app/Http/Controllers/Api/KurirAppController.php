<?php

namespace App\Http\Controllers\Api;

use App\Models\Pesanan;
use App\Models\PesananTracking;
use App\Models\User;
use App\Services\FcmService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class KurirAppController extends BaseApiController
{
    /**
     * GET /api/kurir-app/pesanan
     * Menampilkan pesanan yang siap diantar (diproses) atau sedang diantar oleh kurir ini.
     */
    public function index(Request $request): JsonResponse
    {
        $user = $request->user();
        $list = Pesanan::with(['details.produk', 'kurir'])
            ->where(function ($q) use ($user) {
                $q->where('status', 'diproses')
                  ->orWhere('kurir_user_id', $user->id);
            })
            ->latest()
            ->get();

        return $this->sukses($list, 'Daftar tugas kurir berhasil dimuat');
    }

    /**
     * POST /api/kurir-app/pesanan/{id}/terima
     * Kurir menerima pesanan -> status berubah menjadi 'dikirim'.
     */
    public function terima(Request $request, int $id): JsonResponse
    {
        $user = $request->user();
        $pesanan = Pesanan::find($id);
        if (! $pesanan) {
            return $this->gagal('Pesanan tidak ditemukan', 404);
        }

        if ($pesanan->status !== 'diproses') {
            return $this->gagal('Pesanan sudah diambil atau bukan status diproses', 409);
        }

        $pesanan->update([
            'status' => 'dikirim',
            'kurir_user_id' => $user->id,
            'kurir_nama' => $user->name,
            'kurir_no_hp' => $user->no_hp ?: ($request->input('no_hp') ?: '-'),
            'kurir_lat' => $request->input('latitude'),
            'kurir_lng' => $request->input('longitude'),
        ]);

        PesananTracking::create([
            'pesanan_id' => $pesanan->id,
            'judul' => 'Sedang dalam pengiriman',
            'deskripsi' => 'Paket Anda telah diterima kurir ' . $user->name . ' dan sedang dikirim.',
            'latitude' => $request->input('latitude'),
            'longitude' => $request->input('longitude'),
        ]);

        $this->kirimNotifKePelanggan(
            $pesanan,
            'Pesanan Sedang Dikirim',
            "Pesanan #{$pesanan->nomor_pesanan} sedang diantar oleh kurir {$user->name}."
        );

        return $this->sukses($pesanan->fresh(), 'Pesanan berhasil diterima kurir');
    }

    /**
     * POST /api/kurir-app/pesanan/{id}/tracking
     * Kurir melaporkan posisi GPS dan keadaan terkini.
     */
    public function updateTracking(Request $request, int $id): JsonResponse
    {
        $request->validate([
            'judul' => 'required|string|max:255',
            'deskripsi' => 'nullable|string|max:500',
            'latitude' => 'nullable|numeric',
            'longitude' => 'nullable|numeric',
        ]);

        $pesanan = Pesanan::find($id);
        if (! $pesanan) {
            return $this->gagal('Pesanan tidak ditemukan', 404);
        }

        if ($request->filled('latitude') && $request->filled('longitude')) {
            $pesanan->update([
                'kurir_lat' => $request->input('latitude'),
                'kurir_lng' => $request->input('longitude'),
            ]);
        }

        $tracking = PesananTracking::create([
            'pesanan_id' => $pesanan->id,
            'judul' => $request->input('judul'),
            'deskripsi' => $request->input('deskripsi', ''),
            'latitude' => $request->input('latitude'),
            'longitude' => $request->input('longitude'),
        ]);

        return $this->sukses($tracking, 'Status pengiriman berhasil diperbarui');
    }

    /**
     * POST /api/kurir-app/pesanan/{id}/selesai
     * Kurir mengunggah bukti foto sampai -> status menjadi 'selesai'.
     */
    public function selesai(Request $request, int $id): JsonResponse
    {
        $request->validate([
            'foto_bukti_sampai' => 'required|image|mimes:jpg,jpeg,png,webp|max:5120',
            'latitude' => 'nullable|numeric',
            'longitude' => 'nullable|numeric',
        ]);

        $pesanan = Pesanan::find($id);
        if (! $pesanan) {
            return $this->gagal('Pesanan tidak ditemukan', 404);
        }

        $path = $request->file('foto_bukti_sampai')->store(
            'bukti_sampai',
            config('filesystems.default')
        );

        $pesanan->update([
            'status' => 'selesai',
            'foto_bukti_sampai' => $path,
            'kurir_lat' => $request->input('latitude', $pesanan->kurir_lat),
            'kurir_lng' => $request->input('longitude', $pesanan->kurir_lng),
        ]);

        PesananTracking::create([
            'pesanan_id' => $pesanan->id,
            'judul' => 'Pesanan telah sampai',
            'deskripsi' => 'Paket telah diterima oleh pelanggan dengan bukti foto pengiriman.',
            'latitude' => $request->input('latitude'),
            'longitude' => $request->input('longitude'),
        ]);

        $this->kirimNotifKePelanggan(
            $pesanan,
            'Pesanan Telah Sampai',
            "Pesanan #{$pesanan->nomor_pesanan} sudah sampai! Silakan beri ulasan."
        );

        return $this->sukses($pesanan->fresh(), 'Pesanan berhasil diselesaikan');
    }

    /**
     * GET /api/pesanan/{id}/tracking
     * Endpoint untuk Flutter pelanggan membaca posisi kurir & timeline real-time.
     */
    public function trackingPelanggan(int $id): JsonResponse
    {
        $pesanan = Pesanan::find($id);
        if (! $pesanan) {
            return $this->gagal('Pesanan tidak ditemukan', 404);
        }

        $trackings = PesananTracking::where('pesanan_id', $id)
            ->latest()
            ->get();

        return $this->sukses([
            'status' => $pesanan->status,
            'kurir_nama' => $pesanan->kurir_nama,
            'kurir_no_hp' => $pesanan->kurir_no_hp,
            'kurir_lat' => $pesanan->kurir_lat,
            'kurir_lng' => $pesanan->kurir_lng,
            'foto_bukti_sampai' => $pesanan->foto_bukti_sampai
                ? url('/api/media/' . ltrim($pesanan->foto_bukti_sampai, '/'))
                : null,
            'trackings' => $trackings,
        ], 'Data tracking berhasil dimuat');
    }

    private function kirimNotifKePelanggan(Pesanan $pesanan, string $judul, string $isi): void
    {
        $pelangganId = (string) $pesanan->pelanggan_id;
        if (str_starts_with($pelangganId, 'user_')) {
            $pemilik = User::find((int) substr($pelangganId, 5));
            if ($pemilik) {
                FcmService::kirimKeUser($pemilik, $judul, $isi);
            }
        }
    }
}
