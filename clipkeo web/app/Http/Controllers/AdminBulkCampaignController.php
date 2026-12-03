<?php

namespace App\Http\Controllers;

use App\Models\Bounty;
use App\Models\CampaignBatch;
use App\Models\Transaction;
use App\Models\User;
use App\Notifications\AdminActivityNotification;
use App\Notifications\MissionActivityNotification;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;

class AdminBulkCampaignController extends Controller
{
    private const MAX_BATCH_BUDGET = 10000000;
    private const MAX_CAMPAIGNS_PER_BATCH = 6;

    private const ALLOWED_SOURCE_DOMAINS = [
        'drive.google.com',
        'docs.google.com',
        'dropbox.com',
        'onedrive.live.com',
        '1drv.ms',
        'we.tl',
        'wetransfer.com',
        'tiktok.com',
        'instagram.com',
        'youtube.com',
        'youtu.be',
    ];

    private function authorizeAdmin(): void
    {
        abort_unless(
            auth()->check() && auth()->user()->role === 'admin',
            403,
            'Fitur ini hanya tersedia untuk Admin.'
        );
    }

    public function index()
    {
        $this->authorizeAdmin();

        $batches = CampaignBatch::with(['publisher', 'creator'])
            ->withCount([
                'bounties',
                'bounties as pending_review_count' => fn ($query) => $query->where('status', 'pending_review'),
                'bounties as active_count' => fn ($query) => $query->where('status', 'active'),
                'bounties as rejected_count' => fn ($query) => $query->where('status', 'rejected'),
            ])
            ->latest()
            ->paginate(15);

        return view('admin.campaigns.bulk-index', compact('batches'));
    }

    public function create()
    {
        $this->authorizeAdmin();

        $publishers = User::where('role', 'publisher')
            ->orderBy('name')
            ->get(['id', 'name', 'email', 'wallet_balance']);

        $campaignPresets = [
            [
                'id' => 1,
                'image_filename' => '01-jasa-clipper-podcast.jpg',
                'title' => 'Jasa Clipper Podcast: Cara Cari Klien, Tarif, dan Izin',
                'category' => 'Podcast Clipping',
                'description' => "Buat video pendek dari materi referensi yang membahas peluang jasa clipping podcast, cara mencari klien, menentukan tarif, dan izin penggunaan konten.\n\nKetentuan:\n- Gunakan bagian video yang paling menarik dan edukatif.\n- Buat hook kuat pada 3 detik pertama.\n- Tambahkan subtitle yang jelas dan jangan mengubah konteks pembicaraan.\n- Akhiri dengan CTA: Tertarik menjadi clipper podcast? Pelajari caranya dan mulai bangun peluang penghasilan dari konten.",
                'source_link' => 'https://www.youtube.com/watch?v=NWzesjl3NUg&list=RDMM&index=1',
                'deadline_at' => '2026-12-17',
                'platform' => ['tiktok', 'youtube_shorts', 'instagram_reels'],
                'reward_amount' => 1500000,
                'distribution_strategy' => 'performance_tiered',
                'tiers' => [
                    ['target_views' => 10000, 'reward' => 50000],
                    ['target_views' => 25000, 'reward' => 100000],
                    ['target_views' => 50000, 'reward' => 150000],
                ],
                'required_hashtags' => '#JasaClipper #PodcastClipping #ClipperIndonesia #CariKlien #PodcastCreator',
                'required_mentions' => '',
            ],
            [
                'id' => 2,
                'image_filename' => '02-editing-podcast.jpg',
                'title' => 'Jasa Editing Podcast - Audio Bersih, Video Podcast, dan Clip Shorts',
                'category' => 'Podcast Clipping',
                'description' => "Promosikan layanan editing podcast yang mencakup pembersihan audio, editing video podcast, dan pembuatan konten pendek untuk media sosial.\n\nKetentuan:\n- Gunakan materi video referensi sebagai sumber utama.\n- Tonjolkan masalah audio berisik dan kualitas suara yang kurang baik.\n- Jelaskan manfaat editing audio dan video podcast serta mengubah podcast panjang menjadi konten pendek.\n- Gunakan subtitle yang menarik dan pastikan pesan promosi mudah dipahami.\n- Akhiri dengan CTA: Punya podcast tetapi belum maksimal? Percayakan editing audio dan video podcast kepada ahlinya. Order sekarang.",
                'source_link' => 'https://www.youtube.com/watch?v=k7A2qAtNiY4&list=RDMM&index=2',
                'deadline_at' => '2026-12-17',
                'platform' => ['tiktok', 'youtube_shorts', 'instagram_reels'],
                'reward_amount' => 1700000,
                'distribution_strategy' => 'performance_tiered',
                'tiers' => [
                    ['target_views' => 10000, 'reward' => 60000],
                    ['target_views' => 25000, 'reward' => 110000],
                    ['target_views' => 50000, 'reward' => 160000],
                ],
                'required_hashtags' => '#EditingPodcast #JasaEditor #PodcastIndonesia #VideoPodcast #ClipShorts',
                'required_mentions' => '',
            ],
            [
                'id' => 3,
                'image_filename' => '03-jasa-clipping-podcast-brand.jpg',
                'title' => 'Jasa Clipping Video Podcast dan Brand - Terpercaya dan Berpengalaman',
                'category' => 'Brand Campaign',
                'description' => "Perkenalkan layanan jasa clipping video podcast dan konten brand untuk membantu kreator maupun pelaku usaha menghasilkan konten pendek yang menarik.\n\nKetentuan:\n- Gunakan video referensi sebagai materi utama.\n- Tonjolkan layanan clipping untuk kebutuhan personal branding dan bisnis.\n- Jelaskan manfaat mengubah video panjang menjadi beberapa video pendek.\n- Gunakan subtitle profesional dan hindari klaim yang tidak didukung materi.\n- Akhiri dengan CTA: Ingin konten podcast dan brand lebih mudah menjangkau audiens? Gunakan jasa clipping profesional sekarang.",
                'source_link' => 'https://www.youtube.com/watch?v=9HIVbuYtMhI&list=RDMM&index=3',
                'deadline_at' => '2026-12-17',
                'platform' => ['tiktok', 'youtube_shorts', 'instagram_reels'],
                'reward_amount' => 1800000,
                'distribution_strategy' => 'performance_tiered',
                'tiers' => [
                    ['target_views' => 10000, 'reward' => 60000],
                    ['target_views' => 30000, 'reward' => 120000],
                    ['target_views' => 60000, 'reward' => 180000],
                ],
                'required_hashtags' => '#VideoClipping #PodcastClipping #BrandCampaign #JasaClipping #ContentCreator',
                'required_mentions' => '',
            ],
            [
                'id' => 4,
                'image_filename' => '04-jasa-video-ai-veo3.jpg',
                'title' => 'Jasa Pembuatan Video AI Veo 3 - Kreatif, Berkualitas, dan Profesional',
                'category' => 'Brand Campaign',
                'description' => "Perkenalkan layanan pembuatan video berbasis AI Veo 3 untuk kebutuhan promosi produk, konten kreatif, pemasaran digital, dan branding.\n\nKetentuan:\n- Gunakan video referensi sebagai materi utama.\n- Tonjolkan kreativitas, kualitas visual, dan fleksibilitas produksi.\n- Jelaskan bahwa video AI dapat dimanfaatkan untuk kebutuhan promosi.\n- Gunakan gaya penyampaian modern dan menarik.\n- Hindari klaim bahwa seluruh hasil AI pasti identik dengan video asli.\n- Akhiri dengan CTA: Ingin membuat video promosi yang kreatif dan berbeda? Manfaatkan teknologi AI Veo 3 dan konsultasikan kebutuhan videomu sekarang.",
                'source_link' => 'https://www.youtube.com/watch?v=KbAm93gMVBM&list=RDMM&index=4',
                'deadline_at' => '2026-12-17',
                'platform' => ['tiktok', 'youtube_shorts', 'instagram_reels'],
                'reward_amount' => 2000000,
                'distribution_strategy' => 'performance_tiered',
                'tiers' => [
                    ['target_views' => 10000, 'reward' => 70000],
                    ['target_views' => 25000, 'reward' => 130000],
                    ['target_views' => 50000, 'reward' => 200000],
                ],
                'required_hashtags' => '#Veo3 #VideoAI #JasaVideoAI #AIContent #AICreator #VideoMarketing',
                'required_mentions' => '',
            ],
            [
                'id' => 5,
                'image_filename' => '05-jasa-pembuatan-npwp.jpg',
                'title' => 'Jasa Pembuatan NPWP Pribadi dan Perusahaan - Mudah dan Terpercaya',
                'category' => 'Brand Campaign',
                'description' => "Promosikan layanan pendampingan pembuatan NPWP bagi individu maupun perusahaan yang membutuhkan bantuan administrasi perpajakan.\n\nKetentuan:\n- Gunakan video referensi sebagai sumber utama.\n- Tonjolkan layanan untuk NPWP pribadi dan perusahaan.\n- Perkenalkan kemudahan proses pendampingan.\n- Gunakan informasi yang jelas dan tidak menyesatkan.\n- Jangan menjanjikan penerbitan NPWP secara pasti tanpa memenuhi ketentuan yang berlaku dan jangan tampilkan data pribadi.\n- CTA: Butuh bantuan pengurusan NPWP pribadi atau perusahaan? Konsultasikan kebutuhanmu melalui 081384150447.",
                'source_link' => 'https://www.youtube.com/watch?v=f2lD7clyD3E&list=RDMM&index=5',
                'deadline_at' => '2026-12-17',
                'platform' => ['tiktok', 'youtube_shorts', 'instagram_reels'],
                'reward_amount' => 1400000,
                'distribution_strategy' => 'performance_tiered',
                'tiers' => [
                    ['target_views' => 10000, 'reward' => 50000],
                    ['target_views' => 20000, 'reward' => 90000],
                    ['target_views' => 40000, 'reward' => 130000],
                ],
                'required_hashtags' => '#JasaNPWP #NPWPPribadi #NPWPerusahaan #AdministrasiPajak #JasaLegalitas',
                'required_mentions' => '',
            ],
            [
                'id' => 6,
                'image_filename' => '06-jasa-pengurusan-nib-oss.png',
                'title' => 'Jasa Pengurusan NIB OSS - Resmi dan Profesional',
                'category' => 'Brand Campaign',
                'description' => "Perkenalkan layanan pendampingan pengurusan Nomor Induk Berusaha (NIB) melalui sistem OSS RBA untuk membantu pelaku usaha memenuhi kebutuhan legalitas bisnis.\n\nKetentuan:\n- Gunakan video referensi sebagai materi utama.\n- Jelaskan fungsi NIB sebagai identitas pelaku usaha.\n- Perkenalkan layanan untuk UMKM, CV, PT, dan perorangan sesuai persyaratan.\n- Tonjolkan kemudahan pendampingan proses pengurusan.\n- Jangan mengklaim sebagai instansi pemerintah atau menjamin penerbitan NIB tanpa memenuhi persyaratan.\n- Akhiri dengan CTA: Sedang membangun usaha? Lengkapi legalitas bisnis dengan NIB. Konsultasikan pengurusannya sekarang.",
                'source_link' => 'https://www.youtube.com/watch?v=xbY3Twa1cBU&list=RDMM&index=6',
                'deadline_at' => '2026-12-17',
                'platform' => ['tiktok', 'youtube_shorts', 'instagram_reels'],
                'reward_amount' => 1600000,
                'distribution_strategy' => 'performance_tiered',
                'tiers' => [
                    ['target_views' => 10000, 'reward' => 50000],
                    ['target_views' => 25000, 'reward' => 100000],
                    ['target_views' => 50000, 'reward' => 150000],
                ],
                'required_hashtags' => '#JasaNIB #NIBOSS #LegalitasUsaha #OSSRBA #UMKMIndonesia #PerizinanUsaha',
                'required_mentions' => '',
            ],
        ];

        $presetTotalBudget = array_sum(array_column($campaignPresets, 'reward_amount'));

        return view('admin.campaigns.bulk-create', [
            'publishers' => $publishers,
            'maxBatchBudget' => self::MAX_BATCH_BUDGET,
            'maxCampaigns' => self::MAX_CAMPAIGNS_PER_BATCH,
            'campaignPresets' => $campaignPresets,
            'presetTotalBudget' => $presetTotalBudget,
        ]);
    }

    public function store(Request $request)
    {
        $this->authorizeAdmin();

        $validated = $request->validate([
            'publisher_id' => [
                'required',
                'integer',
                Rule::exists('users', 'id')->where(fn ($query) => $query->where('role', 'publisher')->whereNull('deleted_at')),
            ],
            'campaigns' => 'required|array|min:1|max:' . self::MAX_CAMPAIGNS_PER_BATCH,
            'campaigns.*.image' => 'required|image|mimes:jpeg,png,jpg,gif,webp|max:4096',
            'campaigns.*.title' => 'required|string|max:255',
            'campaigns.*.category' => 'required|string|max:100',
            'campaigns.*.description' => 'required|string',
            'campaigns.*.source_link' => 'required|url|max:500',
            'campaigns.*.deadline_at' => 'required|date|after:today',
            'campaigns.*.platform' => 'required|array|min:1',
            'campaigns.*.platform.*' => ['required', Rule::in(['tiktok', 'youtube_shorts', 'instagram_reels'])],
            'campaigns.*.distribution_strategy' => ['required', Rule::in(['performance_tiered', 'cpm'])],
            'campaigns.*.reward_amount' => 'required|integer|min:50000',
            'campaigns.*.rate_per_view' => 'nullable|numeric|min:0.1',
            'campaigns.*.min_views' => 'nullable|integer|min:1000',
            'campaigns.*.tiers' => 'nullable|array',
            'campaigns.*.tiers.*.target_views' => 'nullable|integer|min:1000',
            'campaigns.*.tiers.*.reward' => 'nullable|integer|min:1000',
            'campaigns.*.required_hashtags' => 'nullable|string|max:255',
            'campaigns.*.required_mentions' => 'nullable|string|max:255',
        ]);

        $campaigns = array_values($validated['campaigns']);
        $totalBudget = array_sum(array_map(
            fn ($campaign) => (int) $campaign['reward_amount'],
            $campaigns
        ));

        if ($totalBudget > self::MAX_BATCH_BUDGET) {
            throw ValidationException::withMessages([
                'campaigns' => 'Total budget seluruh campaign tidak boleh melebihi Rp10.000.000.',
            ]);
        }

        $normalizedTiers = [];
        $errors = [];

        foreach ($campaigns as $index => $campaign) {
            $host = strtolower(parse_url($campaign['source_link'], PHP_URL_HOST) ?? '');
            $allowedHost = collect(self::ALLOWED_SOURCE_DOMAINS)->contains(
                fn ($domain) => $host === $domain || str_ends_with($host, '.' . $domain)
            );

            if (!$allowedHost) {
                $errors["campaigns.$index.source_link"] = 'Gunakan link Google Drive, Dropbox, OneDrive, WeTransfer, TikTok, Instagram, atau YouTube.';
            }

            if ($campaign['distribution_strategy'] === 'cpm') {
                if (empty($campaign['rate_per_view'])) {
                    $errors["campaigns.$index.rate_per_view"] = 'Rate per view wajib diisi untuk strategi CPM.';
                }

                if (empty($campaign['min_views'])) {
                    $errors["campaigns.$index.min_views"] = 'Minimal views wajib diisi untuk strategi CPM.';
                }

                continue;
            }

            $tiers = [];
            foreach (($campaign['tiers'] ?? []) as $tierIndex => $tier) {
                $hasTarget = isset($tier['target_views']) && $tier['target_views'] !== '';
                $hasReward = isset($tier['reward']) && $tier['reward'] !== '';

                if (!$hasTarget && !$hasReward) {
                    continue;
                }

                if (!$hasTarget || !$hasReward) {
                    $errors["campaigns.$index.tiers.$tierIndex"] = 'Target views dan reward pada setiap tingkat harus diisi berpasangan.';
                    continue;
                }

                $tierReward = (int) $tier['reward'];
                if ($tierReward > (int) $campaign['reward_amount']) {
                    $errors["campaigns.$index.tiers.$tierIndex.reward"] = 'Reward per tingkat tidak boleh melebihi total budget campaign.';
                    continue;
                }

                $tiers[] = [
                    'target_views' => (int) $tier['target_views'],
                    'reward' => $tierReward,
                ];
            }

            if (count($tiers) === 0) {
                $errors["campaigns.$index.tiers"] = 'Minimal satu tingkat target views dan reward harus diisi.';
            }

            usort($tiers, fn ($a, $b) => $a['target_views'] <=> $b['target_views']);
            $normalizedTiers[$index] = $tiers;
        }

        if ($errors !== []) {
            throw ValidationException::withMessages($errors);
        }

        $storedPaths = [];

        try {
            foreach ($campaigns as $campaign) {
                $imagePath = $campaign['image']->store('bounty-images', 'public');
                if (!$imagePath) {
                    throw new \\RuntimeException('Gagal menyimpan salah satu banner campaign.');
                }
                $storedPaths[] = $imagePath;
            }

            [$batch, $createdBounties, $publisher] = DB::transaction(function () use (
                $validated,
                $campaigns,
                $normalizedTiers,
                $totalBudget,
                $storedPaths
            ) {
                $publisher = User::whereKey($validated['publisher_id'])
                    ->where('role', 'publisher')
                    ->lockForUpdate()
                    ->firstOrFail();

                $currentBalance = (int) floor((float) $publisher->wallet_balance);
                if ($currentBalance < $totalBudget) {
                    throw ValidationException::withMessages([
                        'publisher_id' => 'Saldo Publisher tidak mencukupi. Saldo tersedia Rp'
                            . number_format($currentBalance, 0, ',', '.')
                            . ', sedangkan total kebutuhan Rp'
                            . number_format($totalBudget, 0, ',', '.')
                            . '.',
                    ]);
                }

                $batch = CampaignBatch::create([
                    'batch_code' => 'BULK-' . now()->format('YmdHis') . '-' . Str::upper(Str::random(4)),
                    'publisher_id' => $publisher->id,
                    'created_by_admin_id' => auth()->id(),
                    'campaign_count' => count($campaigns),
                    'total_budget' => $totalBudget,
                    'currency' => 'IDR',
                ]);

                $publisher->decrement('wallet_balance', $totalBudget);

                $createdBounties = [];

                foreach ($campaigns as $index => $campaign) {
                    $imagePath = $storedPaths[$index];
                    $isCpm = $campaign['distribution_strategy'] === 'cpm';
                    $rules = $isCpm ? null : ['tiers' => $normalizedTiers[$index]];

                    $bounty = Bounty::create([
                        'publisher_id' => $publisher->id,
                        'campaign_batch_id' => $batch->id,
                        'image_path' => $imagePath,
                        'title' => $campaign['title'],
                        'category' => $campaign['category'],
                        'slug' => Str::slug($campaign['title']) . '-' . Str::lower(Str::random(8)),
                        'description' => $campaign['description'],
                        'source_link' => $campaign['source_link'],
                        'reward_amount' => (int) $campaign['reward_amount'],
                        'remaining_budget' => (int) $campaign['reward_amount'],
                        'distribution_strategy' => $campaign['distribution_strategy'],
                        'rate_per_view' => $isCpm ? $campaign['rate_per_view'] : null,
                        'min_views' => $isCpm ? (int) $campaign['min_views'] : 0,
                        'rules' => $rules,
                        'platform' => $campaign['platform'],
                        'currency' => 'IDR',
                        'winner_count' => 0,
                        'required_hashtags' => $campaign['required_hashtags'] ?? null,
                        'required_mentions' => $campaign['required_mentions'] ?? null,
                        'deadline_at' => $campaign['deadline_at'],
                        'status' => 'pending_review',
                    ]);

                    Transaction::create([
                        'user_id' => $publisher->id,
                        'type' => Transaction::TYPE_BOUNTY_HOLD,
                        'amount' => (int) $campaign['reward_amount'],
                        'currency' => 'IDR',
                        'description' => 'Budget Campaign (Batch ' . $batch->batch_code . '): ' . $campaign['title'],
                        'reference_id' => 'HLD-' . now()->format('Ymd') . '-' . $bounty->id . '-' . Str::upper(Str::random(6)),
                        'status' => 'success',
                    ]);

                    $createdBounties[] = $bounty->load('publisher');
                }

                return [$batch, $createdBounties, $publisher->fresh()];
            }, 3);
        } catch (\\Throwable $exception) {
            if ($storedPaths !== []) {
                Storage::disk('public')->delete($storedPaths);
            }

            throw $exception;
        }

        $admins = User::where('role', 'admin')
            ->where('id', '!=', auth()->id())
            ->get();

        foreach ($createdBounties as $bounty) {
            try {
                $publisher->notify(new MissionActivityNotification($bounty, 'bounty_pending_review'));
            } catch (\Throwable $exception) {
                report($exception);
            }

            foreach ($admins as $admin) {
                try {
                    $admin->notify(new AdminActivityNotification($bounty, 'bounty_pending_review'));
                } catch (\Throwable $exception) {
                    report($exception);
                }
            }
        }

        return redirect()
            ->route('admin.campaigns.bulk.show', $batch)
            ->with(
                'success',
                count($createdBounties) . ' campaign berhasil dibuat. Total Rp'
                    . number_format($totalBudget, 0, ',', '.')
                    . ' telah ditahan dari saldo Publisher dan semua campaign masuk antrean moderasi.'
            );
    }

    public function show(CampaignBatch $batch)
    {
        $this->authorizeAdmin();

        $batch->load(['publisher', 'creator', 'bounties']);

        return view('admin.campaigns.bulk-show', compact('batch'));
    }
}
