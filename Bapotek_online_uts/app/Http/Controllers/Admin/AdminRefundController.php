<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\Refund;
use App\Models\SpayTransaction;
use App\Models\User;
use App\Services\FcmService;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Illuminate\View\View;

class AdminRefundController extends Controller
{
    public function index(): View
    {
        $daftarRefund = Refund::with(['pesanan', 'user'])->latest()->get();
        return view('admin.refund.index', compact('daftarRefund'));
    }

    public function approve(Refund $refund): RedirectResponse
    {
        $berhasil = DB::transaction(function () use ($refund) {
            $lockedRefund = Refund::where('id', $refund->id)->lockForUpdate()->first();
            if (! $lockedRefund || $lockedRefund->status !== 'PENDING') {
                return false;
            }

            $lockedRefund->update(['status' => 'APPROVED']);
            User::where('id', $lockedRefund->user_id)
                ->lockForUpdate()
                ->increment('saldo_spay', $lockedRefund->nominal);

            SpayTransaction::create([
                'user_id' => $lockedRefund->user_id,
                'external_id' => 'REFUND-' . now()->format('YmdHis') . '-' . strtoupper(Str::random(4)),
                'nominal' => $lockedRefund->nominal,
                'metode' => 'REFUND_COD',
                'status' => 'PAID',
            ]);

            if ($lockedRefund->pesanan) {
                $lockedRefund->pesanan->load('details');
                foreach ($lockedRefund->pesanan->details as $detail) {
                    \App\Models\Produk::where('id', $detail->produk_id)->increment('stok', $detail->jumlah);
                }
                $lockedRefund->pesanan->update(['status' => 'dibatalkan']);
            }

            return true;
        });

        if (! $berhasil) {
            return redirect()->route('admin.refund.index')
                ->with('galat', 'Pengajuan refund ini sudah diproses.');
        }

        $refund->refresh();
        if ($refund->user) {
            FcmService::kirimKeUser(
                $refund->user,
                'Refund Disetujui',
                'Pengajuan refund Anda sebesar Rp' . number_format($refund->nominal, 0, ',', '.') . ' telah masuk ke saldo S Pay.',
            );
        }

        return redirect()->route('admin.refund.index')
            ->with('sukses', 'Refund disetujui dan dana telah masuk ke saldo S Pay pelanggan.');
    }

    public function reject(Request $request, Refund $refund): RedirectResponse
    {
        if ($refund->status !== 'PENDING') {
            return redirect()->route('admin.refund.index')
                ->with('galat', 'Pengajuan refund ini sudah diproses.');
        }

        $refund->update([
            'status' => 'REJECTED',
            'catatan_admin' => $request->input('catatan_admin', 'Ditolak oleh Admin'),
        ]);

        if ($refund->user) {
            FcmService::kirimKeUser(
                $refund->user,
                'Refund Ditolak',
                'Maaf, pengajuan refund untuk pesanan #' . ($refund->pesanan->nomor_pesanan ?? $refund->pesanan_id) . ' ditolak oleh Admin.',
            );
        }

        return redirect()->route('admin.refund.index')
            ->with('sukses', 'Pengajuan refund telah ditolak.');
    }

    public function destroyAll(): RedirectResponse
    {
        $jumlah = Refund::query()->delete();
        return redirect()->route('admin.refund.index')
            ->with('sukses', "Berhasil menghapus {$jumlah} data refund.");
    }
}
