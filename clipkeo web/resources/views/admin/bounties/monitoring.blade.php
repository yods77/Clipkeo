<x-app-layout>
    <div class="ck-review-page ck-monitor-page"><div class="ck-review-inner">
        <header class="ck-heading"><div><p class="ck-eyebrow">MONITORING / SUBMISSION</p><h1>Antrian review submission</h1><p class="ck-subtitle">Pantau video yang menunggu pemeriksaan Publisher, dari yang paling lama.</p></div><a href="{{ route('admin.monitor.index') }}" class="ck-review-button"><i class="fa-solid fa-arrow-left" aria-hidden="true"></i> Monitoring</a></header>
        <section class="ck-review-metrics" aria-label="Ringkasan antrian">
            <div class="ck-stat"><div class="ck-stat-head"><span>Total antrian</span><span class="ck-stat-icon {{ $pendingSubmissions->total() > 0 ? 'ck-stat-attention' : '' }}"><i class="fa-regular fa-clock" aria-hidden="true"></i></span></div><div class="ck-stat-value"><strong>{{ number_format($pendingSubmissions->total(), 0, ',', '.') }}</strong></div><span class="ck-stat-caption">Submission berstatus pending</span></div>
            <div class="ck-stat"><div class="ck-stat-head"><span>Ditampilkan</span><span class="ck-stat-icon"><i class="fa-solid fa-list" aria-hidden="true"></i></span></div><div class="ck-stat-value"><strong>{{ $pendingSubmissions->count() }}</strong></div><span class="ck-stat-caption">Halaman {{ $pendingSubmissions->currentPage() }} dari {{ $pendingSubmissions->lastPage() }}</span></div>
            <div class="ck-stat"><div class="ck-stat-head"><span>Ambang takeover</span><span class="ck-stat-icon"><i class="fa-solid fa-stopwatch" aria-hidden="true"></i></span></div><div class="ck-stat-value"><strong>5 menit</strong></div><span class="ck-stat-caption">Sesuai aturan tampilan yang sudah ada</span></div>
        </section>
        <section class="ck-panel ck-review-list">
            <header class="ck-review-list-head"><div><h2>Submission menunggu review</h2><p class="ck-subtitle">Periksa bukti video sebelum membuka review Admin.</p></div><a href="{{ request()->url() }}" class="ck-review-button"><i class="fa-solid fa-arrows-rotate" aria-hidden="true"></i> Muat ulang</a></header>
            @if($pendingSubmissions->isEmpty())
                <div class="ck-review-empty"><div class="ck-review-empty-icon"><i class="fa-solid fa-check" aria-hidden="true"></i></div><h3>Tidak ada submission pada halaman ini</h3><p>Submission pending akan tampil dalam antrian.</p></div>
            @else
                <div class="ck-review-table-wrap"><table class="ck-review-table ck-monitor-queue-table"><thead><tr><th>Waktu submit</th><th>Campaign / Publisher</th><th>Clipper</th><th>Bukti tayang</th><th>Durasi menunggu</th><th>Aksi</th></tr></thead><tbody>
                @foreach($pendingSubmissions as $sub)
                    @php
                        $minutes = max(0, (int) ($sub->created_at?->diffInMinutes(now()) ?? 0));
                        $video = $sub->video_url ?: $sub->link;
                        $validVideo = preg_match('~^https?://~i', (string) $video);
                        $host = strtolower((string) parse_url((string) $video, PHP_URL_HOST));
                        $platform = match(true) { Str::contains($host, 'tiktok') => 'TikTok', Str::contains($host, 'instagram') => 'Instagram', Str::contains($host, 'youtu') => 'YouTube', default => 'Video' };
                    @endphp
                    <tr>
                        <td><div class="ck-review-text"><strong>{{ $sub->created_at?->format('d M Y') ?? '—' }}</strong><span>{{ $sub->created_at?->format('H:i') ?? '' }}</span></div></td>
                        <td><div class="ck-review-text"><strong>{{ $sub->bounty?->title ?? 'Campaign tidak tersedia' }}</strong><span>{{ $sub->bounty?->publisher?->name ?? 'Publisher tidak tersedia' }}</span></div></td>
                        <td><div class="ck-review-publisher"><span class="ck-review-avatar">{{ mb_substr($sub->user?->name ?? '?', 0, 1) }}</span><div class="ck-review-text"><strong>{{ $sub->user?->name ?? 'Clipper tidak tersedia' }}</strong><span>{{ $sub->user?->email ?? '—' }}</span></div></div></td>
                        <td>@if($validVideo)<a href="{{ $video }}" target="_blank" rel="noopener noreferrer" class="ck-review-button">Cek video <i class="fa-solid fa-arrow-up-right-from-square" aria-hidden="true"></i></a><div class="ck-review-platforms"><span class="ck-review-tag">{{ $platform }}</span></div>@else<span class="ck-subtitle">Link tidak tersedia</span>@endif</td>
                        <td><span class="ck-review-tag {{ $minutes >= 5 ? 'ck-review-pending' : '' }}">{{ $sub->created_at?->diffForHumans() ?? '—' }}</span></td>
                        <td>@if($minutes >= 5 && $sub->bounty && $sub->user)<a href="{{ route('admin.submission.takeover.view', $sub->id) }}" class="ck-review-button ck-review-approve">Review &amp; takeover</a>@elseif($minutes >= 5)<span class="ck-subtitle">Data terkait tidak tersedia</span>@else<span class="ck-subtitle">Tunggu {{ 5 - $minutes }} menit lagi</span>@endif</td>
                    </tr>
                @endforeach
                </tbody></table></div>
            @endif
            <footer class="ck-review-list-foot"><span>{{ $pendingSubmissions->firstItem() ?? 0 }}–{{ $pendingSubmissions->lastItem() ?? 0 }} dari {{ $pendingSubmissions->total() }} submission</span><div class="ck-monitor-pagination">@if($pendingSubmissions->onFirstPage())<span class="ck-review-button ck-pagination-disabled">Sebelumnya</span>@else<a class="ck-review-button" href="{{ $pendingSubmissions->previousPageUrl() }}">Sebelumnya</a>@endif<span>{{ $pendingSubmissions->currentPage() }} / {{ $pendingSubmissions->lastPage() }}</span>@if($pendingSubmissions->hasMorePages())<a class="ck-review-button" href="{{ $pendingSubmissions->nextPageUrl() }}">Berikutnya</a>@else<span class="ck-review-button ck-pagination-disabled">Berikutnya</span>@endif</div></footer>
        </section>
    </div></div>
</x-app-layout>
