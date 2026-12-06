<x-app-layout>
    @php
        $platforms = $pendingBounties->flatMap(fn($bounty) => (array) $bounty->platform)->filter()->unique()->sort()->values();
    @endphp
    <div class="ck-review-page" x-data="{ query: '', platform: '', detail: null, reject: null, reason: '', visible: {{ $pendingBounties->count() }}, matches(row) { return (!this.platform || row.platforms.includes(this.platform)) && (!this.query.trim() || row.search.includes(this.query.trim().toLowerCase())); }, refreshCount() { this.$nextTick(() => { this.visible = [...this.$root.querySelectorAll('[data-review-row]')].filter(row => row.style.display !== 'none').length; }); }, openDetail(data) { this.detail = data; this.$nextTick(() => this.$refs.detailClose.focus()); }, openReject(data) { this.detail = null; this.reject = data; this.reason = ''; this.$nextTick(() => this.$refs.reason.focus()); }, closeDetail() { this.detail = null; }, closeReject() { this.reject = null; } }" x-effect="query; platform; refreshCount()" @keydown.escape.window="if (reject) closeReject(); else if (detail) closeDetail()">
        <div class="ck-review-inner">
            <header class="ck-heading">
                <div>
                    <p class="ck-eyebrow">WORKSPACE / CAMPAIGN</p>
                    <h1>Moderasi Campaign</h1>
                    <p class="ck-subtitle">Tinjau materi, persyaratan dan anggaran sebelum campaign diterbitkan.</p>
                </div>
                <a href="{{ route('admin.dashboard') }}" class="ck-review-button"><i class="fa-solid fa-arrow-left" aria-hidden="true"></i> Dashboard</a>
            </header>

            <section class="ck-review-metrics" aria-label="Ringkasan antrian moderasi">
                <div class="ck-stat"><div class="ck-stat-head"><span>Menunggu review</span><span class="ck-stat-icon {{ $pendingBounties->isNotEmpty() ? 'ck-stat-attention' : '' }}"><i class="fa-regular fa-clock" aria-hidden="true"></i></span></div><div class="ck-stat-value"><strong>{{ number_format($pendingBounties->count(), 0, ',', '.') }}</strong></div><span class="ck-stat-caption">Campaign belum diterbitkan</span></div>
                <div class="ck-stat"><div class="ck-stat-head"><span>Anggaran dalam review</span><span class="ck-stat-icon"><i class="fa-solid fa-wallet" aria-hidden="true"></i></span></div><div class="ck-stat-value"><strong class="ck-review-money">Rp {{ number_format($pendingBounties->sum('remaining_budget'), 0, ',', '.') }}</strong></div><span class="ck-stat-caption">Sisa anggaran campaign dalam antrian</span></div>
                <div class="ck-stat"><div class="ck-stat-head"><span>Publisher dalam antrian</span><span class="ck-stat-icon"><i class="fa-solid fa-users" aria-hidden="true"></i></span></div><div class="ck-stat-value"><strong>{{ number_format($pendingBounties->pluck('publisher_id')->filter()->unique()->count(), 0, ',', '.') }}</strong></div><span class="ck-stat-caption">Publisher unik yang menunggu review</span></div>
            </section>

            <section class="ck-panel ck-review-list">
                <div class="ck-review-list-head">
                    <div><h2>Antrian moderasi</h2><p class="ck-subtitle">Campaign dengan status pending review, terbaru terlebih dahulu.</p></div>
                    <span class="ck-review-tag {{ $pendingBounties->isNotEmpty() ? 'ck-review-pending' : '' }}">{{ $pendingBounties->count() }} pending</span>
                </div>
                <div class="ck-review-toolbar">
                    <label class="ck-review-search"><i class="fa-solid fa-magnifying-glass" aria-hidden="true"></i><input type="search" x-model="query" placeholder="Cari campaign atau publisher..." aria-label="Cari campaign atau publisher"></label>
                    <label class="ck-review-filter"><span class="sr-only">Filter platform</span><select x-model="platform"><option value="">Semua platform</option>@foreach($platforms as $plat)<option value="{{ $plat }}">{{ Str::headline($plat) }}</option>@endforeach</select></label>
                    <button type="button" class="ck-review-button" @click="query = ''; platform = ''"><i class="fa-solid fa-rotate-left" aria-hidden="true"></i> Reset</button>
                </div>
                @if($pendingBounties->isEmpty())
                    <div class="ck-review-empty"><div class="ck-review-empty-icon"><i class="fa-solid fa-check" aria-hidden="true"></i></div><h3>Tidak ada campaign menunggu review</h3><p>Pengajuan baru dari Publisher akan tampil di sini.</p></div>
                @else
                    <div class="ck-review-table-wrap">
                        <table class="ck-review-table">
                            <thead><tr><th>Campaign</th><th>Publisher</th><th>Anggaran &amp; platform</th><th>Deadline</th><th>Aksi</th></tr></thead>
                            <tbody>
                            @foreach($pendingBounties as $bounty)
                                @php
                                    $publisher = $bounty->publisher;
                                    $avatar = $publisher?->avatar_url;
                                    $avatar = $avatar ? (Str::startsWith($avatar, ['https://','http://']) ? $avatar : Storage::url($avatar)) : null;
                                    $source = preg_match('~^https?://~i', (string) $bounty->source_link) ? $bounty->source_link : null;
                                    $image = $bounty->image_url;
                                    $image = preg_match('~^https?://~i', (string) $image) ? $image : null;
                                    $deadline = $bounty->deadline_at?->format('d M Y') ?? 'Tidak ditentukan';
                                    $payload = [
                                        'title' => $bounty->title, 'category' => $bounty->category, 'description' => (string) $bounty->description,
                                        'source' => $source, 'image' => $image, 'publisher' => $publisher?->name ?? 'Publisher tidak tersedia',
                                        'email' => $publisher?->email ?? '—', 'joined' => $publisher?->created_at?->format('d M Y') ?? '—', 'avatar' => $avatar,
                                        'budget' => number_format($bounty->remaining_budget, 0, ',', '.'), 'platforms' => array_values((array) $bounty->platform),
                                        'deadline' => $deadline, 'hashtags' => $bounty->required_hashtags ?: '—', 'mentions' => $bounty->required_mentions ?: '—',
                                        'strategy' => strtolower((string) $bounty->distribution_strategy), 'rate' => number_format($bounty->rate_per_view ?? 0, 2, ',', '.'),
                                        'tiers' => array_values((array) ($bounty->rules['tiers'] ?? [])), 'minViews' => number_format($bounty->actual_min_views, 0, ',', '.'),
                                        'rejectAction' => route('admin.bounties.reject', $bounty->id), 'hasPublisher' => $publisher !== null,
                                    ];
                                    $search = Str::lower(implode(' ', [$bounty->title, $bounty->category, $publisher?->name, $publisher?->email]));
                                    $filterRow = ['search' => $search, 'platforms' => $payload['platforms']];
                                @endphp
                                <tr data-review-row x-show="matches(@js($filterRow))">
                                    <td><div class="ck-review-campaign"><div class="ck-review-thumb">@if($image)<img src="{{ $image }}" alt="" loading="lazy" onerror="this.style.display='none'">@endif<i class="fa-regular fa-image" aria-hidden="true"></i></div><div class="ck-review-text"><strong>{{ $bounty->title }}</strong><span>{{ $bounty->category ?: 'Tanpa kategori' }}</span><span class="ck-review-tag ck-review-pending">Pending review</span></div></div></td>
                                    <td><div class="ck-review-publisher"><span class="ck-review-avatar">{{ mb_substr($payload['publisher'], 0, 1) }}</span><div class="ck-review-text"><strong>{{ $payload['publisher'] }}</strong><span>{{ $payload['email'] }}</span><span>Bergabung {{ $payload['joined'] }}</span></div></div></td>
                                    <td><strong class="ck-review-amount">Rp {{ $payload['budget'] }}</strong><div class="ck-review-platforms">@foreach($payload['platforms'] as $plat)<span class="ck-review-tag">{{ Str::headline($plat) }}</span>@endforeach</div></td>
                                    <td><span class="ck-review-deadline">{{ $deadline }}</span></td>
                                    <td><div class="ck-review-actions">
                                        <button type="button" class="ck-review-button" @click="openDetail(@js($payload))"><i class="fa-regular fa-eye" aria-hidden="true"></i> Detail</button>
                                        @if($publisher)
                                            <form action="{{ route('admin.bounties.approve', $bounty->id) }}" method="POST" onsubmit="return confirm('Yakin ingin menerbitkan campaign ini?')">@csrf<button type="submit" class="ck-review-button ck-review-approve"><i class="fa-solid fa-check" aria-hidden="true"></i> Setujui</button></form>
                                            <button type="button" class="ck-review-button ck-review-reject" @click="openReject(@js($payload))"><i class="fa-solid fa-xmark" aria-hidden="true"></i> Tolak &amp; refund</button>
                                        @endif
                                    </div></td>
                                </tr>
                            @endforeach
                            </tbody>
                        </table>
                    </div>
                    <div x-cloak x-show="visible === 0" class="ck-review-empty"><div class="ck-review-empty-icon"><i class="fa-solid fa-magnifying-glass" aria-hidden="true"></i></div><h3>Campaign tidak ditemukan</h3><p>Coba kata kunci atau platform lain.</p><button type="button" class="ck-review-button" @click="query = ''; platform = ''">Hapus filter</button></div>
                @endif
                <div class="ck-review-list-foot"><span>Menampilkan <strong x-text="visible">{{ $pendingBounties->count() }}</strong> dari {{ $pendingBounties->count() }} campaign</span><span>Data antrian saat halaman dimuat</span></div>
            </section>
        </div>

        <template x-if="detail">
            <div class="ck-review-overlay" @click.self="closeDetail()" role="presentation">
                <section class="ck-review-dialog ck-review-detail" role="dialog" aria-modal="true" aria-labelledby="ck-detail-title">
                    <header class="ck-review-dialog-head"><div><p class="ck-eyebrow">DETAIL MODERASI</p><h2 id="ck-detail-title" x-text="detail.title"></h2><span class="ck-review-tag ck-review-pending">Pending review</span></div><button type="button" class="ck-icon-button" x-ref="detailClose" @click="closeDetail()" aria-label="Tutup detail"><i class="fa-solid fa-xmark" aria-hidden="true"></i></button></header>
                    <div class="ck-review-dialog-body ck-review-detail-grid">
                        <div class="ck-review-detail-main">
                            <template x-if="detail.image"><img class="ck-review-cover" :src="detail.image" alt="Materi campaign" onerror="this.style.display='none'"></template>
                            <article class="ck-review-detail-card"><h3>Instruksi lengkap</h3><p class="ck-review-description" x-text="detail.description || 'Tidak ada deskripsi.'"></p></article>
                            <article class="ck-review-detail-card"><h3>Skema hadiah</h3>
                                <template x-if="detail.strategy === 'cpm'"><div class="ck-review-reward"><span>CPM · rate per view</span><strong x-text="'Rp ' + detail.rate"></strong></div></template>
                                <template x-if="detail.strategy === 'performance_tiered'"><div><p class="ck-subtitle">Performance tiered</p><table class="ck-review-tier"><thead><tr><th>Target views</th><th>Hadiah</th></tr></thead><tbody><template x-for="(tier, index) in detail.tiers" :key="index"><tr><td x-text="Number(tier.target_views).toLocaleString('id-ID')"></td><td x-text="'Rp ' + Number(tier.reward).toLocaleString('id-ID')"></td></tr></template></tbody></table><p class="ck-subtitle" x-show="detail.tiers.length === 0">Belum ada data tier.</p></div></template>
                                <template x-if="!['cpm','performance_tiered'].includes(detail.strategy)"><p class="ck-subtitle" x-text="detail.strategy || 'Skema tidak tersedia'"></p></template>
                            </article>
                            <div class="ck-review-detail-pair"><article class="ck-review-detail-card"><h3>Wajib hashtag</h3><p x-text="detail.hashtags"></p></article><article class="ck-review-detail-card"><h3>Wajib mention</h3><p x-text="detail.mentions"></p></article></div>
                        </div>
                        <aside class="ck-review-detail-side">
                            <article class="ck-review-detail-card"><h3>Anggaran tersisa</h3><strong class="ck-review-detail-money" x-text="'Rp ' + detail.budget"></strong><dl><div><dt>Deadline</dt><dd x-text="detail.deadline"></dd></div><div><dt>Minimum views</dt><dd x-text="detail.minViews"></dd></div><div><dt>Kategori</dt><dd x-text="detail.category || '—'"></dd></div></dl></article>
                            <article class="ck-review-detail-card"><h3>Publisher</h3><div class="ck-review-publisher"><span class="ck-review-avatar"><template x-if="detail.avatar"><img :src="detail.avatar" alt=""></template><template x-if="!detail.avatar"><span x-text="detail.publisher.charAt(0)"></span></template></span><strong x-text="detail.publisher"></strong></div><dl><div><dt>Email</dt><dd x-text="detail.email"></dd></div><div><dt>Bergabung</dt><dd x-text="detail.joined"></dd></div></dl></article>
                            <article class="ck-review-detail-card"><h3>Platform target</h3><div class="ck-review-platforms"><template x-for="plat in detail.platforms" :key="plat"><span class="ck-review-tag" x-text="plat.replaceAll('_', ' ')"></span></template></div></article>
                            <article class="ck-review-detail-card"><h3>Link materi</h3><template x-if="detail.source"><a class="ck-review-source" :href="detail.source" target="_blank" rel="noopener noreferrer"><span>Buka materi sumber</span><i class="fa-solid fa-arrow-up-right-from-square" aria-hidden="true"></i></a></template><p class="ck-subtitle" x-show="!detail.source">Link tidak tersedia atau tidak valid.</p></article>
                        </aside>
                    </div>
                    <footer class="ck-review-dialog-foot"><button type="button" class="ck-review-button" @click="closeDetail()">Tutup</button><button x-show="detail.hasPublisher" type="button" class="ck-review-button ck-review-reject" @click="openReject(detail)">Tolak &amp; refund</button></footer>
                </section>
            </div>
        </template>

        <template x-if="reject">
            <div class="ck-review-overlay" @click.self="closeReject()" role="presentation">
                <section class="ck-review-dialog ck-review-reject-dialog" role="dialog" aria-modal="true" aria-labelledby="ck-reject-title">
                    <header class="ck-review-dialog-head"><div><p class="ck-eyebrow">KONFIRMASI MODERASI</p><h2 id="ck-reject-title">Tolak campaign</h2></div><button type="button" class="ck-icon-button" @click="closeReject()" aria-label="Tutup"><i class="fa-solid fa-xmark" aria-hidden="true"></i></button></header>
                    <form :action="reject.rejectAction" method="POST" onsubmit="return confirm('Tolak campaign dan kembalikan anggaran kepada Publisher?')">
                        @csrf
                        <div class="ck-review-dialog-body"><strong x-text="reject.title"></strong><div class="ck-review-warning"><i class="fa-solid fa-circle-exclamation" aria-hidden="true"></i><p>Penolakan akan mengembalikan sisa anggaran sebesar <strong x-text="'Rp ' + reject.budget"></strong> ke wallet Publisher. Tindakan ini tidak dapat dibatalkan.</p></div><label for="ck-reason">Alasan penolakan (wajib)</label><textarea id="ck-reason" name="reason" x-ref="reason" x-model="reason" rows="4" required minlength="5" placeholder="Jelaskan alasan penolakan kepada Publisher."></textarea></div>
                        <footer class="ck-review-dialog-foot"><button type="button" class="ck-review-button" @click="closeReject()">Batal</button><button type="submit" class="ck-review-button ck-review-danger" :disabled="reason.trim().length < 5">Tolak &amp; refund</button></footer>
                    </form>
                </section>
            </div>
        </template>
    </div>
</x-app-layout>
