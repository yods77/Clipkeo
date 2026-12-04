<?php

namespace App\Http\Controllers;

use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;

class SecurityPinController extends Controller
{
    // Tampilkan Form
    public function show(Request $request)
    {
        if ($request->user()->security_pin !== null) {
            return redirect()->route('dashboard');
        }

        return view('auth.setup-pin');
    }

    // Simpan PIN
    public function store(Request $request)
    {
        $request->validate([
            'pin' => ['required', 'numeric', 'digits:6', 'confirmed'],
        ]);

        $updated = User::whereKey($request->user()->id)
            ->whereNull('security_pin')
            ->update(['security_pin' => Hash::make($request->input('pin'))]);

        if ($updated !== 1) {
            return redirect()->route('dashboard')
                ->with('error', 'PIN sudah dibuat. Gunakan fitur ubah atau lupa PIN.');
        }

        // Redirect ke Dashboard dengan pesan sukses
        return redirect()->route('dashboard')->with('success', 'PIN Keamanan berhasil dibuat!');
    }
}