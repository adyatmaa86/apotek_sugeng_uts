<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\PaymentLog;
use Illuminate\Http\RedirectResponse;
use Illuminate\View\View;

class AdminPaymentLogController extends Controller
{
    public function index(): View
    {
        $logs = PaymentLog::latest()->paginate(20);
        return view('admin.payment_logs.index', compact('logs'));
    }

    public function clearAll(): RedirectResponse
    {
        PaymentLog::query()->delete();
        return redirect()->route('admin.payment-logs.index')
            ->with('sukses', 'Semua log pembayaran berhasil dihapus.');
    }
}
