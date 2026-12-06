<x-app-layout>
    @php
        $feedCounts = $recentActivities->countBy('status');
        $feedStatuses = ['pending' => 'Menunggu review', 'approved' => 'Disetujui', 'rejected' => 'Ditolak'];
    @endphp
    <div class="ck-review-page ck-monitor-page">
        <div class="ck-review-inner">
            <header class="ck-heading">
                <div><p class="ck-eyebrow">WORKSPACE / MONITORING</p><h1>Monitoring</h1><p class="ck-subtitle">Pantau aktivitas campaign, antrian submission dan indikator risiko.</p></div>
                <a href="{{ route('admin.monitoring') }}" class="ck-pill ck-primary"><i class="fa-solid fa-list-check" aria-hidden="true"></i> Buka antrian review</a>
            </header>
            <section class="ck-metrics" aria-label="Ringkasan monitoring">
                <div class="ck-stat"><div class="ck-stat-head"><span>Campaign aktif</span><span class="ck-stat-icon"><i class="fa-solid fa-bullhorn" aria-hidden="true"></i></span></div><div class="ck-stat-value"><strong>{{ number_format($stats['active_bounties'], 0, ',', '.') }}</strong></div><span class="ck-stat-caption">Campaign sedang berjalan</span></div>
                <a class="ck-stat" href="{{ route('admin.monitoring') }}"><div class="ck-stat-head"><span>Antrian review</span><span class="ck-stat-icon {{ $stats['pending_reviews'] > 0 ? 'ck-stat-attention' : '' }}"><i class="fa-regular fa-clock" aria-hidden="true"></i></span></div><div class="ck-stat-value"><strong>{{ number_format($stats['pending_reviews'], 0, ',', '.') }}</strong><i class="fa-solid fa-chevron-right ck-stat-arrow" aria-hidden="true"></i></div><span class="ck-stat-caption">Submission menunggu review</span></a>
                <div class="ck-stat"><div class="ck-stat-head"><span>Dana escrow aktif</span><span class="ck-stat-icon"><i class="fa-solid fa-wallet" aria-hidden="true"></i></span></div><div class="ck-stat-value"><strong class="ck-review-money">Rp {{ number_format($stats['money_in_escrow'], 0, ',', '.') }}</strong></div><span class="ck-stat-caption">Sisa anggaran campaign aktif</span></div>
                <div class="ck-stat"><div class="ck-stat-head"><span>Reward tercatat</span><span class="ck-stat-icon"><i class="fa-solid fa-coins" aria-hidden="true"></i></span></div><div class="ck-stat-value"><strong class="ck-review-money">Rp {{ number_format($stats['total_paid_reward'], 0, ',', '.') }}</strong></div><span class="ck-stat-caption">Akumulasi hadiah submission approved</span></div>
            </section>
            <section class="ck-monitor-grid">
                <div class="ck-panel ck-monitor-watch">
                    <header class="ck-review-list-head"><div><h2>Watchlist penolakan</h2><p class="ck-subtitle">Campaign dengan tingkat penolakan di atas 50% dan minimal 5 submission.</p></div><span class="ck-review-tag {{ $suspiciousBounties->isNotEmpty() ? 'ck-review-pending' : '' }}">{{ $suspiciousBounties->count() }} ditampilkan</span></header>
                    @if($suspiciousBounties->isEmpty())
                        <div class="ck-review-empty"><div class="ck-review-empty-icon"><i class="fa-solid fa-shield-halved" aria-hidden="true"></i></div><h3>Tidak ada campaign dalam watchlist</h3><p>Belum ada campaign yang memenuhi ambang penolakan tersebut.</p></div>
                    @else
                        <div class="ck-review-table-wrap"><table class="ck-review-table ck-monitor-watch-table"><thead><tr><th>Campaign / Publisher</th><th>Submission</th><th>Ditolak</th><th>Rasio</th><th>Aksi</th></tr></thead><tbody>
                        @foreach($suspiciousBounties as $bounty)
                            <tr><td><div class="ck-review-text"><strong>{{ $bounty->title }}</strong><span>{{ $bounty->publisher?->name ?? 'Publisher tidak tersedia' }}</span></div></td><td>{{ number_format($bounty->submissions_count, 0, ',', '.') }}</td><td>{{ number_format($bounty->rejected_count, 0, ',', '.') }}</td><td><div class="ck-monitor-ratio"><strong>{{ number_format($bounty->rejection_rate, 1, ',', '.') }}%</strong><div aria-hidden="true"><span style="width: {{ min(100, max(0, $bounty->rejection_rate)) }}%"></span></div></div></td><td><a class="ck-review-button" href="{{ route('bounties.show', $bounty->id) }}" target="_blank" rel="noopener noreferrer">Cek <i class="fa-solid fa-arrow-up-right-from-square" aria-hidden="true"></i></a></td></tr>
                        @endforeach
                        </tbody></table></div>
                    @endif
                    <footer class="ck-review-list-foot"><span>Indikator untuk pemeriksaan manual, bukan bukti pelanggaran.</span><span>Maks. 10 campaign</span></footer>
                </div>
                <article class="ck-panel ck-monitor-summary">
                    <header class="ck-panel-heading"><div><h2>Status aktivitas terakhir</h2><p>Distribusi dari {{ $recentActivities->count() }} submission terbaru</p></div><i class="fa-solid fa-chart-simple ck-monitor-muted" aria-hidden="true"></i></header>
                    <div class="ck-monitor-count"><strong>{{ $recentActivities->count() }}</strong><span>Aktivitas tercatat</span></div>
                    <div class="ck-monitor-stack" aria-hidden="true">@foreach($feedCounts as $status => $count)<span class="ck-monitor-segment ck-monitor-{{ in_array($status, ['pending','approved','rejected'], true) ? $status : 'other' }}" style="width: {{ $recentActivities->count() ? $count / $recentActivities->count() * 100 : 0 }}%"></span>@endforeach</div>
                    <div class="ck-monitor-legend">@foreach($feedStatuses as $status => $label)<div><span><i class="ck-monitor-segment ck-monitor-{{ $status }}"></i>{{ $label }}</span><strong>{{ $feedCounts->get($status, 0) }}</strong></div>@endforeach @php($otherCount = $recentActivities->count() - $feedCounts->only(array_keys($feedStatuses))->sum()) @if($otherCount > 0)<div><span><i class="ck-monitor-segment ck-monitor-other"></i>Status lain</span><strong>{{ $otherCount }}</strong></div>@endif</div>
                    <p class="ck-fund-note">Sampel aktivitas terbaru, bukan statistik seluruh submission.</p>
                </article>
            </section>
            <section class="ck-panel ck-review-list" x-data="{ status: 'all' }">
                <header class="ck-review-list-head"><div><h2>Aktivitas submission</h2><p class="ck-subtitle">Pembaruan terakhir dari seluruh pengguna.</p></div><a href="{{ route('admin.monitor.index') }}" class="ck-review-button"><i class="fa-solid fa-arrows-rotate" aria-hidden="true"></i> Muat ulang</a></header>
                <div class="ck-monitor-tabs" aria-label="Filter aktivitas"><button type="button" @click="status = 'all'" :class="{ 'ck-monitor-tab-active': status === 'all' }" :aria-pressed="(status === 'all').toString()">Semua <span>{{ $recentActivities->count() }}</span></button>@foreach($feedStatuses as $key => $label)<button type="button" @click="status = @js($key)" :class="{ 'ck-monitor-tab-active': status === @js($key) }" :aria-pressed="(status === @js($key)).toString()">{{ $label }} <span>{{ $feedCounts->get($key, 0) }}</span></button>@endforeach</div>
                @if($recentActivities->isEmpty())
                    <div class="ck-review-empty"><div class="ck-review-empty-icon"><i class="fa-solid fa-clock-rotate-left" aria-hidden="true"></i></div><h3>Belum ada aktivitas</h3><p>Submission terbaru akan tampil di sini.</p></div>
                @else
                    <div class="ck-review-table-wrap"><table class="ck-review-table ck-monitor-feed-table"><thead><tr><th>Clipper</th><th>Campaign</th><th>Status</th><th>Reward tercatat</th><th>Pembaruan</th></tr></thead><tbody>
                    @foreach($recentActivities as $activity)
                        @php($tone = in_array($activity->status, ['pending','approved','rejected'], true) ? $activity->status : 'other')
                        <tr x-show="status === 'all' || status === @js($activity->status)">
                            <td><div class="ck-review-publisher"><span class="ck-review-avatar">{{ mb_substr($activity->user?->name ?? '?', 0, 1) }}</span><div class="ck-review-text"><strong>{{ $activity->user?->name ?? 'Pengguna tidak tersedia' }}</strong><span>#{{ $activity->id }}</span></div></div></td>
                            <td><div class="ck-review-text"><strong>{{ $activity->bounty?->title ?? 'Campaign tidak tersedia' }}</strong><span>{{ $activity->bounty?->publisher?->name ?? '—' }}</span></div></td>
                            <td><span class="ck-review-tag ck-monitor-status-{{ $tone }}"><i class="fa-solid fa-circle" aria-hidden="true"></i>{{ $feedStatuses[$activity->status] ?? Str::headline($activity->status ?? 'Tidak diketahui') }}</span></td>
                            <td class="ck-review-amount">{{ $activity->status === 'approved' ? 'Rp '.number_format($activity->prize_amount ?? 0, 0, ',', '.') : '—' }}</td>
                            <td><div class="ck-review-text"><strong>{{ $activity->updated_at?->format('d M Y, H:i') ?? '—' }}</strong><span>{{ $activity->updated_at?->diffForHumans() ?? '' }}</span></div></td>
                        </tr>
                    @endforeach
                    </tbody></table></div>
                    @foreach($feedStatuses as $key => $label) @if($feedCounts->get($key, 0) === 0)<div x-cloak x-show="status === @js($key)" class="ck-review-empty"><h3>Tidak ada aktivitas dengan status ini</h3><p>Pilih Semua untuk melihat aktivitas lainnya.</p></div>@endif @endforeach
                @endif
                <footer class="ck-review-list-foot"><span>Maks. 15 aktivitas terbaru · saat halaman dimuat</span><span>{{ now()->format('d M Y, H:i') }}</span></footer>
            </section>
        </div>
    </div>
</x-app-layout>
