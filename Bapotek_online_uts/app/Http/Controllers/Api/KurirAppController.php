<?php

namespace App\Http\Controllers\Api;

use App\Models\Alamat;
use App\Models\Pesanan;
use App\Models\PesananTracking;
use App\Models\User;
use App\Services\FcmService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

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
            ->whereIn('status', ['diproses', 'dikirim'])
            ->where(function ($q) use ($user) {
                $q->where('status', 'diproses')
                  ->orWhere(function ($sub) {
                      $sub->where('status', 'dikirim')
                          ->whereNull('kurir_user_id');
                  })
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
        $hasil = DB::transaction(function () use ($request, $user, $id) {
            $pesanan = Pesanan::where('id', $id)->lockForUpdate()->first();
            if (! $pesanan) {
                return ['status' => 404, 'pesan' => 'Pesanan tidak ditemukan'];
            }

            $bisaDiambil = $pesanan->status === 'diproses'
                || ($pesanan->status === 'dikirim' && is_null($pesanan->kurir_user_id));

            if (! $bisaDiambil) {
                return ['status' => 409, 'pesan' => 'Pesanan sudah diambil oleh kurir lain'];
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

            return ['status' => 200, 'pesanan' => $pesanan];
        });

        if ($hasil['status'] !== 200) {
            return $this->gagal($hasil['pesan'], $hasil['status']);
        }

        $pesanan = $hasil['pesanan'];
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

        $user = $request->user();
        $pesanan = Pesanan::find($id);
        if (! $pesanan) {
            return $this->gagal('Pesanan tidak ditemukan', 404);
        }
        if ($pesanan->status !== 'dikirim' || (int) $pesanan->kurir_user_id !== (int) $user->id) {
            return $this->gagal('Anda tidak berwenang memperbarui tracking pesanan ini', 403);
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

        $user = $request->user();
        $pesanan = Pesanan::find($id);
        if (! $pesanan) {
            return $this->gagal('Pesanan tidak ditemukan', 404);
        }
        if ($pesanan->status !== 'dikirim' || (int) $pesanan->kurir_user_id !== (int) $user->id) {
            return $this->gagal('Anda tidak berwenang menyelesaikan pesanan ini', 403);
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

        $tujuanLat = null;
        $tujuanLng = null;
        $pelangganId = (string) $pesanan->pelanggan_id;
        if ($pelangganId !== '') {
            $semuaAlamat = Alamat::where('pelanggan_id', $pelangganId)
                ->whereNotNull('latitude')
                ->whereNotNull('longitude')
                ->orderByDesc('is_utama')
                ->latest()
                ->get();

            $alamatPesanan = (string) $pesanan->alamat;
            $alamatCocok = $semuaAlamat->first(function ($a) use ($alamatPesanan) {
                $potong = trim((string) ($a->alamat_detail ?? ''));
                return $potong !== '' && str_contains($alamatPesanan, mb_substr($potong, 0, 25));
            }) ?? $semuaAlamat->first();

            if ($alamatCocok) {
                $tujuanLat = $alamatCocok->latitude;
                $tujuanLng = $alamatCocok->longitude;
            }
        }

        return $this->sukses([
            'status' => $pesanan->status,
            'kurir_nama' => $pesanan->kurir_nama,
            'kurir_no_hp' => $pesanan->kurir_no_hp,
            'kurir_lat' => $pesanan->kurir_lat,
            'kurir_lng' => $pesanan->kurir_lng,
            'alamat_latitude' => $tujuanLat,
            'alamat_longitude' => $tujuanLng,
            'alamat' => $pesanan->alamat,
            'foto_bukti_sampai' => $pesanan->foto_bukti_sampai
                ? url('/api/media/' . ltrim($pesanan->foto_bukti_sampai, '/'))
                : null,
            'trackings' => $trackings,
        ], 'Data tracking berhasil dimuat');
    }

    public function ruteJalan(Request $request): JsonResponse
    {
        $oLat = (float) $request->query('origin_lat');
        $oLng = (float) $request->query('origin_lng');
        $dLat = (float) $request->query('dest_lat');
        $dLng = (float) $request->query('dest_lng');

        $apiKey = (string) env('GOOGLE_MAPS_API_KEY', '');
        if ($apiKey === '') {
            return $this->gagal('GOOGLE_MAPS_API_KEY belum diisi di .env server', 503);
        }

        try {
            $res = \Illuminate\Support\Facades\Http::timeout(8)
                ->withOptions(['force_ip_resolve' => 'v4'])
                ->withHeaders([
                    'Content-Type' => 'application/json',
                    'X-Goog-Api-Key' => $apiKey,
                    'X-Goog-FieldMask' => 'routes.polyline.encodedPolyline',
                ])
                ->post('https://routes.googleapis.com/directions/v2:computeRoutes', [
                    'origin' => ['location' => ['latLng' => ['latitude' => $oLat, 'longitude' => $oLng]]],
                    'destination' => ['location' => ['latLng' => ['latitude' => $dLat, 'longitude' => $dLng]]],
                    'travelMode' => 'DRIVE',
                ]);

            $encoded = $res->json('routes.0.polyline.encodedPolyline');

            if (empty($encoded)) {
                $osrm = \Illuminate\Support\Facades\Http::timeout(8)
                    ->withOptions(['force_ip_resolve' => 'v4'])
                    ->get(
                        "https://router.project-osrm.org/route/v1/driving/{$oLng},{$oLat};{$dLng},{$dLat}",
                        ['overview' => 'full', 'geometries' => 'polyline'],
                    );
                $encoded = $osrm->json('routes.0.geometry');
            }

            return $this->sukses([
                'encoded_polyline' => $encoded,
                'google_status' => $res->status(),
            ]);
        } catch (\Throwable $e) {
            return $this->gagal('Gagal mengambil rute: ' . $e->getMessage(), 502);
        }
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
