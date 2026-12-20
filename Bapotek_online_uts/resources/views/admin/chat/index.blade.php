@extends('admin.layout')

@section('title', 'Chat Pelanggan')
@section('page_heading', 'Chat Real-Time Pelanggan (Pusher)')

@section('content')
<div style="display: grid; grid-template-columns: 260px 1fr; gap: 16px; height: 72vh; min-height: 480px;">
    {{-- Sidebar Daftar Room Pelanggan --}}
    <div class="card" style="display: flex; flex-direction: column; overflow: hidden; padding: 12px;">
        <strong style="font-size: 0.92rem; margin-bottom: 10px; display: block;">Daftar Percakapan</strong>
        <div id="roomList" style="flex: 1; overflow-y: auto; display: flex; flex-direction: column; gap: 6px;">
            @forelse($rooms as $r)
                <a href="{{ route('admin.chat.index', ['room' => $r['room']]) }}"
                   data-room="{{ $r['room'] }}"
                   style="padding: 10px 12px; border-radius: 10px; text-decoration: none; font-size: 0.88rem; font-weight: 600;
                          background: {{ $activeRoom === $r['room'] ? '#e0f2fe' : '#f8fafc' }};
                          color: {{ $activeRoom === $r['room'] ? '#0284c7' : '#334155' }};
                          border: 1px solid {{ $activeRoom === $r['room'] ? '#7dd3fc' : '#e2e8f0' }};">
                    {{ $r['label'] }}
                </a>
            @empty
                <div id="roomEmpty" style="font-size: 0.82rem; color: #94a3b8; text-align: center; padding: 20px 8px;">
                    Belum ada percakapan tersimpan.
                </div>
            @endforelse
        </div>
    </div>

    {{-- Area Chat Utama --}}
    <div class="card" style="display: flex; flex-direction: column; overflow: hidden; padding: 0;">
        <div class="card-toolbar" style="padding: 12px 16px; border-bottom: 1px solid #e2e8f0; margin: 0;">
            <div>
                <strong style="font-size: 0.98rem;">{{ $activeLabel }}</strong>
                <div style="font-size: 0.8rem; color: #64748b;">
                    Status Pusher: <span id="wsStatus" style="font-weight: 700; color: #d97706;">Menghubungkan...</span>
                </div>
            </div>
            <div style="display: flex; gap: 8px; align-items: center;">
                <form action="{{ route('admin.chat.finish') }}" method="POST" class="form-confirm"
                      data-confirm-title="Selesaikan Chat?"
                      data-confirm-text="Semua riwayat chat pada ruang {{ $activeLabel }} akan dihapus agar hemat storage."
                      data-confirm-btn="Ya, Selesaikan!">
                    @csrf
                    @method('DELETE')
                    <input type="hidden" name="room" value="{{ $activeRoom }}">
                    <button type="submit" class="btn btn-danger btn-sm">Selesaikan Chat</button>
                </form>
            </div>
        </div>

        <div id="chatMessages" style="flex: 1; overflow-y: auto; padding: 16px; display: flex; flex-direction: column; gap: 10px; background: #f8fafc;">
            @forelse($messages as $m)
                @php $saya = $m->sender === 'admin'; @endphp
                <div style="display: flex; justify-content: {{ $saya ? 'flex-end' : 'flex-start' }};">
                    <div style="max-width: 70%; padding: 9px 14px; border-radius: 12px; font-size: 0.92rem;
                                background: {{ $saya ? '#0284c7' : '#ffffff' }};
                                color: {{ $saya ? '#ffffff' : '#0f172a' }};
                                border: {{ $saya ? 'none' : '1px solid #e2e8f0' }};">
                        {{ $m->message }}
                    </div>
                </div>
            @empty
                <div id="emptyHint" style="text-align: center; color: #94a3b8; font-size: 0.88rem; margin: auto;">
                    Menunggu pesan masuk pada ruang <strong>{{ $activeLabel }}</strong>...
                </div>
            @endforelse
        </div>

        <form id="chatForm" style="display: flex; gap: 8px; padding: 12px; border-top: 1px solid #e2e8f0; background: #fff;">
            <input type="text" id="chatInput" class="form-control" placeholder="Tulis balasan untuk pelanggan..." autocomplete="off" style="flex: 1;">
            <button type="submit" class="btn btn-primary">Kirim</button>
        </form>
    </div>
</div>

<script src="https://js.pusher.com/8.2.0/pusher.min.js"></script>
<script>
(function () {
    const ROOM = @json($activeRoom);
    const SENDER = 'admin';
    const PUSHER_KEY = @json(env('PUSHER_APP_KEY', '2229a1fa51940476a213'));
    const PUSHER_CLUSTER = @json(env('PUSHER_APP_CLUSTER', 'ap1'));

    const statusEl = document.getElementById('wsStatus');
    const messagesEl = document.getElementById('chatMessages');
    const roomListEl = document.getElementById('roomList');
    const formEl = document.getElementById('chatForm');
    const inputEl = document.getElementById('chatInput');

    function tambahPesan(sender, text) {
        const empty = document.getElementById('emptyHint');
        if (empty) empty.remove();

        const saya = sender === SENDER;
        const wrap = document.createElement('div');
        wrap.style.display = 'flex';
        wrap.style.justifyContent = saya ? 'flex-end' : 'flex-start';

        const bubble = document.createElement('div');
        bubble.style.maxWidth = '70%';
        bubble.style.padding = '9px 14px';
        bubble.style.borderRadius = '12px';
        bubble.style.fontSize = '0.92rem';
        bubble.style.background = saya ? '#0284c7' : '#ffffff';
        bubble.style.color = saya ? '#ffffff' : '#0f172a';
        bubble.style.border = saya ? 'none' : '1px solid #e2e8f0';
        bubble.textContent = text;

        wrap.appendChild(bubble);
        messagesEl.appendChild(wrap);
        messagesEl.scrollTop = messagesEl.scrollHeight;
    }

    const pusher = new Pusher(PUSHER_KEY, { cluster: PUSHER_CLUSTER });
    pusher.connection.bind('connected', function () {
        statusEl.textContent = 'Terhubung (Real-Time)';
        statusEl.style.color = '#059669';
    });
    pusher.connection.bind('disconnected', function () {
        statusEl.textContent = 'Terputus';
        statusEl.style.color = '#dc2626';
    });

    const channel = pusher.subscribe('chat-apotek');
    channel.bind('pesan-baru', function (data) {
        if (!data.room || !String(data.room).startsWith('admin_')) {
            return;
        }
        if (data.room === ROOM) {
            tambahPesan(data.sender || 'pelanggan', data.message || '');
        } else {
            const existing = roomListEl.querySelector('[data-room="' + data.room + '"]');
            if (!existing) {
                location.reload();
                return;
            }
            // Pindahkan ke paling atas & tampilkan/tambah lencana merah pesan belum dibaca
            roomListEl.prepend(existing);
            let badge = existing.querySelector('.unread-badge');
            if (!badge) {
                badge = document.createElement('span');
                badge.className = 'unread-badge';
                badge.style.cssText = 'float:right;background:#dc2626;color:#fff;font-size:11px;font-weight:700;padding:1px 7px;border-radius:999px;';
                badge.dataset.count = '0';
                existing.appendChild(badge);
            }
            const next = Number(badge.dataset.count || '0') + 1;
            badge.dataset.count = String(next);
            badge.textContent = String(next);
        }
    });

    formEl.addEventListener('submit', function (e) {
        e.preventDefault();
        const text = inputEl.value.trim();
        if (!text) return;
        inputEl.value = '';
        fetch('/api/chat/simpan', {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json',
                Accept: 'application/json',
            },
            body: JSON.stringify({
                room: ROOM,
                sender: SENDER,
                message: text,
            }),
        });
    });

    messagesEl.scrollTop = messagesEl.scrollHeight;
})();
</script>
@endsection
