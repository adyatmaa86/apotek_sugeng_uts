<?php

namespace App\Http\Controllers\Api;

use App\Models\Keranjang;
use App\Models\Kurir;
use App\Models\User;
use Firebase\JWT\ExpiredException;
use Firebase\JWT\JWK;
use Firebase\JWT\JWT;
use Illuminate\Database\QueryException;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Storage;
use Illuminate\Validation\Rules\Password;
use Throwable;

class AuthController extends BaseApiController
{
    /**
     * POST /api/auth/register
     * Daftar akun pembeli baru (email + password).
     */
    public function register(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'name' => 'required|string|max:255',
            'email' => 'required|email|max:255|unique:users,email',
            'password' => ['required', 'confirmed', Password::min(8)],
            'no_hp' => 'nullable|string|max:30',
            'role' => 'nullable|in:pelanggan,kurir',
        ], [
            'name.required' => 'Nama wajib diisi',
            'email.required' => 'Email wajib diisi',
            'email.email' => 'Format email tidak valid',
            'email.unique' => 'Email sudah terdaftar',
            'password.required' => 'Password wajib diisi',
            'password.confirmed' => 'Konfirmasi password tidak cocok',
            'password.min' => 'Password minimal 8 karakter',
        ]);

        $user = User::create([
            'name' => $validated['name'],
            'email' => $validated['email'],
            'password' => $validated['password'], // otomatis ter-hash via cast
            'no_hp' => $validated['no_hp'] ?? null,
            'role' => $validated['role'] ?? 'pelanggan',
        ]);

        if ($user->role === 'kurir') {
            Kurir::firstOrCreate(['nama' => $user->name]);
        }

        return $this->sukses($this->bentukSesi($user, 'register', $request), 'Pendaftaran berhasil', 201);
    }

    /**
     * POST /api/auth/login
     * Login pembeli dengan email + password.
     */
    public function login(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'email' => 'required|email',
            'password' => 'required|string',
        ], [
            'email.required' => 'Email wajib diisi',
            'password.required' => 'Password wajib diisi',
        ]);

        $user = User::where('email', $validated['email'])->first();

        if (! $user || ! password_verify($validated['password'], (string) $user->password)) {
            return $this->gagal('Email atau password salah', 401);
        }

        return $this->sukses($this->bentukSesi($user, 'login', $request), 'Login berhasil');
    }

    /**
     * POST /api/auth/google
     * Login / daftar otomatis lewat Google Sign-In.
     * Klien mengirim id_token dari Google; server memverifikasinya
     * langsung ke Google (JWKS) sehingga tidak bisa dipalsukan klien.
     */
    public function google(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'id_token' => 'required|string',
            'role' => 'nullable|in:pelanggan,kurir',
        ], [
            'id_token.required' => 'ID token Google wajib dikirim',
        ]);

        $requestedRole = $validated['role'] ?? 'pelanggan';

        $clientId = (string) config('services.google.client_id');

        if ($clientId === '') {
            return $this->gagal(
                'Server belum mengonfigurasi GOOGLE_CLIENT_ID. Isi di .env server terlebih dahulu.',
                503,
            );
        }

        try {
            $payload = $this->verifikasiGoogleIdToken($validated['id_token'], $clientId);
        } catch (ExpiredException) {
            return $this->gagal('Sesi Google sudah kedaluwarsa, silakan coba lagi', 401);
        } catch (Throwable $e) {
            Log::warning('Verifikasi Google ID token gagal: ' . $e->getMessage());

            return $this->gagal('Token Google tidak valid', 401);
        }

        $sub = (string) ($payload['sub'] ?? '');

        if ($sub === '') {
            return $this->gagal('Token Google tidak memiliki identitas sub', 401);
        }

        $email = isset($payload['email']) ? (string) $payload['email'] : '';
        $emailVerified = ($payload['email_verified'] ?? false) === true;

        $user = User::where('google_id', $sub)->first();
        if ($user !== null && empty($user->foto) && ! empty($payload['picture'])) {
            $user->foto = (string) $payload['picture'];
            $user->save();
        }

        // Belum pernah login Google: cocokkan berdasarkan email terverifikasi
        // lalu TAUTKAN ke akun yang sudah ada, bukan membuat akun baru
        // (insert baru pada email unique akan gagal 500).
        if ($user === null && $email !== '') {
            if (! $emailVerified) {
                return $this->gagal('Email Google belum terverifikasi', 401);
            }

            $user = User::where('email', $email)->first();

            if ($user !== null) {
                $user->google_id = $sub;
                if (empty($user->foto) && ! empty($payload['picture'])) {
                    $user->foto = (string) $payload['picture'];
                }
                $user->save();
            }
        }

        if ($user === null) {
            if ($email === '') {
                return $this->gagal('Akun Google tidak menyediakan alamat email', 401);
            }

            try {
                $user = User::create([
                    'name' => $payload['name'] ?? 'Pengguna Google',
                    'email' => $email,
                    'google_id' => $sub,
                    'role' => $requestedRole,
                    'foto' => ! empty($payload['picture']) ? (string) $payload['picture'] : null,
                    'email_verified_at' => $emailVerified ? now() : null,
                ]);
            } catch (QueryException) {
                return $this->gagal('Email sudah terdaftar dengan metode lain. Silakan gunakan email & password.', 409);
            }

            if ($user->role === 'kurir') {
                Kurir::firstOrCreate(['nama' => $user->name]);
            }
        }

        return $this->sukses($this->bentukSesi($user, 'google', $request), 'Login Google berhasil');
    }

    /**
     * GET /api/auth/me — profil pengguna yang sedang login.
     */
    public function me(Request $request): JsonResponse
    {
        return $this->sukses($request->user(), 'Profil berhasil diambil');
    }

    /**
     * POST /api/auth/logout — cabut token yang sedang dipakai.
     */
    public function logout(Request $request): JsonResponse
    {
        $user = $request->user();
        $user->currentAccessToken()?->delete();

        // Keranjang TIDAK dihapus saat logout: isi keranjang akun tetap
        // tersimpan di pelanggan_id "user_{id}", dan barang yang ditambahkan
        // tamu tersimpan di pelanggan_id UTS. Saat login berikutnya,
        // gabungkanKeranjang() menggabungkan keduanya.

        return $this->sukses(null, 'Logout berhasil');
    }

    /**
     * POST /api/auth/profil — perbarui profil pengguna yang sedang login.
     * Mendukung unggah foto profil (multipart/form-data, field "foto").
     */
    public function updateProfil(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'foto' => 'nullable|image|mimes:jpg,jpeg,png,webp|max:4096',
            'no_hp' => 'nullable|string|max:30',
        ], [
            'foto.image' => 'Berkas yang diunggah harus berupa gambar',
            'foto.mimes' => 'Format foto harus jpg, jpeg, png, atau webp',
            'foto.max' => 'Ukuran foto maksimal 4 MB',
        ]);

        $user = $request->user();
        if ($request->filled('no_hp')) {
            $user->no_hp = $validated['no_hp'];
            $user->save();
        }

        $disk = config('filesystems.default');
        if ($request->boolean('hapus_foto')) {
            if ($user->foto && ! str_starts_with($user->foto, 'http') && Storage::disk($disk)->exists($user->foto)) {
                Storage::disk($disk)->delete($user->foto);
            }
            $user->foto = null;
            $user->save();
        } elseif ($request->hasFile('foto')) {
            // Hapus foto lama agar storage tidak menumpuk.
            if ($user->foto && ! str_starts_with($user->foto, 'http') && Storage::disk($disk)->exists($user->foto)) {
                Storage::disk($disk)->delete($user->foto);
            }

            $user->foto = $request->file('foto')->store('profil', $disk);
            $user->save();
        }

        $user->refresh();

        return $this->sukses($user, 'Profil berhasil diperbarui');
    }

    /**
     * POST /api/auth/fcm-token — simpan token Firebase Cloud Messaging perangkat user.
     */
    public function simpanFcmToken(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'fcm_token' => 'required|string',
        ]);

        $user = $request->user();
        $user->fcm_token = $validated['fcm_token'];
        $user->save();

        return $this->sukses(null, 'FCM token berhasil disimpan');
    }

    /**
     * Bentuk payload sesi: token Sanctum + data user.
     * Sebelum sesi dibentuk, keranjang mode tamu dipindahkan ke akun
     * sehingga barang yang ditambahkan sebelum login tidak hilang.
     */
    protected function bentukSesi(User $user, string $perangkat, ?Request $request = null): array
    {
        if ($request !== null) {
            $tamuId = $this->pelangganId($request);
            $this->gabungkanKeranjang($tamuId, 'user_' . $user->id);
        }

        $user->refresh();

        $now = time();
        $payload = [
            'iss' => config('app.url'),
            'sub' => $user->id,
            'email' => $user->email,
            'is_admin' => (bool) ($user->is_admin ?? false),
            'iat' => $now,
            'exp' => $now + (60 * 60 * 24 * 7),
        ];

        $jwt = JWT::encode($payload, (string) config('app.key'), 'HS256');

        return [
            'token' => $jwt,
            'token_type' => 'Bearer',
            'user' => $user,
        ];
    }

    /**
     * Pindahkan isi keranjang dari satu pelanggan_id ke pelanggan_id lain.
     * Bila produk yang sama sudah ada di keranjang tujuan, jumlahnya digabung.
     */
    protected function gabungkanKeranjang(string $dariId, string $keId): void
    {
        if ($dariId === $keId) {
            return;
        }

        $items = Keranjang::where('pelanggan_id', $dariId)->get();

        foreach ($items as $item) {
            $tujuan = Keranjang::where('pelanggan_id', $keId)
                ->where('produk_id', $item->produk_id)
                ->first();

            if ($tujuan) {
                $tujuan->jumlah += $item->jumlah;
                $tujuan->save();
                $item->delete();
            } else {
                $item->pelanggan_id = $keId;
                $item->save();
            }
        }
    }

    /**
     * Verifikasi id_token Google secara server-to-server:
     * 1. Ambil kunci publik resmi Google (JWKS), di-cache 1 jam.
     * 2. Decode + verifikasi tanda tangan, iss, aud, dan exp.
     */
    protected function verifikasiGoogleIdToken(string $idToken, string $clientId): array
    {
        $jwks = Cache::remember('google_jwks', 3600, function () {
            $res = Http::timeout(10)->get('https://www.googleapis.com/oauth2/v3/certs');

            if (! $res->successful()) {
                throw new \RuntimeException('Gagal mengambil kunci publik Google (JWKS)');
            }

            return $res->json();
        });

        $payload = JWT::decode($idToken, JWK::parseKeySet($jwks));

        if (($payload->iss ?? '') !== 'accounts.google.com' && ($payload->iss ?? '') !== 'https://accounts.google.com') {
            throw new \RuntimeException('Issuer tidak dikenal');
        }

        if (! in_array($clientId, (array) ($payload->aud ?? []), true)) {
            throw new \RuntimeException('Audience tidak cocok dengan GOOGLE_CLIENT_ID');
        }

        return (array) $payload;
    }
}
