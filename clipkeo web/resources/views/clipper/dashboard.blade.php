<x-app-layout>
    @php
        $creator = auth()->user();
        $currentBadge = $creator->getCurrentBadge();
        $badgeImage = basename($currentBadge?->icon_url ?: 'bronze_medal.png');
        $progress = max(0, min(100, (float) $creator->getReputationProgress()));
        $search = request('search');
        $search = is_string($search) ? $search : '';
        $tools = [
            ['route'=>'submissions.my','title'=>'Submission saya','desc'=>'Lacak status video','icon'=>'fa-clapperboard'],
            ['route'=>'linked-accounts.index','title'=>'Akun media sosial','desc'=>'Kelola akun creator','icon'=>'fa-link'],
            ['route'=>'leaderboard','title'=>'Leaderboard','desc'=>'Jelajahi peringkat XP','icon'=>'fa-trophy'],
            ['route'=>'payout-methods.index','title'=>'Rekening bank','desc'=>'Atur metode pencairan','icon'=>'fa-building-columns'],
        ];
    @endphp
    <div class="ck-creator-page" x-data="{ detail: null, openDetail(payload, el) { this.detail = payload; this.trigger = el; this.$nextTick(() => this.$refs.closeDetail?.focus()); }, closeDetail() { this.detail = null; this.$nextTick(() => this.trigger?.focus()); }, trigger: null }" @keydown.escape.window="if (detail) closeDetail()">
        <header class="ck-creator-heading">
            <div><div class="ck-creator-kicker"><span></span> CREATOR HUB</div><h1>Halo, {{ explode(' ', trim($creator->name ?: 'Creator'))[0] }}<span class="ck-creator-lime">.</span></h1><p>Temukan campaign, buat konten, dan kembangkan penghasilanmu.</p></div>
            <a class="ck-creator-button ck-creator-primary" href="{{ route('bounties.index') }}">Jelajahi campaign <i class="fa-solid fa-arrow-up-right-from-square" aria-hidden="true"></i></a>
        </header>

        <section class="ck-creator-overview" aria-label="Ringkasan akun">
            <article class="ck-creator-wallet">
                <div class="ck-creator-wallet-top"><span><i class="fa-solid fa-wallet" aria-hidden="true"></i> Saldo tersedia</span><span class="ck-creator-wallet-currency">IDR</span></div>
                <strong>Rp {{ number_format($creator->wallet_balance ?? 0,0,',','.') }}</strong>
                <p>Saldo dompet yang tercatat saat ini</p>
                <div class="ck-creator-wallet-actions"><a class="ck-creator-button ck-creator-wallet-cta" href="{{ route('withdrawals.create') }}">Tarik dana <i class="fa-solid fa-arrow-up-right-from-square" aria-hidden="true"></i></a><a class="ck-creator-button ck-creator-wallet-secondary" href="{{ route('wallet.index') }}">Riwayat wallet</a></div>
            </article>
            <article class="ck-creator-panel ck-creator-level">
                <div class="ck-creator-panel-head"><span>Creator level</span><i class="fa-solid fa-trophy" aria-hidden="true"></i></div>
                <div class="ck-creator-level-main"><img src="{{ asset('badges/'.$badgeImage) }}" alt="" onerror="this.onerror=null;this.src='{{ asset('badges/bronze_medal.png') }}'"><div><strong>{{ $currentBadge?->name ?? 'Bronze Clipper' }}</strong><p>{{ number_format($creator->reputation_points ?? 0,0,',','.') }} XP</p></div></div>
                <div class="ck-creator-progress-label"><span>Progress level</span><strong>{{ number_format($progress,0,',','.') }}%</strong></div>
                <div class="ck-creator-progress" role="progressbar" aria-label="Progress reputasi" aria-valuenow="{{ $progress }}" aria-valuemin="0" aria-valuemax="100"><span style="width:{{ $progress }}%"></span></div>
                <a class="ck-creator-text-link" href="{{ route('leaderboard') }}">Lihat leaderboard <i class="fa-solid fa-chevron-right" aria-hidden="true"></i></a>
            </article>
            <article class="ck-creator-panel ck-creator-activity">
                <div class="ck-creator-panel-head"><span>Aktivitas saya</span><i class="fa-solid fa-clapperboard" aria-hidden="true"></i></div>
                <div class="ck-creator-activity-item"><div><strong>{{ number_format($totalSubmissions ?? 0,0,',','.') }}</strong><span>Total submission</span></div><a href="{{ route('submissions.my') }}" aria-label="Lihat submission"><i class="fa-solid fa-arrow-right" aria-hidden="true"></i></a></div>
                <div class="ck-creator-activity-item"><div><strong>{{ $mySocials->count() }}</strong><span>Akun sosial terhubung</span></div><a href="{{ route('linked-accounts.index') }}" aria-label="Kelola akun sosial"><i class="fa-solid fa-arrow-right" aria-hidden="true"></i></a></div>
            </article>
        </section>

        <section class="ck-creator-section" aria-label="Campaign terbaru">
            <div class="ck-creator-section-head"><div><div class="ck-creator-kicker">DISCOVER</div><h2>Explore campaign</h2><p>Campaign aktif terbaru yang bisa kamu pelajari.</p></div><a class="ck-creator-text-link" href="{{ route('bounties.index') }}">Lihat semua campaign <i class="fa-solid fa-arrow-right" aria-hidden="true"></i></a></div>
            <form class="ck-creator-search" action="{{ route('dashboard') }}" method="GET"><label><i class="fa-solid fa-magnifying-glass" aria-hidden="true"></i><input type="search" name="search" value="{{ $search }}" placeholder="Cari campaign, kategori atau publisher" aria-label="Cari campaign"></label><button class="ck-creator-button" type="submit">Cari</button>@if($search !== '')<a class="ck-creator-button" href="{{ route('dashboard') }}">Reset</a>@endif</form>
            <div class="ck-creator-campaign-grid">
                @forelse($latestBounties as $bounty)
                    @php
                        $strategy = strtolower((string)$bounty->distribution_strategy);
                        $minViews = (int)$bounty->actual_min_views;
                        $tiers = array_values((array)($bounty->rules['tiers'] ?? []));
                        $budget = (float)$bounty->reward_amount;
                        $remaining = (float)$bounty->remaining_budget;
                        $share = $budget > 0 ? max(0,min(100,$remaining/$budget*100)) : 0;
                        $source = preg_match('~^https?://~i',(string)$bounty->source_link) ? $bounty->source_link : null;
                        $platforms = array_values(array_filter((array)$bounty->platform,'is_string'));
                        $rawData = ['id'=>$bounty->id,'platform'=>$platforms,'required_hashtags'=>$bounty->required_hashtags,'required_mentions'=>$bounty->required_mentions,'slug'=>$bounty->slug,'unique_code'=>'CS-'.date('Y').'-'.strtoupper(substr(md5($bounty->id.auth()->id()),0,6))];
                        $detail = ['id'=>$bounty->id,'title'=>$bounty->title,'category'=>$bounty->category ?: 'Campaign','description'=>(string)$bounty->description,'publisher'=>$bounty->publisher?->name ?? 'Publisher','image'=>$bounty->image_url,'source'=>$source,'deadline'=>$bounty->deadline_at?->format('d M Y') ?? 'Tidak ditentukan','platforms'=>$platforms,'minViews'=>$minViews,'budget'=>number_format($budget,0,',','.'),'remaining'=>number_format($remaining,0,',','.'),'strategy'=>$strategy,'rate'=>number_format($bounty->rate_per_view ?? 0,2,',','.'),'tiers'=>$tiers,'hashtags'=>$bounty->required_hashtags ?: '—','mentions'=>$bounty->required_mentions ?: '—','rawData'=>$rawData];
                    @endphp
                    <article class="ck-creator-campaign">
                        <button type="button" class="ck-creator-cover" @click="openDetail(@js($detail),$el)" aria-label="Lihat campaign {{ $bounty->title }}">
                            <div class="ck-creator-cover-fallback"><i class="fa-solid fa-clapperboard" aria-hidden="true"></i></div>
                            @if($bounty->image_url)<img src="{{ $bounty->image_url }}" alt="" loading="lazy" onerror="this.style.display='none'">@endif
                            <span class="ck-creator-cover-tag">{{ $detail['category'] }}</span>
                        </button>
                        <div class="ck-creator-campaign-body">
                            <span class="ck-creator-publisher">{{ $detail['publisher'] }}</span><h3>{{ $bounty->title }}</h3>
                            <div class="ck-creator-platforms">@foreach($platforms as $plat)<span><i class="{{ match(true) { str_contains(strtolower($plat),'tiktok')=>'fa-brands fa-tiktok',str_contains(strtolower($plat),'instagram')=>'fa-brands fa-instagram',str_contains(strtolower($plat),'youtube')=>'fa-brands fa-youtube',default=>'fa-solid fa-globe' } }}" aria-hidden="true"></i>{{ Str::headline($plat) }}</span>@endforeach</div>
                            <div class="ck-creator-campaign-budget"><span>Sisa anggaran campaign</span><strong>Rp {{ $detail['remaining'] }}</strong><div class="ck-creator-progress" aria-hidden="true"><span style="width:{{ $share }}%"></span></div><div class="ck-creator-progress-label"><span>{{ number_format($share,0,',','.') }}% tersisa</span><span>Min. {{ number_format($minViews,0,',','.') }} views</span></div></div>
                            <button type="button" class="ck-creator-button ck-creator-campaign-cta" @click="openDetail(@js($detail),$el)">Lihat detail <i class="fa-solid fa-arrow-right" aria-hidden="true"></i></button>
                        </div>
                    </article>
                @empty
                    <div class="ck-creator-panel ck-creator-empty"><i class="fa-solid fa-compass" aria-hidden="true"></i><h3>Belum ada campaign yang ditemukan</h3><p>Jelajahi marketplace atau coba kata kunci lain.</p><a class="ck-creator-button" href="{{ route('bounties.index') }}">Buka marketplace</a></div>
                @endforelse
            </div>
        </section>

        <section class="ck-creator-section">
            <div class="ck-creator-section-head"><div><h2>Creator tools</h2><p>Akses fitur yang kamu butuhkan.</p></div></div>
            <div class="ck-creator-tools">@foreach($tools as $tool)<a class="ck-creator-panel ck-creator-tool" href="{{ route($tool['route']) }}"><span class="ck-creator-tool-icon"><i class="fa-solid {{ $tool['icon'] }}" aria-hidden="true"></i></span><span><strong>{{ $tool['title'] }}</strong><small>{{ $tool['desc'] }}</small></span><i class="fa-solid fa-chevron-right" aria-hidden="true"></i></a>@endforeach</div>
        </section>

        <section class="ck-creator-panel ck-creator-withdrawals">
            <div class="ck-creator-section-head"><div><h2>Penarikan terbaru</h2><p>Hingga lima permintaan pencairan terakhir.</p></div><a class="ck-creator-text-link" href="{{ route('wallet.index') }}">Riwayat transaksi <i class="fa-solid fa-arrow-right" aria-hidden="true"></i></a></div>
            @forelse($withdrawals as $wd)
                @php
                    $state = match($wd->status) { 'pending'=>'Pending', 'processing'=>'Diproses', 'completed'=>'Selesai', 'rejected'=>'Ditolak', 'failed'=>'Gagal', default=>Str::headline($wd->status ?? 'Tidak diketahui') };
                    $tone = match($wd->status) { 'pending','processing'=>'pending', 'completed'=>'approved', 'failed','rejected'=>'rejected', default=>'other' };
                @endphp
                <div class="ck-creator-withdraw-row"><span class="ck-creator-tool-icon"><i class="fa-solid fa-arrow-up" aria-hidden="true"></i></span><div><strong>Penarikan dana</strong><small>{{ $wd->created_at?->format('d M Y, H:i') ?? '—' }}</small>@if($wd->status === 'rejected' && $wd->rejection_reason)<small>{{ $wd->rejection_reason }}</small>@endif</div><strong>Rp {{ number_format($wd->amount_final ?? 0,0,',','.') }}</strong><span class="ck-review-tag ck-monitor-status-{{ $tone }}">{{ $state }}</span></div>
            @empty
                <div class="ck-creator-empty"><i class="fa-solid fa-wallet" aria-hidden="true"></i><h3>Belum ada penarikan</h3><p>Riwayat pencairanmu akan tampil di sini.</p></div>
            @endforelse
        </section>
        <footer class="ck-creator-footer"><span>Clipkeo Creator Hub</span><span>© {{ date('Y') }} Clipkeo</span></footer>

        <template x-if="detail">
            <div class="ck-review-overlay" @click.self="closeDetail()">
                <section class="ck-review-dialog ck-review-detail" role="dialog" aria-modal="true" aria-labelledby="ck-creator-detail-title">
                    <header class="ck-review-dialog-head"><div><p class="ck-eyebrow" x-text="detail.category"></p><h2 id="ck-creator-detail-title" x-text="detail.title"></h2><p class="ck-subtitle" x-text="detail.publisher"></p></div><button class="ck-icon-button" type="button" x-ref="closeDetail" @click="closeDetail()" aria-label="Tutup"><i class="fa-solid fa-xmark" aria-hidden="true"></i></button></header>
                    <div class="ck-review-dialog-body ck-review-detail-grid">
                        <div class="ck-review-detail-main"><template x-if="detail.image"><img class="ck-review-cover" :src="detail.image" alt="Cover campaign" onerror="this.style.display='none'"></template><article class="ck-review-detail-card"><h3>Instruksi lengkap</h3><p class="ck-review-description" x-text="detail.description || 'Tidak ada deskripsi.'"></p></article>
                            <article class="ck-review-detail-card"><h3>Skema hadiah</h3><template x-if="detail.strategy === 'cpm'"><div class="ck-review-reward"><span>Rate per view</span><strong x-text="'Rp ' + detail.rate"></strong></div></template><template x-if="detail.strategy === 'performance_tiered'"><div><table class="ck-review-tier"><thead><tr><th>Target views</th><th>Hadiah</th></tr></thead><tbody><template x-for="(tier,index) in detail.tiers" :key="index"><tr><td x-text="Number(tier.target_views).toLocaleString('id-ID')"></td><td x-text="'Rp ' + Number(tier.reward).toLocaleString('id-ID')"></td></tr></template></tbody></table></div></template></article>
                        </div>
                        <aside class="ck-review-detail-side"><article class="ck-review-detail-card"><h3>Sisa anggaran</h3><strong class="ck-review-detail-money" x-text="'Rp ' + detail.remaining"></strong><dl><div><dt>Total anggaran</dt><dd x-text="'Rp ' + detail.budget"></dd></div><div><dt>Minimum views</dt><dd x-text="Number(detail.minViews).toLocaleString('id-ID')"></dd></div><div><dt>Deadline</dt><dd x-text="detail.deadline"></dd></div></dl></article><article class="ck-review-detail-card"><h3>Platform target</h3><div class="ck-review-platforms"><template x-for="(plat,index) in detail.platforms" :key="index"><span class="ck-review-tag" x-text="plat"></span></template></div></article><article class="ck-review-detail-card"><h3>Hashtag &amp; mention</h3><p x-text="detail.hashtags"></p><p x-text="detail.mentions"></p></article><article class="ck-review-detail-card"><h3>Materi campaign</h3><template x-if="detail.source"><a class="ck-review-source" :href="detail.source" target="_blank" rel="noopener noreferrer">Ambil materi <i class="fa-solid fa-arrow-up-right-from-square" aria-hidden="true"></i></a></template><p class="ck-subtitle" x-show="!detail.source">Link materi tidak tersedia.</p></article></aside>
                    </div>
                    <footer class="ck-review-dialog-foot"><button type="button" class="ck-creator-button" @click="closeDetail()">Tutup</button><button type="button" class="ck-creator-button ck-creator-primary" @click="$dispatch('set-bounty-data',{id:detail.id,min:detail.minViews,detail:detail.rawData}); closeDetail()">Kirim submission <i class="fa-solid fa-arrow-right" aria-hidden="true"></i></button></footer>
                </section>
            </div>
        </template>
        <div class="ck-creator-legacy-submission"><x-modal-submission :mySocials="$mySocials" /></div>
    </div>
</x-app-layout>
