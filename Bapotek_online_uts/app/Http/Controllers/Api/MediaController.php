<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use Illuminate\Support\Facades\Storage;
use Symfony\Component\HttpFoundation\StreamedResponse;

/**
 * Proxy gambar dari disk default (R2/S3) lewat domain sendiri,
 * agar klien yang tidak bisa mengakses r2.dev tetap bisa memuat gambar.
 */
class MediaController extends Controller
{
    private const FOLDER_DIIZINKAN = ['produk_fotos', 'profil'];

    public function show(string $path): StreamedResponse
    {
        $path = ltrim($path, '/');

        // Cegah path traversal & batasi hanya folder gambar publik (foto resep bersifat privat).
        $folder = explode('/', $path)[0] ?? '';
        if (str_contains($path, '..') || ! in_array($folder, self::FOLDER_DIIZINKAN, true)) {
            abort(404);
        }

        $disk = Storage::disk(config('filesystems.default'));
        if (! $disk->exists($path)) {
            abort(404);
        }

        $mime = $disk->mimeType($path) ?: 'application/octet-stream';
        if (! str_starts_with($mime, 'image/')) {
            abort(404);
        }

        return response()->stream(function () use ($disk, $path) {
            $stream = $disk->readStream($path);
            if (is_resource($stream)) {
                fpassthru($stream);
                fclose($stream);
            }
        }, 200, [
            'Content-Type' => $mime,
            'Cache-Control' => 'public, max-age=2592000, immutable',
        ]);
    }
}
