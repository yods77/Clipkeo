<?php

namespace App\Http\Controllers;

use App\Models\Bounty;
use App\Models\Submission;
use App\Models\Transaction;
use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Str;
use Illuminate\Support\Facades\DB;
use Carbon\Carbon;
use App\Notifications\MissionActivityNotification;
use App\Notifications\AdminActivityNotification;

class BountyController extends Controller
{
    /*
    |--------------------------------------------------------------------------
    | 1. INDEX (DAFTAR CAMPAIGN)
    |--------------------------------------------------------------------------
    | Menampilkan daftar campaign yang AKTIF di halaman utama Clipper.
    | Filter: Status Active, Pencarian Judul, dan Kategori.
    */
    public function index(Request $request)
    {
        $query = Bounty::with('publisher');

        // LOGIKA 1: FILTER STATUS
        // Hanya tampilkan yang Active (Tayang) atau Completed (Baru selesai 30 menit lalu)
        $query->where(function ($q) {
            $q->where('status', 'active')
                ->orWhere(function ($subQuery) {
                    $subQuery->where('status', 'completed')
                        ->where('updated_at', '>=', Carbon::now()->subMinutes(30));
                });
        });

        // LOGIKA 2: PENCARIAN
        if ($request->has('search') && $request->filled('search')) {
            $search = $request->search;
            $query->where(function ($q) use ($search) {
                $q->where('title', 'LIKE', "%{$search}%")
                    ->orWhere('description', 'LIKE', "%{$search}%")
                    ->orWhereHas('publisher', function ($pub) use ($search) {
                        $pub->where('name', 'LIKE', "%{$search}%");
                    });
            });
        }

        // LOGIKA 3: FILTER KATEGORI
        if ($request->has('category') && $request->filled('category')) {
            $category = $request->category;
            if ($category !== 'Semua') {
                $query->where('category', $category);
            }
        }

        $bounties = $query->latest()->get();

        $mySocials = collect([]);
        if (auth()->check() && auth()->user()->role === 'clipper') {
            $mySocials = auth()->user()->linkedAccounts;
        }

        return view('bounties.index', compact('bounties', 'mySocials'));
    }

    /*
    |--------------------------------------------------------------------------
    | 2. CREATE (FORMULIR PEMBUATAN)
    |--------------------------------------------------------------------------
    | Menampilkan halaman form untuk Publisher membuat campaign baru.
    */
    public function create()
    {
        return view('bounties.create');
    }

    /*
    |--------------------------------------------------------------------------
    | 3. STORE (PROSES SIMPAN & PENGAJUAN)
    |--------------------------------------------------------------------------
    | [UPDATE KEBIJAKAN BARU] FEE ADMIN 0% (GRATIS).
    | Publisher hanya membayar sesuai Total Budget yang diinput.
    */
    public function store(Request $request)
    {
        // A. Validasi Input Dasar
        $request->validate([
            'image' => 'required|image|mimes:jpeg,png,jpg,gif|max:2048',
            'title' => 'required|string|max:255',
            'category' => 'required|string',
            'description' => 'required|string',
            'source_link' => 'required|url',
            'deadline_at' => 'required|date|after:today',
            'platform' => 'required|array|min:1',
            'platform.*' => 'in:tiktok,youtube_shorts,instagram_reels',
            'distribution_strategy' => 'required|in:performance_tiered,cpm',
            'reward_amount' => 'required|numeric|min:50000',
            'rate_per_view' => 'required_if:distribution_strategy,cpm|nullable|numeric|min:0.1',
            'min_views' => 'required_if:distribution_strategy,cpm|nullable|integer|min:1000',
            'tiers' => 'required_if:distribution_strategy,performance_tiered|array',
            'tiers.*.target_views' => 'required_if:distribution_strategy,performance_tiered|integer|min:1000',
            'tiers.*.reward' => 'required_if:distribution_strategy,performance_tiered|numeric|min:1000',
        ]);

        $user = Auth::user();

        // =========================================================================
        // [SECURITY UPDATE] VALIDASI LINK MATERI (Publisher)
        // =========================================================================
        $allowedSourceDomains = [
            'drive.google.com', 'docs.google.com',
            'dropbox.com', 'www.dropbox.com',
            'onedrive.live.com', '1drv.ms',
            'we.tl', 'wetransfer.com',
            'tiktok.com', 'www.tiktok.com',
            'instagram.com', 'www.instagram.com',
            'youtube.com', 'www.youtube.com', 'youtu.be'
        ];

        $urlMateri = $request->source_link;
        $hostMateri = strtolower(parse_url($urlMateri, PHP_URL_HOST) ?? '');

        $isSafeSource = false;
        foreach ($allowedSourceDomains as $domain) {
            if (str_contains($hostMateri, $domain)) {
                $isSafeSource = true;
                break;
            }
        }

        if (!$isSafeSource) {
            return back()->with('error', 'Link Materi Ditolak! Demi keamanan Clipper, mohon gunakan link dari: Google Drive, Dropbox, WeTransfer, atau Sosmed resmi.');
        }

        // =========================================================================
        // [UPDATE PROMO] PENGHAPUSAN ADMIN FEE (0%)
        // =========================================================================
        $totalBudget = $request->reward_amount;
        $adminFee = 0; // Fee diset ke 0
        $totalCost = $totalBudget + $adminFee; // Total Bayar = Budget Murni

        // C. Cek Saldo Publisher
        if ($user->wallet_balance < $totalCost) {
            return back()->with('error', 'Saldo tidak cukup! Anda butuh Rp ' . number_format($totalCost) . '. Silakan Top Up dahulu.');
        }

        // D. Siapkan Data JSON Rules
        $rulesJson = null;
        if ($request->distribution_strategy === 'performance_tiered') {
            $rulesJson = ['tiers' => $request->tiers];
        }

        // E. Upload Gambar Banner ke Cloudinary
        $imagePath = null;
        if ($request->hasFile('image')) {
            try {
                $imagePath = $this->uploadCampaignImage($request->file('image'));
            } catch (\Throwable $e) {
                report($e);
                return back()->withInput()->with('error', 'Gagal mengunggah gambar campaign ke Cloudinary. Periksa konfigurasi Cloudinary dan coba lagi.');
            }
        }

        // F. Transaksi Database (Atomic)
        $bounty = DB::transaction(function () use ($request, $user, $totalCost, $totalBudget, $adminFee, $imagePath, $rulesJson) {
            
            // 1. Potong Saldo Publisher (Sesuai Budget Murni)
            $user->decrement('wallet_balance', $totalCost);

            // 2. Buat Data Campaign
            $newBounty = Bounty::create([
                'publisher_id' => $user->id,
                'image_path' => $imagePath,
                'title' => $request->title,
                'category' => $request->category,
                'slug' => Str::slug($request->title) . '-' . time(),
                'description' => $request->description,
                'source_link' => $request->source_link,
                'reward_amount' => $totalBudget,
                'remaining_budget' => $totalBudget,
                'distribution_strategy' => $request->distribution_strategy,
                'rate_per_view' => ($request->distribution_strategy === 'cpm') ? $request->rate_per_view : null,
                'min_views' => ($request->distribution_strategy === 'cpm') ? $request->min_views : 0,
                'rules' => $rulesJson,
                'platform' => $request->platform,
                'currency' => 'IDR',
                'winner_count' => 0,
                'required_hashtags' => $request->required_hashtags,
                'required_mentions' => $request->required_mentions,
                'deadline_at' => $request->deadline_at,
                'status' => 'pending_review',
            ]);

            // 3. Catat Transaksi (Hold Budget)
            Transaction::create([
                'user_id' => $user->id,
                'type' => 'bounty_hold',
                'amount' => $totalBudget,
                'currency' => 'IDR',
                'description' => 'Budget Campaign (Hold): ' . $request->title,
                'reference_id' => 'HLD-' . date('Ymd') . '-' . $newBounty->id . '-' . Str::random(4),
                'status' => 'success'
            ]);

            // 4. Catat Transaksi Fee (Hanya jika Fee > 0)
            // Karena sekarang Fee 0, blok ini tidak akan dieksekusi.
            if ($adminFee > 0) {
                Transaction::create([
                    'user_id' => $user->id,
                    'type' => 'platform_fee',
                    'amount' => $adminFee,
                    'currency' => 'IDR',
                    'description' => 'Service Fee: ' . $request->title,
                    'reference_id' => 'FEE-' . date('Ymd') . '-' . $newBounty->id . '-' . Str::random(4),
                    'status' => 'success'
                ]);
            }

            return $newBounty;
        });

        // G. Kirim Notifikasi
        $user->notify(new MissionActivityNotification($bounty, 'bounty_pending_review'));

        $admins = User::where('role', 'admin')->get();
        foreach($admins as $admin) {
            /** @var \App\Models\User $admin */
            $admin->notify(new AdminActivityNotification($bounty, 'bounty_pending_review'));
        }

        return redirect()->route('dashboard')->with('success', 'Campaign berhasil dibuat & sedang ditinjau oleh Admin.');
    }

    /*
    |--------------------------------------------------------------------------
    | 4. EDIT (FORM EDIT CAMPAIGN)
    |--------------------------------------------------------------------------
    */
    public function edit($id)
    {
        $bounty = Bounty::findOrFail($id);
        if ($bounty->publisher_id !== Auth::id()) abort(403);
        return view('bounties.edit', compact('bounty'));
    }

    /*
    |--------------------------------------------------------------------------
    | 5. UPDATE (PROSES UPDATE DATA)
    |--------------------------------------------------------------------------
    */
    public function update(Request $request, $id)
    {
        $bounty = Bounty::findOrFail($id);
        if ($bounty->publisher_id !== Auth::id()) abort(403);

        $request->validate([
            'title' => 'required|string|max:255',
            'category' => 'required|string',
            'description' => 'required|string',
            'platform' => 'required|array',
            'source_link' => 'required|url',
            'image' => 'nullable|image|max:2048',
            'deadline_at' => 'required|date|after:today',
        ]);

        $imagePath = $bounty->image_path;
        if ($request->hasFile('image')) {
            try {
                $imagePath = $this->uploadCampaignImage($request->file('image'));
            } catch (\Throwable $e) {
                report($e);
                return back()->withInput()->with('error', 'Gagal mengganti gambar campaign di Cloudinary. Periksa konfigurasi Cloudinary dan coba lagi.');
            }
        }

        $bounty->update([
            'image_path' => $imagePath,
            'title' => $request->title,
            'category' => $request->category,
            'slug' => Str::slug($request->title) . '-' . time(),
            'description' => $request->description,
            'source_link' => $request->source_link,
            'platform' => $request->platform,
            'deadline_at' => $request->deadline_at,
            'required_hashtags' => $request->required_hashtags,
            'required_mentions' => $request->required_mentions,
        ]);

        return redirect()->route('dashboard')->with('success', 'Data Campaign diperbarui!');
    }

    /*
    |--------------------------------------------------------------------------
    | 6. DESTROY (BATALKAN CAMPAIGN & REFUND)
    |--------------------------------------------------------------------------
    | [UPDATE] Logic Refund disesuaikan: Mengembalikan 100% Sisa Budget
    | tanpa perhitungan fee, karena fee awal adalah 0.
    */
    public function destroy($id)
    {
        $bounty = Bounty::findOrFail($id);
        if (($bounty->publisher_id ?? $bounty->user_id) !== auth()->id()) abort(403);

        if ($bounty->status === 'completed' || $bounty->remaining_budget <= 100) {
            return back()->with('error', 'Tidak bisa dibatalkan (sudah selesai/budget habis).');
        }

        if ($bounty->status === 'rejected') {
            $bounty->delete();
            return back()->with('success', 'Riwayat campaign yang ditolak berhasil dihapus.');
        }

        $activeSubs = $bounty->submissions()->whereIn('status', ['pending', 'approved'])->where('payout_status', 'unpaid')->exists();
        if ($activeSubs) {
            return back()->with('error', 'Selesaikan dulu submission yang pending/belum dibayar.');
        }

        DB::transaction(function () use ($bounty) {
            // [UPDATE] Refund Murni Sisa Budget (Tanpa Fee)
            $remainingBudget = $bounty->remaining_budget;
            $totalRefund = $remainingBudget; // 100% Sisa dikembalikan

            if ($totalRefund > 0) {
                // Refund ke Wallet Publisher
                $bounty->publisher->increment('wallet_balance', (float) $totalRefund);

                // Catat Transaksi Refund
                Transaction::create([
                    'user_id' => $bounty->publisher_id,
                    'type' => 'refund',
                    'amount' => $totalRefund,
                    'description' => "Refund Budget Campaign: {$bounty->title}",
                    'reference_id' => 'REF-' . date('Ymd') . '-' . $bounty->id . '-' . Str::random(4),
                    'status' => 'success'
                ]);
            }
            // Ubah status jadi completed
            $bounty->update(['status' => 'completed']);
        });

        return back()->with('success', 'Campaign dibatalkan & sisa budget dikembalikan ke saldo.');
    }

    /*
    |--------------------------------------------------------------------------
    | 7. SUBMISSIONS (LIST PELAMAR PER USER)
    |--------------------------------------------------------------------------
    | Halaman Publisher untuk melihat siapa saja yang mengirim video.
    */
    public function submissions($id)
    {
        $bounty = Bounty::findOrFail($id);

        // Validasi Pemilik
        if ($bounty->publisher_id !== auth()->id())
            abort(403);

        // Update waktu terakhir dilihat
        $bounty->update(['last_viewed_at' => now()]);

        // Grouping berdasarkan Clipper
        $groupedSubmissions = Submission::where('bounty_id', $id)
            ->select('clipper_id', DB::raw('MAX(created_at) as latest_activity')) 
            ->groupBy('clipper_id')
            ->orderByDesc('latest_activity')
            ->paginate(10); 

        // Isi detail data untuk setiap grup
        $groupedSubmissions->getCollection()->transform(function ($group) use ($id) {
            
            $allVideos = Submission::with('user')
                ->where('bounty_id', $id)
                ->where('clipper_id', $group->clipper_id)
                ->orderByDesc('created_at')
                ->get();

            $group->user = $allVideos->first()->user; 
            $group->submissions_list = $allVideos;    
            $group->total_views_all = $allVideos->sum('views_count'); 
            $group->total_earnings_all = $allVideos->sum('prize_amount'); 
            
            $hasPending = $allVideos->contains('status', 'pending');
            $group->general_status = $hasPending ? 'pending' : 'approved';

            return $group;
        });

        return view('bounties.submissions', compact('bounty', 'groupedSubmissions'));
    }

    /*
    |--------------------------------------------------------------------------
    | 8. SHOW (DETAIL CAMPAIGN PUBLIC)
    |--------------------------------------------------------------------------
    | Halaman detail campaign yang dilihat oleh Clipper.
    */
    public function show(Bounty $bounty)
    {
        $bounty = Bounty::with('user')->findOrFail($bounty->id);
        $user = auth()->user();

        $hasSubmitted = false;
        $mySocials = collect([]); // Default kosong untuk guest/publisher

        if (auth()->check() && $user->role === 'clipper') {
            
            // Cek apakah user pernah submit
            $hasSubmitted = Submission::where('bounty_id', $bounty->id)
                ->where('clipper_id', $user->id)
                ->exists();

            // [UPDATE PENTING] Ambil daftar akun sosmed terhubung user
            // Ini akan dipakai di view 'bounties.show' untuk dropdown select
            $mySocials = $user->linkedAccounts; 
        }

        return view('bounties.show', compact('bounty', 'hasSubmitted', 'mySocials'));
    }
    /**
     * Upload banner campaign ke Cloudinary dan simpan URL HTTPS permanen.
     */
    private function uploadCampaignImage(\Illuminate\Http\UploadedFile $file): string
    {
        $cloudName = config('cloudinary.cloud_name');
        $apiKey = config('cloudinary.api_key');
        $apiSecret = config('cloudinary.api_secret');

        if (!$cloudName || !$apiKey || !$apiSecret) {
            throw new \RuntimeException('Konfigurasi Cloudinary belum lengkap.');
        }

        $cloudinary = new \Cloudinary\Cloudinary([
            'cloud' => [
                'cloud_name' => $cloudName,
                'api_key' => $apiKey,
                'api_secret' => $apiSecret,
            ],
            'url' => [
                'secure' => true,
            ],
        ]);

        $uploadResult = $cloudinary->uploadApi()->upload(
            $file->getRealPath(),
            [
                'folder' => 'campaigns',
                'public_id' => (string) Str::uuid(),
                'resource_type' => 'image',
                'overwrite' => false,
            ]
        );

        $secureUrl = $uploadResult['secure_url'] ?? null;
        if (!is_string($secureUrl) || $secureUrl === '') {
            throw new \RuntimeException('Cloudinary tidak mengembalikan secure URL.');
        }

        return $secureUrl;
    }

}
