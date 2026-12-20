/**
 * Server gRPC Streaming Lokasi Kurir untuk Apotek Sugeng & Kurir Sugeng.
 *
 * Cara menjalankan di VPS / lokal:
 *   npm install @grpc/grpc-js @grpc/proto-loader
 *   node grpc/tracking-server.js
 *
 * Port default: 50051 (ubah lewat env GRPC_PORT).
 */
import path from 'path';
import { fileURLToPath } from 'url';
import grpc from '@grpc/grpc-js';
import protoLoader from '@grpc/proto-loader';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);

const PROTO_PATH = path.join(__dirname, '..', 'proto', 'tracking.proto');
const packageDef = protoLoader.loadSync(PROTO_PATH, {
  keepCase: true,
  longs: String,
  enums: String,
  defaults: true,
  oneofs: true,
});
const trackingProto = grpc.loadPackageDefinition(packageDef).apotek.tracking;

// Map<pesanan_id, Set<call>>
const subscribers = new Map();

function broadcastLokasi(update) {
  const subs = subscribers.get(update.pesanan_id);
  if (!subs) return;
  for (const call of subs) {
    try {
      call.write(update);
    } catch (_) {
      subs.delete(call);
    }
  }
}

function kirimLokasi(call, callback) {
  let count = 0;
  call.on('data', (req) => {
    count++;
    broadcastLokasi({
      pesanan_id: req.pesanan_id,
      kurir_user_id: req.kurir_user_id,
      latitude: req.latitude,
      longitude: req.longitude,
      timestamp: req.timestamp || Date.now(),
    });
  });
  call.on('end', () => {
    callback(null, {
      sukses: true,
      pesan: `Berhasil menerima ${count} titik lokasi.`,
    });
  });
}

function pantauPesanan(call) {
  const pesananId = call.request.pesanan_id;
  if (!subscribers.has(pesananId)) {
    subscribers.set(pesananId, new Set());
  }
  subscribers.get(pesananId).add(call);

  const bersihkan = () => {
    const subs = subscribers.get(pesananId);
    if (subs) {
      subs.delete(call);
      if (subs.size === 0) subscribers.delete(pesananId);
    }
  };
  call.on('cancelled', bersihkan);
  call.on('end', bersihkan);
}

const PORT = process.env.GRPC_PORT || '50051';
const server = new grpc.Server();
server.addService(trackingProto.TrackingService.service, {
  KirimLokasi: kirimLokasi,
  PantauPesanan: pantauPesanan,
});

server.bindAsync(
  `0.0.0.0:${PORT}`,
  grpc.ServerCredentials.createInsecure(),
  (err) => {
    if (err) {
      console.error('Gagal menjalankan server gRPC:', err);
      process.exit(1);
    }
    console.log(`gRPC TrackingService berjalan di 0.0.0.0:${PORT}`);
  }
);
