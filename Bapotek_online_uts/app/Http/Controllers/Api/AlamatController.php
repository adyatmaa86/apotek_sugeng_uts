<?php

namespace App\Http\Controllers\Api;

use App\Models\Alamat;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Validator;

class AlamatController extends BaseApiController
{
    public function index(Request $request): JsonResponse
    {
        $userId = $this->pelangganId($request);
        $list = Alamat::where('pelanggan_id', $userId)
            ->orderByDesc('is_utama')
            ->orderByDesc('updated_at')
            ->get();

        return $this->sukses($list, 'Daftar alamat berhasil dimuat');
    }

    public function store(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'nama_penerima' => 'required|string|max:255',
            'no_hp' => 'required|string|max:30',
            'alamat_detail' => 'required|string|max:1000',
            'kode_pos' => 'nullable|string|max:20',
            'provinsi' => 'nullable|array',
            'kota' => 'nullable|array',
            'kecamatan' => 'nullable|array',
            'desa' => 'nullable|array',
            'latitude' => 'nullable|numeric',
            'longitude' => 'nullable|numeric',
            'is_utama' => 'nullable|boolean',
        ]);

        if ($validator->fails()) {
            return $this->gagal('Data alamat tidak valid', 422, $validator->errors()->toArray());
        }

        $userId = $this->pelangganId($request);
        $hasAny = Alamat::where('pelanggan_id', $userId)->exists();
        $isUtama = !$hasAny || (bool) $request->input('is_utama', false);

        if ($isUtama) {
            Alamat::where('pelanggan_id', $userId)->update(['is_utama' => false]);
        }

        $alamat = Alamat::create([
            'pelanggan_id' => $userId,
            'nama_penerima' => $request->input('nama_penerima'),
            'no_hp' => $request->input('no_hp'),
            'alamat_detail' => $request->input('alamat_detail'),
            'kode_pos' => $request->input('kode_pos', ''),
            'provinsi' => $request->input('provinsi'),
            'kota' => $request->input('kota'),
            'kecamatan' => $request->input('kecamatan'),
            'desa' => $request->input('desa'),
            'latitude' => $request->input('latitude'),
            'longitude' => $request->input('longitude'),
            'is_utama' => $isUtama,
        ]);

        return $this->sukses($alamat, 'Alamat berhasil disimpan', 201);
    }

    public function update(Request $request, int $id): JsonResponse
    {
        $userId = $this->pelangganId($request);
        $alamat = Alamat::where('pelanggan_id', $userId)->find($id);

        if (!$alamat) {
            return $this->gagal('Alamat tidak ditemukan', 404);
        }

        $validator = Validator::make($request->all(), [
            'nama_penerima' => 'required|string|max:255',
            'no_hp' => 'required|string|max:30',
            'alamat_detail' => 'required|string|max:1000',
            'kode_pos' => 'nullable|string|max:20',
            'provinsi' => 'nullable|array',
            'kota' => 'nullable|array',
            'kecamatan' => 'nullable|array',
            'desa' => 'nullable|array',
            'latitude' => 'nullable|numeric',
            'longitude' => 'nullable|numeric',
            'is_utama' => 'nullable|boolean',
        ]);

        if ($validator->fails()) {
            return $this->gagal('Data alamat tidak valid', 422, $validator->errors()->toArray());
        }

        $isUtama = (bool) $request->input('is_utama', $alamat->is_utama);
        if ($isUtama) {
            Alamat::where('pelanggan_id', $userId)
                ->where('id', '!=', $id)
                ->update(['is_utama' => false]);
        }

        $alamat->update([
            'nama_penerima' => $request->input('nama_penerima'),
            'no_hp' => $request->input('no_hp'),
            'alamat_detail' => $request->input('alamat_detail'),
            'kode_pos' => $request->input('kode_pos', ''),
            'provinsi' => $request->input('provinsi'),
            'kota' => $request->input('kota'),
            'kecamatan' => $request->input('kecamatan'),
            'desa' => $request->input('desa'),
            'latitude' => $request->input('latitude'),
            'longitude' => $request->input('longitude'),
            'is_utama' => $isUtama,
        ]);

        return $this->sukses($alamat, 'Alamat berhasil diperbarui');
    }

    public function destroy(Request $request, int $id): JsonResponse
    {
        $userId = $this->pelangganId($request);
        $alamat = Alamat::where('pelanggan_id', $userId)->find($id);

        if (!$alamat) {
            return $this->gagal('Alamat tidak ditemukan', 404);
        }

        $wasUtama = $alamat->is_utama;
        $alamat->delete();

        if ($wasUtama) {
            $next = Alamat::where('pelanggan_id', $userId)->latest('updated_at')->first();
            if ($next) {
                $next->update(['is_utama' => true]);
            }
        }

        return $this->sukses(null, 'Alamat berhasil dihapus');
    }
}
