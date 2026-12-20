<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\Alamat;
use Illuminate\Http\RedirectResponse;
use Illuminate\View\View;

class AdminAlamatController extends Controller
{
    public function index(): View
    {
        $alamats = Alamat::latest()->paginate(20);
        return view('admin.alamats.index', compact('alamats'));
    }

    public function destroy(Alamat $alamat): RedirectResponse
    {
        $alamat->delete();
        return redirect()->route('admin.alamats.index')
            ->with('sukses', 'Alamat berhasil dihapus.');
    }

    public function clearAll(): RedirectResponse
    {
        Alamat::query()->delete();
        return redirect()->route('admin.alamats.index')
            ->with('sukses', 'Semua alamat user berhasil dihapus.');
    }
}
