<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\User;
use Illuminate\Http\RedirectResponse;
use Illuminate\Support\Facades\Storage;
use Illuminate\View\View;

class AdminUserController extends Controller
{
    public function index(): View
    {
        $users = User::where('is_admin', false)->latest()->paginate(20);
        return view('admin.users.index', compact('users'));
    }

    public function destroy(User $user): RedirectResponse
    {
        if ($user->is_admin) {
            return redirect()->route('admin.users.index')
                ->with('galat', 'Akun admin tidak dapat dihapus dari menu ini.');
        }

        $this->hapusFotoUser($user);
        $user->delete();
        return redirect()->route('admin.users.index')
            ->with('sukses', "User {$user->name} berhasil dihapus.");
    }

    public function clearAll(): RedirectResponse
    {
        $users = User::where('is_admin', false)->get();
        foreach ($users as $user) {
            $this->hapusFotoUser($user);
        }
        User::where('is_admin', false)->delete();
        return redirect()->route('admin.users.index')
            ->with('sukses', 'Semua user non-admin dan fotonya berhasil dihapus.');
    }

    private function hapusFotoUser(User $user): void
    {
        if ($user->foto && ! str_starts_with($user->foto, 'http')) {
            $disk = config('filesystems.default');
            if (Storage::disk($disk)->exists($user->foto)) {
                Storage::disk($disk)->delete($user->foto);
            }
        }
    }
}
