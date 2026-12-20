<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\ChatMessage;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Http;
use Illuminate\View\View;

class AdminChatController extends Controller
{
    public function index(Request $request): View
    {
        $roomKeys = ChatMessage::selectRaw('room, MAX(updated_at) as last_at')
            ->where('room', 'like', 'admin_%')
            ->groupBy('room')
            ->orderByDesc('last_at')
            ->pluck('room')
            ->values();

        $userIds = $roomKeys
            ->map(function ($r) {
                return preg_match('/^admin_user_(\d+)$/', $r, $m) ? (int) $m[1] : null;
            })
            ->filter()
            ->unique()
            ->values();

        $userNames = $userIds->isNotEmpty()
            ? User::whereIn('id', $userIds)->pluck('name', 'id')
            : collect();

        $rooms = $roomKeys->map(function ($r) use ($userNames) {
            $label = $r;
            if (preg_match('/^admin_user_(\d+)$/', $r, $m)) {
                $uid = (int) $m[1];
                $label = $userNames[$uid] ?? "Pelanggan #{$uid}";
            }
            return [
                'room' => $r,
                'label' => $label,
            ];
        });

        $activeRoom = $request->query('room', $roomKeys->first() ?? 'admin_1');
        $activeLabel = $rooms->firstWhere('room', $activeRoom)['label'] ?? $activeRoom;

        $messages = ChatMessage::where('room', $activeRoom)
            ->orderBy('id')
            ->get();

        return view('admin.chat.index', compact('rooms', 'activeRoom', 'activeLabel', 'messages'));
    }

    public function storeApi(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'room' => 'required|string|max:100',
            'sender' => 'required|string|max:30',
            'user_id' => 'nullable|integer',
            'message' => 'required|string',
        ]);

        $msg = ChatMessage::create($validated);

        // Broadcast real-time ke semua client (Flutter & Admin lintas server2/server3) via Pusher
        $this->kirimKePusher('chat-apotek', 'pesan-baru', [
            'id' => $msg->id,
            'room' => $msg->room,
            'sender' => $msg->sender,
            'user_id' => $msg->user_id,
            'message' => $msg->message,
            'created_at' => optional($msg->created_at)->toIso8601String(),
        ]);

        return response()->json(['status' => 'ok', 'id' => $msg->id]);
    }

    private function kirimKePusher(string $channel, string $event, array $data): void
    {
        $appId = env('PUSHER_APP_ID', '2221255');
        $key = env('PUSHER_APP_KEY', '2229a1fa51940476a213');
        $secret = env('PUSHER_APP_SECRET', 'c177fed84642402e9d2f');
        $cluster = env('PUSHER_APP_CLUSTER', 'ap1');

        $payload = json_encode([
            'name' => $event,
            'channel' => $channel,
            'data' => json_encode($data),
        ]);

        $timestamp = time();
        $bodyMd5 = md5($payload);
        $path = "/apps/{$appId}/events";
        $query = "auth_key={$key}&auth_timestamp={$timestamp}&auth_version=1.0&body_md5={$bodyMd5}";
        $stringToSign = "POST\n{$path}\n{$query}";
        $signature = hash_hmac('sha256', $stringToSign, $secret);

        try {
            Http::timeout(5)
                ->withBody($payload, 'application/json')
                ->post("https://api-{$cluster}.pusher.com{$path}?{$query}&auth_signature={$signature}");
        } catch (\Throwable $e) {
            \Illuminate\Support\Facades\Log::warning('Pusher broadcast gagal: ' . $e->getMessage());
        }
    }

    public function historyApi(Request $request): JsonResponse
    {
        $room = (string) $request->query('room', '');
        if ($room === '') {
            return response()->json(['data' => []]);
        }

        $messages = ChatMessage::where('room', $room)
            ->orderBy('id')
            ->get(['id', 'room', 'sender', 'message', 'created_at']);

        return response()->json(['data' => $messages]);
    }

    public function finish(Request $request): RedirectResponse
    {
        $room = (string) $request->input('room', '');
        if ($room !== '') {
            ChatMessage::where('room', $room)->delete();
            $this->kirimKePusher('chat-apotek', 'chat-selesai', [
                'room' => $room,
            ]);
        }

        return redirect()->route('admin.chat.index')
            ->with('sukses', "Chat pada ruang {$room} berhasil diselesaikan & dibersihkan.");
    }
}
