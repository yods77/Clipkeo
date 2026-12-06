<x-app-layout>
    @php
        $typeLabels = [
            'deposit' => 'Deposit', 'withdrawal' => 'Penarikan', 'bounty_hold' => 'Dana campaign',
            'bounty_prize' => 'Hadiah campaign', 'bounty_refund' => 'Refund campaign',
            'withdrawal_refund' => 'Refund penarikan', 'platform_fee' => 'Biaya platform',
            'reward' => 'Hadiah misi (legacy)', 'payout' => 'Payout (legacy)', 'refund' => 'Refund (legacy)',
        ];
        $statusLabels = ['success' => 'Sukses', 'pending' => 'Pending', 'processing' => 'Diproses', 'failed' => 'Gagal', 'rejected' => 'Ditolak'];
        $selectedStatus = request('status');
        $filtered = request()->anyFilled(['search', 'type', 'status', 'start_date', 'end_date']);
        $counts = $ledgerGroups->groupBy('status')->map(fn($rows) => (int) $rows->sum('record_count'));
        $successRows = $ledgerGroups->where('status', 'success');
        $metrics = [
            ['label' => 'Deposit tercatat sukses', 'type' => 'deposit', 'icon' => 'fa-arrow-down', 'caption' => 'Nominal deposit pada ledger'],
            ['label' => 'Penarikan tercatat sukses', 'type' => 'withdrawal', 'icon' => 'fa-arrow-up', 'caption' => 'Nominal withdrawal pada ledger'],
            ['label' => 'Biaya platform tercatat sukses', 'type' => 'platform_fee', 'icon' => 'fa-coins', 'caption' => 'Nominal fee pada ledger'],
        ];
    @endphp
    <div class="ck-review-page ck-finance-page" x-data="{ detail: null, trigger: null, openDetail(payload, button) { this.trigger = button; this.detail = payload; this.$nextTick(() => this.$refs.closeDetail.focus()); }, closeDetail() { this.detail = null; this.$nextTick(() => this.trigger?.focus()); } }" @keydown.escape.window="if(detail) closeDetail()">
        <div class="ck-review-inner">
            <header class="ck-heading">
                <div><p class="ck-eyebrow">WORKSPACE / FINANCE</p><h1>Keuangan</h1><p class="ck-subtitle">Pantau ledger platform, status pembayaran dan riwayat transaksi pengguna.</p></div>
                <a class="ck-pill ck-primary" href="{{ route('admin.dashboard') }}#withdrawals"><i class="fa-solid fa-list-check" aria-hidden="true"></i> Antrian penarikan</a>
            </header>

            <div class="ck-finance-scope"><div><i class="fa-solid fa-filter" aria-hidden="true"></i><strong>{{ $filtered ? 'Ringkasan sesuai filter' : 'Ringkasan seluruh riwayat' }}</strong><span>Data ledger · bukan saldo bank atau Xendit</span></div><span class="ck-period">IDR</span></div>
            <section class="ck-metrics ck-finance-metrics" aria-label="Ringkasan ledger">
                <div class="ck-stat"><div class="ck-stat-head"><span>Total transaksi</span><span class="ck-stat-icon"><i class="fa-solid fa-receipt" aria-hidden="true"></i></span></div><div class="ck-stat-value"><strong>{{ number_format($transactions->total(), 0, ',', '.') }}</strong></div><span class="ck-stat-caption">Seluruh status sesuai filter</span></div>
                @foreach($metrics as $metric)
                    @php
                        $rows = $successRows->where('type', $metric['type']);
                    @endphp
                    <div class="ck-stat"><div class="ck-stat-head"><span>{{ $metric['label'] }}</span><span class="ck-stat-icon"><i class="fa-solid {{ $metric['icon'] }}" aria-hidden="true"></i></span></div><div class="ck-stat-value"><strong class="ck-finance-money">Rp {{ number_format($rows->sum('amount_total'), 0, ',', '.') }}</strong></div><span class="ck-stat-caption">{{ number_format($rows->sum('record_count'), 0, ',', '.') }} transaksi sukses</span></div>
                @endforeach
            </section>

            <section class="ck-panel ck-finance-status" aria-label="Distribusi status transaksi">
                <div class="ck-panel-heading"><div><h2>Status transaksi</h2><p>Jumlah entri ledger berdasarkan status, sesuai filter aktif.</p></div><span class="ck-period">{{ $filtered ? 'Difilter' : 'Semua riwayat' }}</span></div>
                @php
                    $statusGroups = [
                        ['label'=>'Sukses','count'=>$counts->get('success',0),'tone'=>'approved'],
                        ['label'=>'Pending / diproses','count'=>$counts->get('pending',0)+$counts->get('processing',0),'tone'=>'pending'],
                        ['label'=>'Gagal / ditolak','count'=>$counts->get('failed',0)+$counts->get('rejected',0),'tone'=>'rejected'],
                    ];
                    $otherCount = (int) $ledgerGroups->sum('record_count') - array_sum(array_column($statusGroups, 'count'));
                    if ($otherCount > 0) $statusGroups[] = ['label'=>'Status lain','count'=>$otherCount,'tone'=>'other'];
                    $groupTotal = (int) $ledgerGroups->sum('record_count');
                @endphp
                <div class="ck-monitor-stack" aria-hidden="true">@foreach($statusGroups as $group)<span class="ck-monitor-segment ck-monitor-{{ $group['tone'] }}" style="width: {{ $groupTotal > 0 ? $group['count'] / $groupTotal * 100 : 0 }}%"></span>@endforeach</div>
                <div class="ck-finance-legend">@foreach($statusGroups as $group)<div><span><i class="ck-monitor-segment ck-monitor-{{ $group['tone'] }}"></i>{{ $group['label'] }}</span><strong>{{ number_format($group['count'], 0, ',', '.') }}</strong></div>@endforeach</div>
            </section>

            <section class="ck-panel ck-review-list">
                <header class="ck-review-list-head"><div><h2>Riwayat transaksi</h2><p class="ck-subtitle">Catatan transaksi seluruh pengguna, terbaru terlebih dahulu.</p></div><span class="ck-review-tag">{{ number_format($transactions->total(), 0, ',', '.') }} entri</span></header>
                <form action="{{ route('wallet.index') }}" method="GET" class="ck-finance-filters">
                    <label class="ck-finance-field ck-finance-search"><span>Pencarian</span><div><i class="fa-solid fa-magnifying-glass" aria-hidden="true"></i><input type="search" name="search" value="{{ request('search') }}" placeholder="Kode ref, nama, keterangan"></div></label>
                    <label class="ck-finance-field"><span>Jenis transaksi</span><select name="type"><option value="">Semua jenis</option>@foreach($typeLabels as $value => $label)<option value="{{ $value }}" @selected(request('type') === $value)>{{ $label }}</option>@endforeach</select></label>
                    <label class="ck-finance-field"><span>Status</span><select name="status"><option value="">Semua status</option>@foreach($statusLabels as $value => $label)<option value="{{ $value }}" @selected($selectedStatus === $value)>{{ $label }}</option>@endforeach</select></label>
                    <label class="ck-finance-field"><span>Dari tanggal</span><input type="date" name="start_date" value="{{ request('start_date') }}"></label>
                    <label class="ck-finance-field"><span>Sampai tanggal</span><input type="date" name="end_date" value="{{ request('end_date') }}"></label>
                    <div class="ck-finance-filter-actions"><button type="submit" class="ck-review-button ck-review-approve"><i class="fa-solid fa-filter" aria-hidden="true"></i> Terapkan</button><a href="{{ route('wallet.index') }}" class="ck-review-button" title="Reset filter" aria-label="Reset filter"><i class="fa-solid fa-rotate-left" aria-hidden="true"></i> Reset</a></div>
                </form>
                @if($transactions->isEmpty())
                    <div class="ck-review-empty"><div class="ck-review-empty-icon"><i class="fa-solid fa-receipt" aria-hidden="true"></i></div><h3>Transaksi tidak ditemukan</h3><p>Sesuaikan filter atau muat ulang seluruh riwayat.</p><a href="{{ route('wallet.index') }}" class="ck-review-button">Hapus filter</a></div>
                @else
                    <div class="ck-review-table-wrap"><table class="ck-review-table ck-finance-table"><thead><tr><th>Transaksi / referensi</th><th>Pengguna</th><th>Tanggal</th><th>Status</th><th class="ck-finance-numeric">Nominal (IDR)</th><th>Aksi</th></tr></thead><tbody>
                    @foreach($transactions as $trx)
                        @php
                            $type = $typeLabels[$trx->type] ?? Str::headline($trx->type ?? 'Tidak diketahui');
                            $status = $statusLabels[$trx->status] ?? Str::headline($trx->status ?? 'Tidak diketahui');
                            $tone = match($trx->status) { 'success' => 'approved', 'pending','processing' => 'pending', 'failed','rejected' => 'rejected', default => 'other' };
                            $date = $trx->created_at ? \Carbon\Carbon::parse($trx->created_at) : null;
                            $amount = 'Rp '.number_format($trx->amount ?? 0, 0, ',', '.');
                            $payload = ['reference' => $trx->reference_id ?? '—', 'type' => $type, 'status' => $status, 'tone' => $tone, 'name' => $trx->user?->name ?? 'Pengguna tidak tersedia', 'role' => $trx->user?->role ?? '—', 'amount' => $amount, 'description' => $trx->description ?? '—', 'created' => $date?->format('d M Y, H:i') ?? '—', 'paid' => $trx->paid_at?->format('d M Y, H:i') ?? '—'];
                        @endphp
                        <tr>
                            <td><div class="ck-finance-transaction"><span class="ck-stat-icon"><i class="fa-solid {{ match($trx->type) { 'deposit'=>'fa-arrow-down', 'withdrawal'=>'fa-arrow-up', 'platform_fee'=>'fa-coins', default=>'fa-receipt' } }}" aria-hidden="true"></i></span><div class="ck-review-text"><strong>{{ $type }}</strong><span class="ck-finance-ref">{{ $trx->reference_id ?? '—' }}</span><span title="{{ $trx->description }}">{{ Str::limit($trx->description ?? '—', 55) }}</span></div></div></td>
                            <td><div class="ck-review-publisher"><span class="ck-review-avatar">{{ mb_substr($payload['name'],0,1) }}</span><div class="ck-review-text"><strong>{{ $payload['name'] }}</strong><span>{{ Str::headline($payload['role']) }}</span></div></div></td>
                            <td><div class="ck-review-text"><strong>{{ $date?->format('d M Y') ?? '—' }}</strong><span>{{ $date?->format('H:i') ?? '' }}</span></div></td>
                            <td><span class="ck-review-tag ck-monitor-status-{{ $tone }}"><i class="fa-solid fa-circle" aria-hidden="true"></i> {{ $status }}</span></td>
                            <td class="ck-finance-numeric"><strong class="ck-review-amount {{ in_array($trx->status,['failed','rejected'],true) ? 'ck-finance-failed' : '' }}">{{ $amount }}</strong></td>
                            <td><button type="button" class="ck-review-button" @click="openDetail(@js($payload), $el)"><i class="fa-regular fa-eye" aria-hidden="true"></i> Detail</button></td>
                        </tr>
                    @endforeach
                    </tbody></table></div>
                @endif
                <footer class="ck-review-list-foot"><span>{{ $transactions->firstItem() ?? 0 }}–{{ $transactions->lastItem() ?? 0 }} dari {{ $transactions->total() }} transaksi</span><div class="ck-monitor-pagination">@if($transactions->onFirstPage())<span class="ck-review-button ck-pagination-disabled">Sebelumnya</span>@else<a href="{{ $transactions->previousPageUrl() }}" class="ck-review-button">Sebelumnya</a>@endif<span>{{ $transactions->currentPage() }} / {{ $transactions->lastPage() }}</span>@if($transactions->hasMorePages())<a href="{{ $transactions->nextPageUrl() }}" class="ck-review-button">Berikutnya</a>@else<span class="ck-review-button ck-pagination-disabled">Berikutnya</span>@endif</div></footer>
            </section>
            <p class="ck-fund-note">Nominal ditampilkan sebagaimana tercatat pada ledger, bukan perhitungan arus kas bersih. Status sukses berasal dari database Clipkeo dan bukan verifikasi langsung Xendit.</p>
        </div>
        <template x-if="detail">
            <div class="ck-review-overlay" @click.self="closeDetail()">
                <section class="ck-review-dialog ck-finance-dialog" role="dialog" aria-modal="true" aria-labelledby="ck-finance-detail-title">
                    <header class="ck-review-dialog-head"><div><p class="ck-eyebrow">FINANCE / LEDGER</p><h2 id="ck-finance-detail-title">Detail transaksi</h2></div><button type="button" class="ck-icon-button" x-ref="closeDetail" @click="closeDetail()" aria-label="Tutup detail"><i class="fa-solid fa-xmark" aria-hidden="true"></i></button></header>
                    <div class="ck-review-dialog-body ck-finance-detail-body">
                        <div class="ck-finance-detail-total"><div><span x-text="detail.type"></span><strong x-text="detail.amount"></strong></div><span class="ck-review-tag" :class="'ck-monitor-status-'+detail.tone" x-text="detail.status"></span></div>
                        <dl class="ck-finance-detail-dl"><div><dt>Referensi</dt><dd x-text="detail.reference"></dd></div><div><dt>Pengguna</dt><dd x-text="detail.name"></dd></div><div><dt>Role</dt><dd x-text="detail.role"></dd></div><div><dt>Dibuat</dt><dd x-text="detail.created"></dd></div><div><dt>Waktu pembayaran tercatat</dt><dd x-text="detail.paid"></dd></div></dl>
                        <article class="ck-review-detail-card"><h3>Keterangan</h3><p class="ck-review-description" x-text="detail.description"></p></article>
                    </div>
                    <footer class="ck-review-dialog-foot"><button type="button" class="ck-review-button" @click="closeDetail()">Tutup</button></footer>
                </section>
            </div>
        </template>
    </div>
</x-app-layout>
