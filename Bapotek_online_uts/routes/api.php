<?php

use App\Http\Controllers\Api\AlamatController;
use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\ConfigController;
use App\Http\Controllers\Api\KeranjangController;
use App\Http\Controllers\Api\KurirAppController;
use App\Http\Controllers\Api\KurirController;
use App\Http\Controllers\Api\MediaController;
use App\Http\Controllers\Api\PesananController;
use App\Http\Controllers\Api\ProdukController;
use App\Http\Controllers\Api\UlasanController;
use Illuminate\Support\Facades\Route;

/*
|--------------------------------------------------------------------------
| API Routes - Toko Online Apotek & Alat Kesehatan
|--------------------------------------------------------------------------
| Seluruh kontrak API sesuai PRD Bagian 7.1 (14 Endpoint Wajib)
| Ditambah fitur Xendit & RajaOngkir
*/


Route::get('/config', [ConfigController::class, 'index']);

// Proxy gambar publik (produk & profil) dari R2 lewat domain sendiri.
Route::get('/media/{path}', [MediaController::class, 'show'])->where('path', '.+');

Route::post('/auth/register', [AuthController::class, 'register'])
    ->middleware('throttle:api-auth');
Route::post('/auth/login', [AuthController::class, 'login'])
    ->middleware('throttle:api-auth');
Route::post('/auth/google', [AuthController::class, 'google'])
    ->middleware('throttle:api-auth');
Route::middleware('auth.jwt')->group(function () {
    Route::get('/auth/me', [AuthController::class, 'me']);
    Route::post('/auth/profil', [AuthController::class, 'updateProfil']);
    Route::post('/auth/fcm-token', [AuthController::class, 'simpanFcmToken']);
    Route::post('/auth/logout', [AuthController::class, 'logout']);
});

// --- 1. ENDPOINT PRODUK (CRUD) ---
// Pembacaan terbuka untuk katalog; penulisan hanya admin (token Sanctum is_admin).
Route::get('/produk', [ProdukController::class, 'index']);
Route::get('/produk/{id}', [ProdukController::class, 'show']);
Route::middleware(['auth.jwt', 'admin.api'])->group(function () {
    Route::post('/produk', [ProdukController::class, 'store']);
    Route::put('/produk/{id}', [ProdukController::class, 'update']);
    Route::delete('/produk/{id}', [ProdukController::class, 'destroy']);
});

// --- 2. ENDPOINT KERANJANG ---
Route::get('/keranjang', [KeranjangController::class, 'index']);
Route::post('/keranjang', [KeranjangController::class, 'store']);
Route::put('/keranjang/{id}', [KeranjangController::class, 'update']);
Route::delete('/keranjang/{id}', [KeranjangController::class, 'destroy']);

// --- 3. ENDPOINT KURIR & TARIF WILAYAH ---
// GET /api/kurir
Route::get('/kurir', [KurirController::class, 'index']);

// --- 4. ENDPOINT CHECKOUT & PESANAN ---
Route::post('/checkout', [PesananController::class, 'checkout']);
Route::get('/pesanan', [PesananController::class, 'index']);
Route::get('/pesanan/{id}', [PesananController::class, 'show']);
Route::patch('/pesanan/{id}/status', [PesananController::class, 'updateStatus']);
Route::get('/pesanan/{id}/xendit/status', [PesananController::class, 'checkXenditStatus']);
Route::get('/pesanan/{id}/tracking', [KurirAppController::class, 'trackingPelanggan']);
Route::get('/produk/{id}/ulasan', [UlasanController::class, 'indexByProduk']);
Route::middleware('auth.jwt')->post('/pesanan/{id}/ulasan', [UlasanController::class, 'store']);

// --- APLIKASI KURIR ---
Route::middleware('auth.jwt')->prefix('kurir-app')->group(function () {
    Route::get('/pesanan', [KurirAppController::class, 'index']);
    Route::post('/pesanan/{id}/terima', [KurirAppController::class, 'terima']);
    Route::post('/pesanan/{id}/tracking', [KurirAppController::class, 'updateTracking']);
    Route::post('/pesanan/{id}/selesai', [KurirAppController::class, 'selesai']);
});

// --- ALAMAT PENGIRIMAN (PER USER) ---
Route::get('/alamat', [AlamatController::class, 'index']);
Route::post('/alamat', [AlamatController::class, 'store']);
Route::put('/alamat/{id}', [AlamatController::class, 'update']);
Route::delete('/alamat/{id}', [AlamatController::class, 'destroy']);

// --- 5. ENDPOINT TAMBAHAN: RAJAONGKIR & XENDIT ---
Route::get('/rajaongkir/kota', [PesananController::class, 'getRajaongkirCities']);
Route::post('/rajaongkir/ongkir', [PesananController::class, 'checkRajaongkirCost']);
Route::get('/rajaongkir/provinsi', [PesananController::class, 'getRajaongkirProvinces']);
Route::get('/rajaongkir/kota-by-provinsi/{provinsi_id}', [PesananController::class, 'getRajaongkirCitiesByProvince']);
Route::get('/rajaongkir/kecamatan/{kota_id}', [PesananController::class, 'getRajaongkirDistrictsByCity']);
Route::get('/rajaongkir/desa/{kecamatan_id}', [PesananController::class, 'getRajaongkirVillagesByDistrict']);
Route::post('/xendit/callback', [PesananController::class, 'xenditCallback']);
Route::post('/chat/simpan', [\App\Http\Controllers\Admin\AdminChatController::class, 'storeApi']);
Route::get('/chat/riwayat', [\App\Http\Controllers\Admin\AdminChatController::class, 'historyApi']);
Route::get('/rute-jalan', [\App\Http\Controllers\Api\KurirAppController::class, 'ruteJalan']);

Route::middleware('auth.jwt')->group(function () {
    Route::get('/spay/saldo', [\App\Http\Controllers\Api\SpayController::class, 'saldo']);
    Route::post('/spay/topup', [\App\Http\Controllers\Api\SpayController::class, 'topup']);
    Route::post('/pesanan/{id}/refund', [\App\Http\Controllers\Api\RefundController::class, 'store']);
});
