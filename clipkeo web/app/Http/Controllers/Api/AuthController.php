<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use Illuminate\Http\Request;
use App\Models\User;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Validator;
use Illuminate\Support\Facades\Auth;
use CloudinaryLabs\CloudinaryLaravel\Facades\Cloudinary;
use Illuminate\Support\Str;
use Illuminate\Support\Facades\Log;

class AuthController extends Controller
{
    // REGISTER
    public function register(Request $request)
    {
        // 1. Validasi Input
        $validator = Validator::make($request->all(), [
            'name' => 'required|string|max:255',
            'email' => 'required|string|email|max:255|unique:users',
            'password' => 'required|string|min:8',
        ]);

        if ($validator->fails()) {
            return response()->json($validator->errors(), 422);
        }

        // 2. Buat Username Otomatis (Contoh: "Yoga" -> "yoga832")
        $baseUsername = strtolower(explode(' ', $request->name)[0]);
        $username = $baseUsername . rand(100, 999);

        // 3. Simpan User Baru (Lengkap dengan default value)
        $user = User::create([
            'name' => $request->name,
            'email' => $request->email,
            'password' => \Illuminate\Support\Facades\Hash::make($request->password),
            'username' => $username,          // Wajib diisi
            'phone_number' => $request->phone_number,
            'role' => 'clipper',              // Default role
            'wallet_balance' => 0,
            'reputation_score' => 1,
        ]);

        // 4. Buat Token (Login otomatis setelah daftar)
        $token = $user->createToken('auth_token')->plainTextToken;

        return response()->json([
            'message' => 'Register berhasil',
            'user' => $user,
            'access_token' => $token,
            'token_type' => 'Bearer',
        ]);
    }
    // LOGIN (Versi Bypass Auth::attempt)
    public function login(Request $request)
    {
        // 1. CATAT LOG (Ini CCTV-nya)
        \Illuminate\Support\Facades\Log::info('Login Request Masuk:', $request->all());

        // 2. Cek User
        $user = User::where('email', $request->email)->first();

        // 3. Cek apakah user ketemu?
        if (!$user) {
            \Illuminate\Support\Facades\Log::error('Login Gagal: User tidak ditemukan untuk email ' . $request->email);
            return response()->json(['message' => 'User tidak ditemukan'], 401);
        }

        // 4. Cek Password
        if (!Hash::check($request->password, $user->password)) {
            \Illuminate\Support\Facades\Log::error('Login Gagal: Password salah untuk ' . $request->email);
            return response()->json(['message' => 'Password Salah'], 401);
        }

        // 5. Jika lolos semua
        $token = $user->createToken('auth_token')->plainTextToken;
        \Illuminate\Support\Facades\Log::info('Login Sukses: Token dibuat untuk ' . $request->email);

        return response()->json([
            'message' => 'Login berhasil',
            'user' => $user,
            'access_token' => $token,
            'token_type' => 'Bearer',
        ]);
    }

    public function googleLogin(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'id_token' => 'required|string',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'message' => 'ID token Google wajib dikirim.',
                'errors' => $validator->errors(),
            ], 422);
        }

        $clientId = trim((string) config('services.google.client_id'));

        if ($clientId === '') {
            Log::error('Google Sign-In gagal: GOOGLE_CLIENT_ID belum dikonfigurasi.');
            return response()->json([
                'message' => 'Konfigurasi Google Sign-In di server belum lengkap.',
            ], 500);
        }

        // Verifikasi tanda tangan, issuer, masa berlaku, dan audience token oleh Google.
        try {
            $googleClient = new \\Google\\Client(['client_id' => $clientId]);
            $payload = $googleClient->verifyIdToken($request->input('id_token'));
        } catch (\\Throwable $e) {
            Log::warning('Verifikasi Google ID token gagal.', [
                'exception' => class_basename($e),
            ]);

            return response()->json([
                'message' => 'Token Google tidak valid atau sudah kedaluwarsa.',
            ], 401);
        }

        if (!is_array($payload) || empty($payload['sub']) || empty($payload['email'])) {
            return response()->json([
                'message' => 'Data identitas dari Google tidak lengkap.',
            ], 401);
        }

        $audience = $payload['aud'] ?? null;
        $validAudience = is_array($audience)
            ? in_array($clientId, $audience, true)
            : hash_equals($clientId, (string) $audience);

        if (!$validAudience) {
            Log::warning('Google ID token ditolak karena audience tidak cocok.');
            return response()->json([
                'message' => 'Token Google tidak ditujukan untuk aplikasi Clipkeo.',
            ], 401);
        }

        $email = strtolower(trim((string) $payload['email']));
        $googleId = (string) $payload['sub'];
        $emailVerified = filter_var(
            $payload['email_verified'] ?? false,
            FILTER_VALIDATE_BOOLEAN
        );

        if (!filter_var($email, FILTER_VALIDATE_EMAIL) || !$emailVerified) {
            return response()->json([
                'message' => 'Email Google belum terverifikasi atau tidak valid.',
            ], 403);
        }

        $name = trim((string) ($payload['name'] ?? ''));
        if ($name === '') {
            $name = Str::before($email, '@');
        }

        $picture = filter_var($payload['picture'] ?? null, FILTER_VALIDATE_URL)
            ? (string) $payload['picture']
            : null;

        // Hanya gunakan URL foto HTTPS dari klaim token yang sudah diverifikasi.
        if ($picture !== null && strtolower((string) parse_url($picture, PHP_URL_SCHEME)) !== 'https') {
            $picture = null;
        }

        try {
            $user = \\Illuminate\\Support\\Facades\\DB::transaction(function () use (
                $googleId,
                $email,
                $name,
                $picture
            ) {
                $googleUser = User::withTrashed()
                    ->where('google_id', $googleId)
                    ->first();

                $emailUser = User::withTrashed()
                    ->where('email', $email)
                    ->first();

                if ($googleUser && $emailUser && $googleUser->id !== $emailUser->id) {
                    return ['error' => 'account_conflict'];
                }

                $user = $googleUser ?? $emailUser;

                if ($user && $user->trashed()) {
                    return ['error' => 'account_disabled'];
                }

                if ($user && filled($user->google_id) && !hash_equals((string) $user->google_id, $googleId)) {
                    return ['error' => 'google_account_already_linked'];
                }

                if (!$user) {
                    $baseUsername = Str::slug(Str::before($email, '@'));
                    if ($baseUsername === '') {
                        $baseUsername = 'clipper';
                    }

                    $username = $baseUsername;
                    while (User::withTrashed()->where('username', $username)->exists()) {
                        $username = $baseUsername . Str::lower(Str::random(6));
                    }

                    $user = User::create([
                        'name' => $name,
                        'username' => $username,
                        'email' => $email,
                        'password' => null,
                        'google_id' => $googleId,
                        'avatar_url' => $picture,
                        'role' => 'clipper',
                    ]);
                } else {
                    $updates = [
                        'google_id' => $googleId,
                    ];

                    if (blank($user->email_verified_at)) {
                        $updates['email_verified_at'] = now();
                    }

                    if (blank($user->name)) {
                        $updates['name'] = $name;
                    }

                    if (blank($user->avatar_url) && $picture !== null) {
                        $updates['avatar_url'] = $picture;
                    }

                    $user->forceFill($updates)->save();
                }

                // Google sudah memverifikasi email melalui ID token.
                if (blank($user->email_verified_at)) {
                    $user->forceFill(['email_verified_at' => now()])->save();
                }

                return ['user' => $user];
            }, 3);

            if (isset($user['error'])) {
                $messages = [
                    'account_conflict' => 'Email dan Google ID terhubung ke akun yang berbeda. Hubungi admin untuk pemeriksaan.',
                    'account_disabled' => 'Akun Clipkeo ini sudah dinonaktifkan.',
                    'google_account_already_linked' => 'Akun Clipkeo ini sudah terhubung ke akun Google lain.',
                ];

                $status = $user['error'] === 'account_disabled' ? 403 : 409;

                return response()->json([
                    'message' => $messages[$user['error']] ?? 'Akun tidak dapat digunakan untuk login Google.',
                ], $status);
            }

            $user = $user['user'];
            $token = $user->createToken('auth_token')->plainTextToken;

            return response()->json([
                'message' => 'Login Google berhasil.',
                'access_token' => $token,
                'token_type' => 'Bearer',
                'user' => $user,
            ]);
        } catch (\\Throwable $e) {
            Log::error('Pemrosesan akun Google gagal.', [
                'exception' => class_basename($e),
            ]);

            return response()->json([
                'message' => 'Terjadi kesalahan saat memproses login Google. Silakan coba lagi.',
            ], 500);
        }
    }

    public function updatePhoneNumber(Request $request)
    {
        $request->validate([
            'phone_number' => 'required|string|min:10|unique:users,phone_number',
        ]);

        $user = auth()->user(); // Mengambil user dari token yang sedang login

        if ($user) {
            $user->update([
                'phone_number' => $request->phone_number,
            ]);

            return response()->json([
                'success' => true,
                'message' => 'Nomor HP berhasil diperbarui!',
            ]);
        }

        return response()->json(['success' => false, 'message' => 'User tidak ditemukan'], 401);
    }

    public function updateFcmToken(\Illuminate\Http\Request $request)
    {
        // 1. Validasi
        $request->validate([
            'fcm_token' => 'required|string',
        ]);

        // 2. Ambil User Login
        $user = auth()->user();

        // 3. Simpan Token
        if ($user) {
            $user->update([
                'fcm_token' => $request->fcm_token
            ]);

            return response()->json([
                'success' => true,
                'message' => 'FCM Token berhasil diupdate!',
            ]);
        }

        return response()->json([
            'success' => false,
            'message' => 'User tidak ditemukan',
        ], 401);
    }

    // LOGOUT
    public function logout(Request $request)
    {
        // 1. Ambil user yang sedang request
        $user = $request->user();

        if ($user) {
            // 🔥 PENTING: Hapus FCM Token biar notif gak nyasar
            $user->update([
                'fcm_token' => null
            ]);

            // 2. Hapus Token Login (Sanctum)
            $user->currentAccessToken()->delete();
        }

        return response()->json([
            'success' => true,
            'message' => 'Logout berhasil & Token FCM dibersihkan'
        ]);
    }
}