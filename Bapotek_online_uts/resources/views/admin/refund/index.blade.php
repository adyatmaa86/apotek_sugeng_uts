@extends('admin.layout')

@section('title', 'Refund & Pengembalian')
@section('page_heading', 'Pengajuan Refund & Pengembalian Barang')

@section('content')
@php
    $pendingRefunds = $daftarRefund->where('status', 'PENDING');
@endphp

@if($pendingRefunds->isNotEmpty())
<div class="card" style="margin-bottom: 16px; border: 1px solid #fcd34d; background: #fffbeb;">
    <div style="display: flex; justify-content: space-between; align-items: center; margin-bottom: 10px;">
        <strong style="color: #92400e; font-size: 0.98rem;">⚠️ Pengajuan Refund Menunggu Persetujuan ({{ $pendingRefunds->count() }})</strong>
    </div>
    <div style="display: flex; flex-direction: column; gap: 10px;">
        @foreach($pendingRefunds as $pr)
        <div style="display: flex; justify-content: space-between; align-items: center; gap: 12px; padding: 12px; background: #fff; border-radius: 10px; border: 1px solid #fde68a;">
            <div>
                <div style="font-weight: 700; font-size: 0.92rem;">
                    #{{ $pr->pesanan->nomor_pesanan ?? $pr->pesanan_id }} — {{ $pr->user->name ?? '-' }} ({{ $pr->metode_pembayaran }})
                </div>
                <div style="font-size: 0.84rem; color: #475569; margin-top: 2px;">
                    Nominal: <strong>Rp {{ number_format($pr->nominal, 0, ',', '.') }}</strong> · Alasan: {{ $pr->alasan }}
                </div>
            </div>
            <div class="table-actions">
                <form action="{{ route('admin.refund.approve', $pr->id) }}" method="POST" class="form-confirm"
                      data-confirm-title="Setujui Refund?"
                      data-confirm-text="Dana Rp {{ number_format($pr->nominal, 0, ',', '.') }} akan masuk ke saldo S Pay & stok dikembalikan."
                      data-confirm-btn="Ya, Setujui!">
                    @csrf
                    <button type="submit" class="btn btn-primary btn-sm">Disetujui</button>
                </form>
                <form action="{{ route('admin.refund.reject', $pr->id) }}" method="POST" class="form-confirm"
                      data-confirm-title="Tolak Refund?"
                      data-confirm-text="Pengajuan refund ini akan ditolak."
                      data-confirm-btn="Ya, Tolak!">
                    @csrf
                    <button type="submit" class="btn btn-danger btn-sm">Ditolak</button>
                </form>
            </div>
        </div>
        @endforeach
    </div>
</div>
@endif

<div class="card">
    <div class="card-toolbar">
        <p style="margin: 0; color: #64748b; font-size: 0.9rem;">
            Non-COD otomatis masuk ke saldo S Pay. Khusus <strong>COD</strong> memerlukan persetujuan Admin sebelum dana masuk ke S Pay.
        </p>
        @if($daftarRefund->isNotEmpty())
        <form action="{{ route('admin.refund.destroyAll') }}" method="POST" class="form-confirm"
              data-confirm-title="Hapus Semua Refund?"
              data-confirm-text="Seluruh riwayat pengajuan refund akan dihapus permanen."
              data-confirm-btn="Ya, Hapus Semua!">
            @csrf
            @method('DELETE')
            <button type="submit" class="btn btn-danger">Hapus Semua</button>
        </form>
        @endif
    </div>

    <div class="table-responsive">
        <table class="data-table">
            <thead>
                <tr>
                    <th>Pesanan</th>
                    <th>Pelanggan</th>
                    <th>Metode</th>
                    <th>Nominal</th>
                    <th>Alasan</th>
                    <th>Status</th>
                    <th>Aksi</th>
                </tr>
            </thead>
            <tbody>
                @forelse($daftarRefund as $r)
                <tr>
                    <td style="font-weight: 700;">#{{ $r->pesanan->nomor_pesanan ?? $r->pesanan_id }}</td>
                    <td>{{ $r->user->name ?? '-' }}</td>
                    <td><span class="badge badge-teal">{{ $r->metode_pembayaran }}</span></td>
                    <td style="font-weight: 700;">Rp {{ number_format($r->nominal, 0, ',', '.') }}</td>
                    <td style="max-width: 240px;">{{ $r->alasan }}</td>
                    <td>
                        @if($r->status === 'APPROVED')
                            <span class="badge" style="background:#dcfce7;color:#16a34a;">DISETUJUI</span>
                        @elseif($r->status === 'REJECTED')
                            <span class="badge" style="background:#fee2e2;color:#dc2626;">DITOLAK</span>
                        @else
                            <span class="badge" style="background:#fef3c7;color:#d97706;">MENUNGGU</span>
                        @endif
                    </td>
                    <td>
                        @if($r->status === 'PENDING')
                        <div class="table-actions">
                            <form action="{{ route('admin.refund.approve', $r->id) }}" method="POST" class="form-confirm"
                                  data-confirm-title="Setujui Refund?"
                                  data-confirm-text="Dana Rp {{ number_format($r->nominal, 0, ',', '.') }} akan langsung masuk ke saldo S Pay pelanggan."
                                  data-confirm-btn="Ya, Setujui!">
                                @csrf
                                <button type="submit" class="btn btn-primary btn-sm">Setujui</button>
                            </form>
                            <form action="{{ route('admin.refund.reject', $r->id) }}" method="POST" class="form-confirm"
                                  data-confirm-title="Tolak Refund?"
                                  data-confirm-text="Pengajuan refund ini akan ditolak."
                                  data-confirm-btn="Ya, Tolak!">
                                @csrf
                                <button type="submit" class="btn btn-danger btn-sm">Tolak</button>
                            </form>
                        </div>
                        @else
                        <span style="color:#94a3b8;font-size:0.82rem;">Selesai</span>
                        @endif
                    </td>
                </tr>
                @empty
                <tr>
                    <td colspan="7" style="text-align: center; color: #94a3b8; padding: 24px;">Belum ada pengajuan refund.</td>
                </tr>
                @endforelse
            </tbody>
        </table>
    </div>
</div>
@endsection
