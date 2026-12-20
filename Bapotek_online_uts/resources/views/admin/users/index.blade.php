@extends('admin.layout')

@section('title', 'Kelola User')
@section('page_heading', 'Kelola User (Pelanggan & Kurir)')

@section('content')
<div class="card">
    <div style="display: flex; justify-content: flex-end; margin-bottom: 14px;">
        <form method="POST" action="{{ route('admin.users.clearAll') }}" class="form-confirm" data-confirm-title="Hapus Semua User?" data-confirm-text="Semua user non-admin beserta fotonya akan dihapus permanen." data-confirm-btn="Ya, Hapus Semua!">
            @csrf
            @method('DELETE')
            <button type="submit" class="btn" style="background: #dc2626; color: white;">Hapus Semua User</button>
        </form>
    </div>

    <div class="table-responsive">
        <table class="data-table">
            <thead>
                <tr>
                    <th>ID</th>
                    <th>Nama</th>
                    <th>Email</th>
                    <th>No. HP</th>
                    <th>Role</th>
                    <th>Terdaftar</th>
                    <th>Aksi</th>
                </tr>
            </thead>
            <tbody>
                @forelse($users as $u)
                <tr>
                    <td>#{{ $u->id }}</td>
                    <td style="font-weight: 600;">{{ $u->name }}</td>
                    <td>{{ $u->email }}</td>
                    <td>{{ $u->no_hp ?: '-' }}</td>
                    <td><span class="badge badge-teal">{{ strtoupper($u->role ?? 'pelanggan') }}</span></td>
                    <td><small>{{ $u->created_at?->format('d M Y, H:i') }}</small></td>
                    <td>
                        <form method="POST" action="{{ route('admin.users.destroy', $u->id) }}" class="form-confirm" data-confirm-title="Hapus User?" data-confirm-text="{{ 'User ' . $u->name . ' akan dihapus permanen.' }}" data-confirm-btn="Ya, Hapus!">
                            @csrf
                            @method('DELETE')
                            <button type="submit" class="btn" style="background: #fee2e2; color: #dc2626; padding: 6px 10px; font-size: 0.8rem;">Hapus</button>
                        </form>
                    </td>
                </tr>
                @empty
                <tr>
                    <td colspan="7" style="text-align: center; color: #64748b; padding: 24px;">
                        Belum ada user terdaftar.
                    </td>
                </tr>
                @endforelse
            </tbody>
        </table>
    </div>
    <div style="margin-top: 12px;">
        {{ $users->links() }}
    </div>
</div>
@endsection
