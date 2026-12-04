import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/produk_model.dart';

/// Layanan penyimpanan lokal SQLite untuk mendukung mode offline-first
/// dan sinkronisasi data produk saat koneksi kembali tersedia.
class OfflineCacheService {
  OfflineCacheService._();

  static Database? _db;

  static Future<Database> get database async {
    if (_db != null) return _db!;
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, 'apotek_offline.db');
    _db = await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE cache_produk (
            id INTEGER PRIMARY KEY,
            payload TEXT NOT NULL,
            updated_at INTEGER NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE sync_queue (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            endpoint TEXT NOT NULL,
            method TEXT NOT NULL,
            payload TEXT NOT NULL,
            created_at INTEGER NOT NULL
          )
        ''');
      },
    );
    return _db!;
  }

  /// Simpan daftar produk ke cache lokal SQLite.
  static Future<void> simpanProduk(List<ProdukModel> daftar) async {
    final db = await database;
    final now = DateTime.now().millisecondsSinceEpoch;
    final batch = db.batch();
    for (final item in daftar) {
      batch.insert(
        'cache_produk',
        {
          'id': item.id,
          'payload': jsonEncode({
            'id': item.id,
            'nama': item.nama,
            'kategori': item.kategori,
            'harga': item.harga,
            'stok': item.stok,
            'satuan': item.satuan,
            'deskripsi': item.deskripsi,
            'foto_url': item.fotoUrl,
            'tersedia': item.tersedia,
            'perlu_resep': item.perluResep,
            'batas_per_pembelian': item.batasPerPembelian,
            'golongan': item.golongan,
          }),
          'updated_at': now,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  /// Ambil daftar produk dari cache lokal saat offline.
  static Future<List<ProdukModel>> ambilProduk() async {
    final db = await database;
    final rows = await db.query('cache_produk', orderBy: 'id ASC');
    return rows
        .map((r) => ProdukModel.fromJson(jsonDecode(r['payload'] as String)))
        .toList();
  }

  /// Tambahkan aksi tertunda ke antrean sinkronisasi saat offline.
  static Future<void> tambahAntreanSinkronisasi({
    required String endpoint,
    required String method,
    required Map<String, dynamic> payload,
  }) async {
    final db = await database;
    await db.insert('sync_queue', {
      'endpoint': endpoint,
      'method': method,
      'payload': jsonEncode(payload),
      'created_at': DateTime.now().millisecondsSinceEpoch,
    });
  }

  /// Ambil seluruh antrean sinkronisasi yang belum terkirim.
  static Future<List<Map<String, dynamic>>> ambilAntreanSinkronisasi() async {
    final db = await database;
    return db.query('sync_queue', orderBy: 'created_at ASC');
  }

  /// Hapus item antrean setelah berhasil disinkronkan ke server.
  static Future<void> hapusAntrean(int id) async {
    final db = await database;
    await db.delete('sync_queue', where: 'id = ?', whereArgs: [id]);
  }
}
