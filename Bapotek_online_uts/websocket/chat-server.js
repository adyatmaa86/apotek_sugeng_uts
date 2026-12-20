/**
 * Server WebSocket Chat Real-Time untuk Apotek Sugeng & Kurir Sugeng.
 *
 * Cara menjalankan di VPS / lokal:
 *   npm install ws
 *   node websocket/chat-server.js
 *
 * Port default: 8081 (ubah lewat env WS_PORT).
 * Format pesan JSON:
 *   { "type": "join", "room": "admin_1" }
 *   { "type": "message", "room": "admin_1", "sender": "user", "text": "Halo admin" }
 */
import { WebSocketServer } from 'ws';

const PORT = Number(process.env.WS_PORT || 8081);
const wss = new WebSocketServer({ port: PORT });

// Map<roomName, Set<WebSocket>>
const rooms = new Map();

function joinRoom(ws, room) {
  if (ws.room && rooms.has(ws.room)) {
    rooms.get(ws.room).delete(ws);
  }
  ws.room = room;
  if (!rooms.has(room)) {
    rooms.set(room, new Set());
  }
  rooms.get(room).add(ws);
}

function broadcast(room, payload) {
  const members = rooms.get(room);
  if (!members) return;
  const raw = JSON.stringify(payload);
  for (const client of members) {
    if (client.readyState === 1) {
      client.send(raw);
    }
  }
}

wss.on('connection', (ws) => {
  ws.on('message', (data) => {
    try {
      const msg = JSON.parse(data.toString());
      if (msg.type === 'join' && msg.room) {
        joinRoom(ws, String(msg.room));
        ws.send(JSON.stringify({ type: 'joined', room: ws.room }));
      } else if (msg.type === 'message' && msg.room && msg.text) {
        const payload = {
          type: 'message',
          room: String(msg.room),
          sender: String(msg.sender || 'user'),
          user_id: msg.user_id || null,
          text: String(msg.text),
          timestamp: new Date().toISOString(),
        };
        broadcast(payload.room, payload);

        // Simpan ke database Laravel agar muncul di Daftar Percakapan Admin
        const apiUrl = process.env.CHAT_SAVE_URL || 'http://127.0.0.1/api/chat/simpan';
        fetch(apiUrl, {
          method: 'POST',
          headers: { 'Content-Type': 'application/json', Accept: 'application/json' },
          body: JSON.stringify({
            room: payload.room,
            sender: payload.sender,
            user_id: payload.user_id,
            message: payload.text,
          }),
        }).catch(() => {});
      }
    } catch (_) {
      ws.send(JSON.stringify({ type: 'error', message: 'Format JSON tidak valid' }));
    }
  });

  ws.on('close', () => {
    if (ws.room && rooms.has(ws.room)) {
      rooms.get(ws.room).delete(ws);
      if (rooms.get(ws.room).size === 0) {
        rooms.delete(ws.room);
      }
    }
  });
});

console.log(`WebSocket Chat Server Apotek Sugeng berjalan di ws://0.0.0.0:${PORT}`);
