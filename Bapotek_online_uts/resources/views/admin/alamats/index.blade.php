@extends('admin.layout')

@section('title', 'Kelola Alamat User')
@section('page_heading', 'Kelola Alamat Pengiriman User')

@section('content')
<div class="card">
    <div style="display: flex; justify-content: flex-end; margin-bottom: 14px;">
        <form method="POST" action="{{ route('admin.alamats.clearAll') }}" class="form-confirm" data-confirm-title="Hapus Semua Alamat?" data-confirm-text="Semua alamat user akan dihapus permanen." data-confirm-btn="Ya, Hapus Semua!">
            @csrf
            @method('DELETE')
            <button type="submit" class="btn" style="background: #dc2626; color: white;">Hapus Semua Alamat</button>
        </form>
    </div>

    <div class="table-responsive">
        <table class="data-table">
            <thead>
                <tr>
                    <th>ID</th>
                    <th>Pelanggan ID</th>
                    <th>Penerima & No. HP</th>
                    <th>Alamat Lengkap</th>
                    <th>Wilayah</th>
                    <th>Status</th>
                    <th>Aksi</th>
                </tr>
            </thead>
            <tbody>
                @forelse($alamats as $a)
                <tr>
                    <td>#{{ $a->id }}</td>
                    <td><small>{{ $a->pelanggan_id }}</small></td>
                    <td>
                        <div style="font-weight: 600;">{{ $a->nama_penerima }}</div>
                        <small style="color: #64748b;">{{ $a->no_hp }}</small>
                    </td>
                    <td>{{ $a->alamat_detail }}</td>
                    <td>
                        <small>
                            {{ $a->kecamatan['name'] ?? '-' }},
                            {{ $a->kota['name'] ?? '-' }},
                            {{ $a->provinsi['name'] ?? '-' }}
                            {{ $a->kode_pos ? "({$a->kode_pos})" : '' }}
                        </small>
                    </td>
                    <td>
                        @if($a->is_utama)
                            <span class="badge badge-teal">UTAMA</span>
                        @else
                            <small style="color: #94a3b8;">Sekunder</small>
                        @endif
                    </td>
                    <td>
                        <form method="POST" action="{{ route('admin.alamats.destroy', $a->id) }}" class="form-confirm" data-confirm-title="Hapus Alamat?" data-confirm-text="Alamat ini akan dihapus permanen." data-confirm-btn="Ya, Hapus!">
                            @csrf
                            @method('DELETE')
                            <button type="submit" class="btn" style="background: #fee2e2; color: #dc2626; padding: 6px 10px; font-size: 0.8rem;">Hapus</button>
                        </form>
                    </td>
                </tr>
                @empty
                <tr>
                    <td colspan="7" style="text-align: center; color: #64748b; padding: 24px;">
                        Belum ada alamat user tersimpan.
                    </td>
                </tr>
                @endforelse
            </tbody>
        </table>
    </div>
    <div style="margin-top: 12px;">
        {{ $alamats->links() }}
    </div>
</div>
@endsection
