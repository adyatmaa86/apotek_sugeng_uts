<?php

namespace App\Http\Controllers\Api;

use App\Models\SpayTransaction;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Str;

class SpayController extends BaseApiController
{
    public function saldo(Request $request): JsonResponse
    {
        $user = $request->user();
        $riwayat = SpayTransaction::where('user_id', $user->id)
            ->latest()
            ->take(20)
            ->get();

        return $this->sukses([
            'saldo_spay' => (int) ($user->saldo_spay ?? 0),
            'riwayat' => $riwayat,
        ]);
    }

    public function topup(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'nominal' => 'required|integer|min:10000|max:10000000',
            'metode' => 'required|in:BRI,BCA,MANDIRI,QRIS',
        ], [
            'nominal.min' => 'Minimal isi saldo Rp10.000',
            'metode.in' => 'Metode harus BRI, BCA, MANDIRI, atau QRIS',
        ]);

        $secretKey = (string) config('services.xendit.secret_key', env('XENDIT_SECRET_KEY', ''));
        if ($secretKey === '') {
            return $this->gagal('XENDIT_SECRET_KEY belum dikonfigurasi di server.', 503);
        }

        $user = $request->user();
        $nominal = (int) $validated['nominal'];
        $metode = $validated['metode'];
        $externalId = 'SPAY-' . now()->format('YmdHis') . '-' . strtoupper(Str::random(4));

        try {
            if ($metode === 'QRIS') {
                $res = Http::withBasicAuth($secretKey, '')
                    ->withOptions(['force_ip_resolve' => 'v4'])
                    ->timeout(15)
                    ->post('https://api.xendit.co/qr_codes', [
                        'external_id' => $externalId,
                        'type' => 'DYNAMIC',
                        'callback_url' => url('/api/xendit/callback'),
                        'amount' => $nominal,
                    ]);

                if ($res->failed()) {
                    return $this->gagal('Gagal membuat QRIS Xendit: ' . ($res->json('message') ?? $res->body()), 502);
                }

                $paymentCode = (string) $res->json('qr_string', '');
                $xenditId = (string) $res->json('id', '');
            } else {
                $res = Http::withBasicAuth($secretKey, '')
                    ->withOptions(['force_ip_resolve' => 'v4'])
                    ->timeout(15)
                    ->post('https://api.xendit.co/callback_virtual_accounts', [
                        'external_id' => $externalId,
                        'bank_code' => $metode,
                        'name' => $user->name ?: 'Pelanggan Apotek Sugeng',
                        'is_closed' => true,
                        'expected_amount' => $nominal,
                        'is_single_use' => true,
                    ]);

                if ($res->failed()) {
                    return $this->gagal('Gagal membuat Virtual Account Xendit: ' . ($res->json('message') ?? $res->body()), 502);
                }

                $paymentCode = (string) $res->json('account_number', '');
                $xenditId = (string) $res->json('id', '');
            }

            $trx = SpayTransaction::create([
                'user_id' => $user->id,
                'external_id' => $externalId,
                'nominal' => $nominal,
                'metode' => $metode,
                'status' => 'PENDING',
                'payment_code' => $paymentCode,
                'xendit_id' => $xenditId,
            ]);

            return $this->sukses($trx, 'Instruksi pembayaran S Pay berhasil dibuat', 201);
        } catch (\Throwable $e) {
            return $this->gagal('Gagal menghubungi Xendit: ' . $e->getMessage(), 502);
        }
    }
}
