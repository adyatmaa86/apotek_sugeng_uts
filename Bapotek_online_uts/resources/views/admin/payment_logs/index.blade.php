@extends('admin.layout')

@section('title', 'Log Notifikasi Pembayaran')
@section('page_heading', 'Log Notifikasi Pembayaran (Webhook Xendit)')

@section('content')
<div class="card">
    <div style="display: flex; justify-content: flex-end; margin-bottom: 14px;">
        <form method="POST" action="{{ route('admin.payment-logs.clearAll') }}" class="form-confirm" data-confirm-title="Hapus Semua Log?" data-confirm-text="Semua log notifikasi pembayaran akan dihapus permanen." data-confirm-btn="Ya, Hapus Semua!">
            @csrf
            @method('DELETE')
            <button type="submit" class="btn" style="background: #dc2626; color: white;">Hapus Semua Log</button>
        </form>
    </div>
    <div class="table-responsive">
        <table class="data-table">
            <thead>
                <tr>
                    <th>Waktu</th>
                    <th>No. Pesanan</th>
                    <th>External ID</th>
                    <th>Metode</th>
                    <th>Status</th>
                    <th>Payload</th>
                </tr>
            </thead>
            <tbody>
                @forelse($logs as $log)
                <tr>
                    <td><small>{{ $log->created_at->format('d M Y, H:i:s') }}</small></td>
                    <td style="font-weight: 600;">{{ $log->nomor_pesanan ?: '-' }}</td>
                    <td>{{ $log->external_id ?: '-' }}</td>
                    <td><span class="badge badge-teal">{{ strtoupper($log->metode) }}</span></td>
                    <td><span class="badge badge-info">{{ $log->status ?: '-' }}</span></td>
                    <td>
                        <details>
                            <summary style="cursor: pointer; color: #0284c7;">Lihat JSON</summary>
                            <pre style="font-size: 0.75rem; max-width: 360px; overflow-x: auto;">{{ json_encode($log->payload, JSON_PRETTY_PRINT) }}</pre>
                        </details>
                    </td>
                </tr>
                @empty
                <tr>
                    <td colspan="6" style="text-align: center; color: #64748b; padding: 24px;">
                        Belum ada log notifikasi pembayaran yang masuk.
                    </td>
                </tr>
                @endforelse
            </tbody>
        </table>
    </div>
    <div style="margin-top: 12px;">
        {{ $logs->links() }}
    </div>
</div>
@endsection
