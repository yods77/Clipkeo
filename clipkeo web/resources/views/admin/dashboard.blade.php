<x-app-layout>
@push('styles')
<style>
/* Admin overview only; keep shared navigation and transaction dialogs functional. */
body:has(#ck-admin-dashboard), body:has(#ck-admin-dashboard) > .min-h-screen,
body:has(#ck-admin-dashboard) main { background:#141922 !important; }
body:has(#ck-admin-dashboard) nav { background:#161c26 !important; border-color:#303946 !important; box-shadow:none!important; }
body:has(#ck-admin-dashboard) nav .card-timbul-nav { background:#252c38!important; box-shadow:none!important; border:1px solid #39404b!important; }
body:has(#ck-admin-dashboard) nav .nav-item-active { background:#c7fa36!important; color:#141922!important; box-shadow:none!important; }
body:has(#ck-admin-dashboard) nav .card-timbul-nav a:not(.nav-item-active) { color:#c1c9d3!important; }
body:has(#ck-admin-dashboard) nav .card-timbul-nav a { padding-left:16px;padding-right:16px;letter-spacing:.02em; }
body:has(#ck-admin-dashboard) nav img[alt="Clipkeo"] { background:#fff;border-radius:14px;width:56px;height:56px;padding:5px;filter:none!important; }
#ck-admin-dashboard { --ck-ink:#eff3f8;--ck-muted:#a6afbd;--ck-lime:#c7fa36; color:var(--ck-ink); min-height:100vh;padding:112px 24px 44px;background:radial-gradient(ellipse at 12% 0%,#263140 0,transparent 48%),#141922;font-family:inherit; }
#ck-admin-dashboard * { box-sizing:border-box; }
#ck-admin-dashboard .ck-admin-inner { max-width:1480px;margin:auto;display:grid;gap:18px; }
#ck-admin-dashboard .ck-heading,#ck-admin-dashboard .ck-ops-title { display:flex;justify-content:space-between;align-items:flex-end;gap:16px; }
#ck-admin-dashboard h1 { font-size:clamp(29px,3.2vw,43px);font-weight:600;letter-spacing:-.045em;line-height:1.15;margin:7px 0; }
#ck-admin-dashboard .ck-eyebrow { color:var(--ck-muted);font-size:10px;letter-spacing:.13em;font-weight:700;display:flex;align-items:center;gap:7px; }
#ck-admin-dashboard .ck-dot { width:7px;height:7px;border-radius:50%;background:var(--ck-lime); }
#ck-admin-dashboard .ck-subtitle { color:var(--ck-muted);font-size:13px;line-height:1.5; }
#ck-admin-dashboard .ck-heading-actions { display:flex;gap:10px;align-items:center;flex-wrap:wrap; }
#ck-admin-dashboard .ck-date,#ck-admin-dashboard .ck-meta { color:var(--ck-muted);font-size:11px; }
#ck-admin-dashboard .ck-pill { display:inline-flex;align-items:center;justify-content:center;gap:16px;padding:10px 15px;border-radius:999px;font-size:12px;font-weight:700;text-decoration:none; }
#ck-admin-dashboard .ck-primary { background:var(--ck-lime);color:#152008; }
#ck-admin-dashboard .ck-primary:hover { background:#dbff77; }
#ck-admin-dashboard .ck-panel { min-width:0;border-radius:22px;background:#242b37;border:1px solid #353d49;box-shadow:0 8px 20px #080b1222; }
#ck-admin-dashboard .ck-finance { display:grid;grid-template-columns:minmax(0,2.2fr) minmax(0,1fr);gap:14px; }
#ck-admin-dashboard .ck-funds,#ck-admin-dashboard .ck-revenue { padding:22px; }
#ck-admin-dashboard .ck-panel-top { display:flex;align-items:center;justify-content:space-between;color:#d3dbe5;font-size:13px;font-weight:600;margin-bottom:20px; }
#ck-admin-dashboard .ck-funds-grid { display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:16px; }
#ck-admin-dashboard .ck-funds-grid p,#ck-admin-dashboard .ck-metric p { color:var(--ck-muted);font-size:12px; }
#ck-admin-dashboard .ck-funds-grid strong,#ck-admin-dashboard .ck-revenue strong { display:block;font-size:clamp(17px,2vw,27px);font-weight:600;letter-spacing:-.04em;margin:6px 0;overflow-wrap:anywhere;font-variant-numeric:tabular-nums; }
#ck-admin-dashboard .ck-funds-grid small { color:var(--ck-muted);font-size:10px; }
#ck-admin-dashboard .ck-fund-track { height:7px;display:flex;overflow:hidden;border-radius:99px;background:#3a4452;margin:24px 0 10px; }
#ck-admin-dashboard .ck-fund-track span:first-child { background:var(--ck-lime); }
#ck-admin-dashboard .ck-fund-track span:nth-child(2) { background:#8b9bb0; }
#ck-admin-dashboard .ck-legend { display:flex;gap:18px;flex-wrap:wrap;color:var(--ck-muted);font-size:11px; }
#ck-admin-dashboard .ck-legend span { display:flex;align-items:center;gap:6px; }
#ck-admin-dashboard .ck-legend i { width:8px;height:8px;border-radius:50%;background:var(--ck-lime); }
#ck-admin-dashboard .ck-legend span+span i { background:#8b9bb0; }
#ck-admin-dashboard .ck-revenue { background:linear-gradient(140deg,#303a44,#222a35);display:flex;flex-direction:column;align-items:flex-start; }
#ck-admin-dashboard .ck-revenue .ck-panel-top { width:100%; }
#ck-admin-dashboard .ck-revenue strong { color:var(--ck-lime);font-size:clamp(22px,2.6vw,34px); }
#ck-admin-dashboard .ck-revenue p { color:var(--ck-muted);font-size:12px;margin-bottom:20px; }
#ck-admin-dashboard .ck-revenue .ck-pill { margin-top:auto; }
#ck-admin-dashboard .ck-metrics { display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:12px; }
#ck-admin-dashboard .ck-metric { display:flex;gap:12px;align-items:center;padding:15px;text-decoration:none;color:var(--ck-ink); }
#ck-admin-dashboard a.ck-metric:hover { border-color:#a7cc40; }
#ck-admin-dashboard .ck-metric-icon { display:grid;place-items:center;width:38px;height:38px;flex:none;background:#343e46;color:var(--ck-lime);border-radius:12px;font-size:21px; }
#ck-admin-dashboard .ck-metric-icon svg { width:22px;height:22px; }
#ck-admin-dashboard .ck-metric strong { font-size:24px;font-weight:600;font-variant-numeric:tabular-nums; }
#ck-admin-dashboard .ck-metric .ck-meta { margin-left:auto; }
#ck-admin-dashboard .ck-ops-title h2 { font-size:23px;font-weight:600;letter-spacing:-.035em; }
#ck-admin-dashboard .ck-operations { display:grid;grid-template-columns:minmax(0,1.15fr) minmax(0,1fr);gap:14px;scroll-margin-top:96px; }
#ck-admin-dashboard .ck-paper { background:#f7f8f8;color:#151c26;border-radius:22px;min-width:0;border:1px solid #fff; }
#ck-admin-dashboard .ck-paper > div:first-child { background:#fff;padding:17px 20px; }
#ck-admin-dashboard .ck-paper table { min-width:445px; }
#ck-admin-dashboard .ck-paper th,#ck-admin-dashboard .ck-paper td { padding-left:14px;padding-right:14px; }
#ck-admin-dashboard .ck-paper thead { color:#526070; }
#ck-admin-dashboard .ck-paper .text-gray-400 { color:#657180; }
#ck-admin-dashboard .ck-paper button { box-shadow:none!important; }
#ck-admin-dashboard .ck-paper button[title="Setujui & Transfer Uang"] { background:#c7fa36;color:#19250e; }
#ck-admin-dashboard .ck-paper button[title="Setujui & Transfer Uang"]:hover { background:#b0e51c;color:#152008; }
#ck-admin-dashboard .ck-count { background:#e8f0d8;color:#344812;border-radius:100px;padding:6px 10px;font-size:11px;font-weight:700;white-space:nowrap; }
#ck-admin-dashboard .ck-chart { padding:24px; }
#ck-admin-dashboard .ck-section-title { font-size:20px;font-weight:600;letter-spacing:-.025em; }
#ck-admin-dashboard #ledgerChart { scroll-margin-top:100px; }
#ck-admin-dashboard a:focus-visible,#ck-admin-dashboard button:focus-visible { outline:2px solid #78a116;outline-offset:3px; }
@media(max-width:1100px){ #ck-admin-dashboard .ck-metrics{grid-template-columns:repeat(2,minmax(0,1fr))} #ck-admin-dashboard .ck-operations{grid-template-columns:1fr} }
@media(max-width:760px){ #ck-admin-dashboard{padding:100px 12px 30px} #ck-admin-dashboard .ck-finance{grid-template-columns:1fr} #ck-admin-dashboard .ck-heading,#ck-admin-dashboard .ck-ops-title{align-items:flex-start;flex-direction:column} #ck-admin-dashboard .ck-funds-grid{grid-template-columns:1fr} #ck-admin-dashboard .ck-funds,#ck-admin-dashboard .ck-revenue,#ck-admin-dashboard .ck-chart{padding:17px} #ck-admin-dashboard .ck-metric{padding:12px;gap:8px} #ck-admin-dashboard .ck-metric .ck-meta{display:none} }
@media(max-width:360px){#ck-admin-dashboard .ck-metrics{grid-template-columns:1fr}}
</style>
@endpush

    <script src="https://cdn.jsdelivr.net/npm/apexcharts"></script>

    {{-- ======================================================================= --}}
    {{-- BAGIAN 1: ALERT / FLASH MESSAGE (Floating Top Right - Modern Style)     --}}
    {{-- ======================================================================= --}}
    <div class="fixed top-24 right-4 sm:right-8 z-[100] w-full max-w-sm space-y-4 pointer-events-none">

        {{-- SUCCESS ALERT --}}
        @if (session('success'))
            <div x-data="{ show: true }" x-show="show" x-init="setTimeout(() => show = false, 5000)"
                x-transition:enter="transform ease-out duration-300 transition"
                x-transition:enter-start="translate-y-2 opacity-0 sm:translate-y-0 sm:translate-x-2"
                x-transition:enter-end="translate-y-0 opacity-100 sm:translate-x-0"
                x-transition:leave="transition ease-in duration-200" x-transition:leave-start="opacity-100 translate-x-0"
                x-transition:leave-end="opacity-0 translate-x-2"
                class="pointer-events-auto relative bg-white/90 backdrop-blur-md border border-green-100 border-l-4 border-l-green-500 p-4 rounded-xl shadow-[0_8px_30px_rgb(0,0,0,0.04)] shadow-green-100/50 flex items-start gap-4 group hover:shadow-lg transition-all duration-300">

                {{-- Ikon Sukses --}}
                <div class="shrink-0">
                    <div
                        class="w-8 h-8 rounded-full bg-green-100 flex items-center justify-center text-green-600 group-hover:scale-110 transition duration-300">
                        <svg class="w-5 h-5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                            <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M5 13l4 4L19 7">
                            </path>
                        </svg>
                    </div>
                </div>

                {{-- Konten Teks --}}
                <div class="flex-1 pt-0.5">
                    <h4 class="font-bold text-sm text-gray-800 leading-none mb-1">Berhasil!</h4>
                    <p class="text-xs text-gray-500 leading-relaxed font-medium">{{ session('success') }}</p>
                </div>

                {{-- Tombol Close --}}
                <button @click="show = false"
                    class="text-gray-400 hover:text-gray-600 transition -mt-1 -mr-1 p-1 rounded-md hover:bg-gray-100">
                    <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                        <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M6 18L18 6M6 6l12 12">
                        </path>
                    </svg>
                </button>
            </div>
        @endif

        {{-- ERROR ALERT --}}
        @if (session('error'))
            <div x-data="{ show: true }" x-show="show" x-init="setTimeout(() => show = false, 8000)"
                x-transition:enter="transform ease-out duration-300 transition"
                x-transition:enter-start="translate-y-2 opacity-0 sm:translate-y-0 sm:translate-x-2"
                x-transition:enter-end="translate-y-0 opacity-100 sm:translate-x-0"
                x-transition:leave="transition ease-in duration-200"
                x-transition:leave-start="opacity-100 translate-x-0" x-transition:leave-end="opacity-0 translate-x-2"
                class="pointer-events-auto relative bg-white/90 backdrop-blur-md border border-red-100 border-l-4 border-l-red-500 p-4 rounded-xl shadow-[0_8px_30px_rgb(0,0,0,0.04)] shadow-red-100/50 flex items-start gap-4 group hover:shadow-lg transition-all duration-300">

                {{-- Ikon Error --}}
                <div class="shrink-0">
                    <div
                        class="w-8 h-8 rounded-full bg-red-100 flex items-center justify-center text-red-600 group-hover:scale-110 transition duration-300">
                        <svg class="w-5 h-5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                            <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2"
                                d="M12 9v2m0 4h.01m-6.938 4h13.856c1.54 0 2.502-1.667 1.732-3L13.732 4c-.77-1.333-2.694-1.333-3.464 0L3.34 16c-.77 1.333.192 3 1.732 3z">
                            </path>
                        </svg>
                    </div>
                </div>

                {{-- Konten Teks --}}
                <div class="flex-1 pt-0.5">
                    <h4 class="font-bold text-sm text-gray-800 leading-none mb-1">Aksi Ditolak!</h4>
                    <p class="text-xs text-gray-500 leading-relaxed font-medium">{{ session('error') }}</p>
                </div>

                {{-- Tombol Close --}}
                <button @click="show = false"
                    class="text-gray-400 hover:text-gray-600 transition -mt-1 -mr-1 p-1 rounded-md hover:bg-gray-100">
                    <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                        <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M6 18L18 6M6 6l12 12">
                        </path>
                    </svg>
                </button>
            </div>
        @endif
    </div>

    {{-- 
    |--------------------------------------------------------------------------
    | WRAPPER UTAMA DASHBOARD
    |--------------------------------------------------------------------------
    | Halaman utama Dashboard Admin yang memuat statistik, tabel approval, 
    | dan grafik keuangan.
    --}}
    <div id="ck-admin-dashboard" class="ck-admin-shell">
        <div class="ck-admin-inner">
            <header class="ck-heading">
                <div>
                    <p class="ck-eyebrow"><span class="ck-dot"></span> CLIPKEO / ADMIN CONSOLE</p>
                    <h1>Dashboard Admin</h1>
                    <p class="ck-subtitle">Ringkasan operasional dan keuangan platform.</p>
                </div>
                <div class="ck-heading-actions">
                    <span class="ck-date">{{ now()->format('d M Y') }}</span>
                    <a class="ck-pill ck-primary" href="#withdrawals">Lihat penarikan <span aria-hidden="true">↗</span></a>
                </div>
            </header>

            <section class="ck-finance" aria-label="Ringkasan keuangan">
                <div class="ck-panel ck-funds">
                    <div class="ck-panel-top"><span>Ringkasan dana</span><span class="ck-meta">IDR</span></div>
                    <div class="ck-funds-grid">
                        <div><p>Total dana terendap</p><strong>Rp {{ number_format($totalEscrowFunds, 0, ',', '.') }}</strong><small>Kewajiban dana platform</small></div>
                        <div><p>Total saldo pengguna</p><strong>Rp {{ number_format($totalUserBalances, 0, ',', '.') }}</strong><small>Saldo dompet pengguna</small></div>
                        <div><p>Dana escrow campaign</p><strong>Rp {{ number_format($totalEscrowBounties, 0, ',', '.') }}</strong><small>Anggaran campaign aktif</small></div>
                    </div>
                    @php
                        $fundTotal = max(0, (float) $totalUserBalances) + max(0, (float) $totalEscrowBounties);
                        $walletShare = $fundTotal > 0 ? max(0, (float) $totalUserBalances) / $fundTotal * 100 : 0;
                    @endphp
                    <div class="ck-fund-track" role="img" aria-label="Komposisi saldo pengguna dan escrow campaign">
                        @if ($fundTotal > 0)
                            <span style="width: {{ $walletShare }}%"></span>
                            <span style="width: {{ 100 - $walletShare }}%"></span>
                        @endif
                    </div>
                    <div class="ck-legend"><span><i></i> Saldo pengguna</span><span><i></i> Escrow campaign</span></div>
                </div>
                <div class="ck-panel ck-revenue">
                    <div class="ck-panel-top"><span>Revenue platform</span><span aria-hidden="true">↗</span></div>
                    <strong>Rp {{ number_format($platformRevenue, 0, ',', '.') }}</strong>
                    <p>Akumulasi biaya platform sesuai ledger</p>
                    <a class="ck-pill ck-primary" href="#ledgerChart">Lihat ledger <span aria-hidden="true">↗</span></a>
                </div>
            </section>

            <section class="ck-metrics" aria-label="Statistik operasional">
                <a class="ck-panel ck-metric" href="#withdrawals"><span class="ck-metric-icon">↗</span><div><p>Penarikan pending</p><strong>{{ number_format($pendingWithdrawalsCount, 0, ',', '.') }}</strong></div><span class="ck-meta">Antrian</span></a>
                <div class="ck-panel ck-metric"><span class="ck-metric-icon">↓</span><div><p>Deposit pending</p><strong>{{ number_format($pendingDepositsCount, 0, ',', '.') }}</strong></div></div>
                <a class="ck-panel ck-metric" href="{{ route('admin.users.index') }}"><span class="ck-metric-icon"><svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" aria-hidden="true"><circle cx="12" cy="8" r="3"/><path d="M5 21v-2a7 7 0 0 1 14 0v2"/></svg></span><div><p>Total pengguna</p><strong>{{ number_format($totalUsers, 0, ',', '.') }}</strong></div><span class="ck-meta">↗</span></a>
                <a class="ck-panel ck-metric" href="{{ route('bounties.index') }}"><span class="ck-metric-icon"><svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" aria-hidden="true"><path d="M4 13h4l3 7 3-16 3 9h3"/></svg></span><div><p>Campaign aktif</p><strong>{{ number_format($activeBounties, 0, ',', '.') }}</strong></div><span class="ck-meta">↗</span></a>
            </section>

            <div class="ck-ops-title"><div><p class="ck-eyebrow">OPERASIONAL</p><h2>Aktivitas terbaru</h2></div><p class="ck-subtitle">Maks. 10 penarikan &amp; 5 pesan terbaru</p></div>
            <div class="ck-operations" id="withdrawals">

                {{-- 
                |-------------------------------------------------------
                | SUB-SECTION: WITHDRAW REQUESTS
                |-------------------------------------------------------
                --}}
                <div
                    class="ck-paper overflow-hidden flex flex-col">
                    <div class="px-8 py-6 border-b border-gray-100 bg-gray-50/50 flex justify-between items-center">
                        <h3 class="text-gray-900 font-bold text-lg">Antrian penarikan</h3>
                        <div class="flex gap-2">
                            <span class="ck-count">{{ $pendingWithdrawalsCount }} pending</span>
                        </div>
                    </div>

                    <div class="overflow-x-auto max-h-[320px] overflow-y-auto custom-scrollbar">
                        <table class="w-full text-left text-sm text-gray-600">
                            <thead
                                class="bg-gray-50 text-gray-400 uppercase text-[10px] tracking-wider font-bold border-b border-gray-100 sticky top-0 z-10">
                                <tr>
                                    <th class="px-8 py-4">Pengguna &amp; bank</th>
                                    <th class="px-8 py-4">Nominal</th>
                                    <th class="px-8 py-4 text-right">Aksi</th>
                                </tr>
                            </thead>
                            <tbody class="divide-y divide-gray-100">
                                {{-- 
    |--------------------------------------------------------------------------
    | LOOP: DAFTAR REQUEST PENARIKAN (PENDING)
    |--------------------------------------------------------------------------
    | Menampilkan data user, bank tujuan, nominal bersih, dan tombol aksi.
    --}}
                                @forelse($pendingWithdrawals as $wd)
                                    <tr class="hover:bg-gray-50 transition duration-200">

                                        {{-- KOLOM 1: DETAIL USER & BANK --}}
                                        <td class="px-8 py-5">
                                            <div class="flex items-center gap-3">
                                                {{-- Avatar Inisial --}}
                                                <div
                                                    class="w-10 h-10 rounded-full bg-gray-100 flex items-center justify-center font-bold text-gray-500 text-xs border border-gray-200 shadow-sm">
                                                    {{ substr($wd->user?->name ?? 'User', 0, 1) }}
                                                </div>
                                                <div>
                                                    <span
                                                        class="text-gray-900 font-bold block text-sm">{{ $wd->user?->name ?? 'User' }}</span>
                                                    {{-- Menampilkan Info Bank yang disimpan di Controller --}}
                                                    <div class="text-[10px] text-gray-500 font-mono mt-0.5 bg-gray-100 px-2 py-0.5 rounded inline-block border border-gray-200"
                                                        title="{{ $wd->bank_info }}">
                                                        {{ Str::limit($wd->bank_info ?? 'No Bank Info', 30) }}
                                                    </div>
                                                </div>
                                            </div>
                                        </td>

                                        {{-- KOLOM 2: NOMINAL & FEE --}}
                                        <td class="px-8 py-5">
                                            <div class="flex flex-col">
                                                {{-- Nominal Bersih (Yang akan ditransfer Xendit) --}}
                                                <h6 class="mb-0 text-sm font-black text-gray-900">
                                                    Rp {{ number_format($wd->amount_final, 0, ',', '.') }}
                                                </h6>
                                                {{-- Rincian Fee & Request Awal --}}
                                                <div class="text-[10px] text-gray-400 mt-1 flex items-center gap-1">
                                                    <span class="text-red-400">Fee:
                                                        {{ number_format($wd->amount_requested - $wd->amount_final, 0, ',', '.') }}</span>
                                                    <span class="text-gray-300">|</span>
                                                    <span>Req:
                                                        {{ number_format($wd->amount_requested, 0, ',', '.') }}</span>
                                                </div>
                                            </div>
                                        </td>

                                        {{-- KOLOM 3: TOMBOL AKSI (APPROVE / REJECT) --}}
                                        <td class="px-8 py-5 text-right">
                                            <div class="flex items-center justify-end gap-2">

                                                {{-- 
                    | TOMBOL REJECT (TOLAK)
                    | Membuka Modal Pop-up untuk mengisi alasan penolakan.
                    --}}
                                                <button type="button"
                                                    data-action="{{ route('admin.withdrawals.reject', $wd->id) }}"
                                                    data-name="{{ $wd->user?->name ?? 'User' }}"
                                                    onclick="openWithdrawalRejectModal(this.dataset.action, this.dataset.name)"
                                                    class="p-2 rounded-xl text-red-500 hover:text-white hover:bg-red-500 transition shadow-lg shadow-red-300 hover:shadow-red-400"
                                                    title="Tolak Penarikan" aria-label="Tolak Penarikan">
                                                    <svg class="w-5 h-5" fill="none" stroke="currentColor"
                                                        viewBox="0 0 24 24">
                                                        <path stroke-linecap="round" stroke-linejoin="round"
                                                            stroke-width="2" d="M6 18L18 6M6 6l12 12"></path>
                                                    </svg>
                                                </button>

                                                {{-- 
                    | TOMBOL APPROVE (SETUJUI & TRANSFER)
                    | [UPDATE] Menambahkan confirm message yang lebih tegas karena ini memotong uang Xendit.
                    --}}
                                                <form action="{{ route('admin.withdrawals.approve', $wd->id) }}"
                                                    method="POST"
                                                    onsubmit="return confirm('⚠️ PERINGATAN: Saldo Xendit Anda akan terpotong Rp {{ number_format($wd->amount_final, 0, ',', '.') }} dan dikirim ke User.\n\nLanjutkan transfer?')">
                                                    @csrf
                                                    <button type="submit"
                                                        class="p-2 rounded-xl text-emerald-500 hover:text-white hover:bg-emerald-500 transition shadow-lg shadow-emerald-100 hover:shadow-emerald-200"
                                                        title="Setujui & Transfer Uang" aria-label="Setujui dan transfer uang">
                                                        <svg class="w-5 h-5" fill="none" stroke="currentColor"
                                                            viewBox="0 0 24 24">
                                                            <path stroke-linecap="round" stroke-linejoin="round"
                                                                stroke-width="2" d="M5 13l4 4L19 7"></path>
                                                        </svg>
                                                    </button>
                                                </form>
                                            </div>
                                        </td>
                                    </tr>
                                @empty
                                    {{-- STATE KOSONG --}}
                                    <tr>
                                        <td colspan="3" class="px-8 py-16 text-center text-gray-400 text-sm">
                                            <div class="flex flex-col items-center">
                                                <div
                                                    class="w-12 h-12 bg-gray-100 rounded-full flex items-center justify-center mb-3">
                                                    <svg class="w-6 h-6 text-gray-300" fill="none"
                                                        stroke="currentColor" viewBox="0 0 24 24">
                                                        <path stroke-linecap="round" stroke-linejoin="round"
                                                            stroke-width="2"
                                                            d="M9 12l2 2 4-4m6 2a9 9 0 11-18 0 9 9 0 0118 0z"></path>
                                                    </svg>
                                                </div>
                                                Tidak ada penarikan yang menunggu persetujuan.
                                            </div>
                                        </td>
                                    </tr>
                                @endforelse
                            </tbody>
                        </table>
                    </div>
                </div>

                {{-- 
                |-------------------------------------------------------
                | SUB-SECTION: PESAN MASUK
                |-------------------------------------------------------
                --}}
                <div
                    class="ck-paper overflow-hidden flex flex-col">
                    <div class="px-8 py-6 border-b border-gray-100 bg-gray-50/50 flex justify-between items-center">
                        <h3 class="text-gray-900 font-bold text-lg">Pesan Masuk</h3>
                        <span
                            class="text-[10px] text-green-600 font-black bg-green-100 px-3 py-1 rounded-full uppercase tracking-wider">TERBARU</span>
                    </div>

                    <div class="overflow-x-auto max-h-[320px] overflow-y-auto custom-scrollbar">
                    <table class="w-full text-left text-sm text-gray-600">
                        <thead
                            class="bg-gray-50 text-gray-400 uppercase text-[10px] tracking-wider font-bold sticky top-0 z-10">
                            <tr>
                                <th class="px-6 py-3">Nama & Role</th>
                                <th class="px-6 py-3">Email</th>
                                <th class="px-6 py-3">Pesan</th>
                                <th class="px-6 py-3">Waktu</th>
                            </tr>
                        </thead>
                        <tbody class="divide-y divide-gray-100">
                            @forelse ($messages as $msg)
                                <tr class="hover:bg-gray-50">
                                    <td class="px-6 py-4">
                                        <span class="block font-bold text-gray-900">{{ $msg->name }}</span>
                                        <span
                                            class="text-[10px] px-2 py-0.5 rounded bg-indigo-50 text-indigo-600 font-bold uppercase">{{ $msg->role }}</span>
                                    </td>
                                    <td class="px-6 py-4">{{ $msg->email }}</td>
                                    <td class="px-6 py-4 truncate max-w-xs" title="{{ $msg->message }}">
                                        {{ Str::limit($msg->message, 50) }}
                                    </td>
                                    <td class="px-6 py-4 text-xs text-gray-400">
                                        {{ $msg->created_at->diffForHumans() }}
                                    </td>
                                </tr>
                            @empty
                                <tr><td colspan="4" class="px-6 py-12 text-center text-gray-500">Belum ada pesan masuk.</td></tr>
                            @endforelse
                        </tbody>
                    </table>
                    </div>
                </div>
            </div>

            {{-- CHART LEDGER --}}
            <div class="ck-panel ck-chart">
                <div class="flex justify-between items-center mb-6">
                    <h3 class="ck-section-title">Statistik Arus Kas (Ledger)</h3>
                    <span class="ck-meta">Seluruh riwayat · per jenis</span>
                </div>

                <div id="ledgerChart" class="w-full min-w-0"></div>

                <div class="grid grid-cols-2 md:grid-cols-4 gap-4 mt-6 border-t border-white/10 pt-6">
                    <div class="text-center">
                        <p class="text-[10px] text-gray-300 uppercase font-bold tracking-wider">Withdraw</p>
                        <h4 class="text-red-500 font-bold text-sm">Outflow</h4>
                    </div>
                    <div class="text-center">
                        <p class="text-[10px] text-gray-300 uppercase font-bold tracking-wider">Fee</p>
                        <h4 class="text-green-500 font-bold text-sm">Profit</h4>
                    </div>
                    <div class="text-center">
                        <p class="text-[10px] text-gray-300 uppercase font-bold tracking-wider">Reward</p>
                        <h4 class="text-amber-500 font-bold text-sm">Distribusi</h4>
                    </div>
                    <div class="text-center">
                        <p class="text-[10px] text-gray-300 uppercase font-bold tracking-wider">Deposit</p>
                        <h4 class="text-blue-500 font-bold text-sm">Inflow</h4>
                    </div>
                </div>
            </div>
        </div>
    </div>

    {{-- 
    |--------------------------------------------------------------------------
    | MODAL POPUP: REJECT DEPOSIT (GLOBAL)
    |--------------------------------------------------------------------------
    | Modal ini digunakan untuk menolak DEPOSIT.
    --}}
    <div id="rejectModal" class="fixed inset-0 z-[9999] hidden overflow-y-auto" aria-labelledby="modal-title"
        role="dialog" aria-modal="true">
        <div class="flex items-end justify-center min-h-screen pt-4 px-4 pb-20 text-center sm:block sm:p-0">
            {{-- Backdrop --}}
            <div class="fixed inset-0 bg-gray-900 bg-opacity-75 transition-opacity backdrop-blur-sm"
                aria-hidden="true" onclick="closeRejectModal()"></div>

            <span class="hidden sm:inline-block sm:align-middle sm:h-screen" aria-hidden="true">&#8203;</span>

            {{-- Panel Modal --}}
            <div
                class="inline-block align-bottom bg-white rounded-3xl text-left overflow-hidden shadow-xl transform transition-all sm:my-8 sm:align-middle sm:max-w-lg sm:w-full">
                <form id="rejectForm" action="" method="POST">
                    @csrf
                    <input type="hidden" name="reason" id="final_reject_reason">

                    <div class="bg-white px-4 pt-5 pb-4 sm:p-6 sm:pb-4">
                        <div class="sm:flex sm:items-start">
                            <div
                                class="mx-auto flex-shrink-0 flex items-center justify-center h-12 w-12 rounded-full bg-red-100 sm:mx-0 sm:h-10 sm:w-10">
                                <svg class="h-6 w-6 text-red-600" fill="none" viewBox="0 0 24 24"
                                    stroke="currentColor">
                                    <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2"
                                        d="M12 9v2m0 4h.01m-6.938 4h13.856c1.54 0 2.502-1.667 1.732-3L13.732 4c-.77-1.333-2.694-1.333-3.464 0L3.34 16c-.77 1.333.192 3 1.732 3z" />
                                </svg>
                            </div>

                            <div class="mt-3 text-center sm:mt-0 sm:ml-4 sm:text-left w-full">
                                <h3 class="text-lg leading-6 font-bold text-gray-900" id="modal-title">
                                    Tolak Deposit: <span id="modalUserName" class="text-red-500">User</span>
                                </h3>
                                <div class="mt-2">
                                    <p class="text-sm text-gray-500 mb-4">
                                        Pilih alasan penolakan. User akan menerima notifikasi.
                                    </p>

                                    {{-- Dropdown Alasan --}}
                                    <label for="rejection_reason"
                                        class="block text-xs font-bold text-gray-700 uppercase tracking-wide mb-1">Pilih
                                        Alasan</label>
                                    <select id="rejection_reason" name="rejection_reason"
                                        class="block w-full pl-3 pr-10 py-3 text-gray-600 focus:outline-none focus:ring-red-500 focus:border-red-500 sm:text-sm rounded-2xl border bg-gray-50">
                                        <option value="" disabled selected> -- Pilih Alasan -- </option>
                                        <option value="Bukti transfer tidak ada">Bukti transfer tidak ada</option>
                                        <option value="Bukti transfer tidak terbaca / buram">Bukti transfer tidak
                                            terbaca / buram</option>
                                        <option value="Nominal transfer tidak sesuai">Nominal transfer tidak sesuai
                                        </option>
                                        <option value="Nama pengirim berbeda dengan akun">Nama pengirim berbeda dengan
                                            akun</option>
                                        <option value="Indikasi bukti transfer palsu">Indikasi bukti transfer palsu
                                        </option>
                                        <option value="Lainnya">Lainnya (Tulis Manual)</option>
                                    </select>

                                    {{-- Textarea Manual --}}
                                    <div id="manualReasonDiv" class="hidden mt-3">
                                        <label for="manual_reason"
                                            class="block text-xs font-bold text-gray-700 uppercase tracking-wide mb-1">Keterangan
                                            Tambahan</label>
                                        <textarea name="manual_reason" id="manual_reason" rows="3"
                                            class="shadow-sm focus:ring-red-500 focus:border-red-500 mt-1 block w-full sm:text-sm border border-gray-300 rounded-xl p-3 bg-gray-50"
                                            placeholder="Tulis alasan spesifik di sini..."></textarea>
                                    </div>
                                </div>
                            </div>
                        </div>
                    </div>

                    {{-- Tombol Action --}}
                    <div class="bg-gray-50 px-4 py-3 sm:px-6 sm:flex sm:flex-row-reverse gap-2">
                        <button type="submit"
                            class="w-full inline-flex justify-center rounded-xl border border-transparent shadow-sm px-4 py-2 bg-red-600 text-base font-bold text-white hover:bg-red-700 focus:outline-none sm:w-auto sm:text-sm transition">
                            Tolak Deposit
                        </button>
                        <button type="button" onclick="closeRejectModal()"
                            class="mt-3 w-full inline-flex justify-center rounded-xl border border-gray-300 shadow-sm px-4 py-2 bg-white text-base font-bold text-gray-700 hover:bg-gray-100 focus:outline-none sm:mt-0 sm:w-auto sm:text-sm transition">
                            Batal
                        </button>
                    </div>
                </form>
            </div>
        </div>
    </div>

    {{-- 
    |--------------------------------------------------------------------------
    | MODAL POPUP: REJECT WITHDRAWAL (GLOBAL) - [BARU]
    |--------------------------------------------------------------------------
    | Modal ini khusus untuk menolak PENARIKAN (Withdraw).
    --}}
    <div id="rejectWithdrawalModal" class="fixed inset-0 z-[9999] hidden overflow-y-auto"
        aria-labelledby="modal-title" role="dialog" aria-modal="true">
        <div class="flex items-end justify-center min-h-screen pt-4 px-4 pb-20 text-center sm:block sm:p-0">
            {{-- Backdrop --}}
            <div class="fixed inset-0 bg-gray-900 bg-opacity-75 transition-opacity backdrop-blur-sm"
                aria-hidden="true" onclick="closeWithdrawalRejectModal()"></div>

            <span class="hidden sm:inline-block sm:align-middle sm:h-screen" aria-hidden="true">&#8203;</span>

            {{-- Panel Modal --}}
            <div
                class="inline-block align-bottom bg-white rounded-3xl text-left overflow-hidden shadow-xl transform transition-all sm:my-8 sm:align-middle sm:max-w-lg sm:w-full">
                <form id="rejectWithdrawalForm" action="" method="POST">
                    @csrf
                    {{-- Input Hidden untuk menyimpan alasan final (gabungan dropdown/manual) --}}
                    <input type="hidden" name="reason" id="final_withdrawal_reject_reason">

                    <div class="bg-white px-4 pt-5 pb-4 sm:p-6 sm:pb-4">
                        <div class="sm:flex sm:items-start">
                            <div
                                class="mx-auto flex-shrink-0 flex items-center justify-center h-12 w-12 rounded-full bg-red-100 sm:mx-0 sm:h-10 sm:w-10">
                                <svg class="h-6 w-6 text-red-600" fill="none" viewBox="0 0 24 24"
                                    stroke="currentColor">
                                    <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2"
                                        d="M12 9v2m0 4h.01m-6.938 4h13.856c1.54 0 2.502-1.667 1.732-3L13.732 4c-.77-1.333-2.694-1.333-3.464 0L3.34 16c-.77 1.333.192 3 1.732 3z" />
                                </svg>
                            </div>

                            <div class="mt-3 text-center sm:mt-0 sm:ml-4 sm:text-left w-full">
                                <h3 class="text-lg leading-6 font-bold text-gray-900" id="modal-title">
                                    Tolak Penarikan: <span id="modalWithdrawalUserName"
                                        class="text-red-500">User</span>
                                </h3>
                                <div class="mt-2">
                                    <p class="text-sm text-gray-500 mb-4">
                                        Saldo akan dikembalikan ke dompet user. Berikan alasan yang jelas.
                                    </p>

                                    {{-- Dropdown Alasan Penarikan --}}
                                    <label for="withdrawal_rejection_reason"
                                        class="block text-xs font-bold text-gray-700 uppercase tracking-wide mb-1">Pilih
                                        Alasan</label>
                                    <select id="withdrawal_rejection_reason"
                                        class="block w-full pl-3 pr-10 py-3 text-gray-600 focus:outline-none focus:ring-red-500 focus:border-red-500 sm:text-sm rounded-2xl border bg-gray-50">
                                        <option value="" disabled selected> -- Pilih Alasan -- </option>
                                        <option value="Informasi Rekening/E-Wallet Tidak Valid">Informasi
                                            Rekening/E-Wallet Tidak Valid</option>
                                        <option value="Nama Rekening Berbeda dengan Profil">Nama Rekening Berbeda
                                            dengan Profil</option>
                                        <option value="Indikasi Traffic Palsu / Kecurangan">Indikasi Traffic Palsu /
                                            Kecurangan</option>
                                        <option value="Saldo Tidak Mencukupi (System Error)">Saldo Tidak Mencukupi
                                            (System Error)</option>
                                        <option value="Lainnya">Lainnya (Tulis Manual)</option>
                                    </select>

                                    {{-- Textarea Manual --}}
                                    <div id="manualWithdrawalReasonDiv" class="hidden mt-3">
                                        <label for="manual_withdrawal_reason"
                                            class="block text-xs font-bold text-gray-700 uppercase tracking-wide mb-1">Keterangan
                                            Tambahan</label>
                                        <textarea id="manual_withdrawal_reason" rows="3"
                                            class="shadow-sm focus:ring-red-500 focus:border-red-500 mt-1 block w-full sm:text-sm border border-gray-300 rounded-xl p-3 bg-gray-50"
                                            placeholder="Contoh: Nomor rekening kurang satu digit..."></textarea>
                                    </div>
                                </div>
                            </div>
                        </div>
                    </div>

                    {{-- Tombol Action --}}
                    <div class="bg-gray-50 px-4 py-3 sm:px-6 sm:flex sm:flex-row-reverse gap-2">
                        <button type="submit"
                            class="w-full inline-flex justify-center rounded-xl border border-transparent shadow-sm px-4 py-2 bg-red-600 text-base font-bold text-white hover:bg-red-700 focus:outline-none sm:w-auto sm:text-sm transition">
                            Tolak Penarikan
                        </button>
                        <button type="button" onclick="closeWithdrawalRejectModal()"
                            class="mt-3 w-full inline-flex justify-center rounded-xl border border-gray-300 shadow-sm px-4 py-2 bg-white text-base font-bold text-gray-700 hover:bg-gray-100 focus:outline-none sm:mt-0 sm:w-auto sm:text-sm transition">
                            Batal
                        </button>
                    </div>
                </form>
            </div>
        </div>
    </div>

    {{-- 
    |--------------------------------------------------------------------------
    | JAVASCRIPT LOGIC
    |--------------------------------------------------------------------------
    --}}
    <script>
        // ----------------------------------------------------------------------
        // FUNGSI 1: MODAL REJECT DEPOSIT
        // ----------------------------------------------------------------------
        function openRejectModal(actionUrl, userName) {
            // 1. Reset Form agar bersih
            document.getElementById('rejectForm').reset();
            document.getElementById('manualReasonDiv').classList.add('hidden');

            // 2. Set URL Action (Route Laravel) & Nama User di Judul Modal
            document.getElementById('rejectForm').action = actionUrl;
            document.getElementById('modalUserName').innerText = userName;

            // 3. Tampilkan Modal (Hapus class hidden)
            document.getElementById('rejectModal').classList.remove('hidden');
        }

        function closeRejectModal() {
            document.getElementById('rejectModal').classList.add('hidden');
        }

        // ----------------------------------------------------------------------
        // FUNGSI 2: MODAL REJECT WITHDRAWAL
        // ----------------------------------------------------------------------
        function openWithdrawalRejectModal(actionUrl, userName) {
            // 1. Reset Form
            document.getElementById('rejectWithdrawalForm').reset();
            document.getElementById('manualWithdrawalReasonDiv').classList.add('hidden');

            // 2. Set URL Action & Nama User
            document.getElementById('rejectWithdrawalForm').action = actionUrl;
            document.getElementById('modalWithdrawalUserName').innerText = userName;

            // 3. Tampilkan Modal
            document.getElementById('rejectWithdrawalModal').classList.remove('hidden');
        }

        function closeWithdrawalRejectModal() {
            document.getElementById('rejectWithdrawalModal').classList.add('hidden');
        }

        // ----------------------------------------------------------------------
        // EVENT LISTENERS (Saat Halaman Dimuat)
        // ----------------------------------------------------------------------
        document.addEventListener("DOMContentLoaded", function() {

            // A. Listener untuk Dropdown Alasan Deposit
            const reasonSelect = document.getElementById('rejection_reason');
            const manualDiv = document.getElementById('manualReasonDiv');
            const manualText = document.getElementById('manual_reason');
            const rejectForm = document.getElementById('rejectForm');

            if (reasonSelect) {
                reasonSelect.addEventListener('change', function() {
                    // Jika pilih "Lainnya", tampilkan kotak teks manual
                    if (this.value === 'Lainnya') {
                        manualDiv.classList.remove('hidden');
                        manualText.setAttribute('required', 'required');
                    } else {
                        manualDiv.classList.add('hidden');
                        manualText.removeAttribute('required');
                    }
                });
            }

            // B. Listener Submit Form Deposit
            if (rejectForm) {
                rejectForm.addEventListener('submit', function(e) {
                    // Gabungkan nilai dropdown atau text manual ke input hidden 'reason'
                    const finalInput = document.getElementById('final_reject_reason');
                    finalInput.value = (reasonSelect.value === 'Lainnya') ? manualText.value : reasonSelect
                        .value;
                });
            }

            // C. Listener untuk Dropdown Alasan Withdrawal
            const wdReasonSelect = document.getElementById('withdrawal_rejection_reason');
            const wdManualDiv = document.getElementById('manualWithdrawalReasonDiv');
            const wdManualText = document.getElementById('manual_withdrawal_reason');
            const wdRejectForm = document.getElementById('rejectWithdrawalForm');

            if (wdReasonSelect) {
                wdReasonSelect.addEventListener('change', function() {
                    if (this.value === 'Lainnya') {
                        wdManualDiv.classList.remove('hidden');
                        wdManualText.setAttribute('required', 'required');
                    } else {
                        wdManualDiv.classList.add('hidden');
                        wdManualText.removeAttribute('required');
                    }
                });
            }

            // D. Listener Submit Form Withdrawal
            if (wdRejectForm) {
                wdRejectForm.addEventListener('submit', function(e) {
                    const finalWdInput = document.getElementById('final_withdrawal_reject_reason');
                    finalWdInput.value = (wdReasonSelect.value === 'Lainnya') ? wdManualText.value :
                        wdReasonSelect.value;
                });
            }

            // === CHART LOGIC (TIDAK BERUBAH) ===
            var labels = @json($chartLabels);
            var series = @json($chartSeries);
            var colorMap = {
                'Deposit': '#3b82f6',
                'Bounty Hold': '#a855f7',
                'Platform Fee': '#22c55e',
                'Payout': '#1e40af',
                'Reward': '#f59e0b',
                'Withdraw': '#ef4444',
                'Withdrawal': '#ef4444'
            };
            var dynamicColors = labels.map(label => colorMap[label] || '#94a3b8');

            var options = {
                series: [{
                    name: 'Total Nominal',
                    data: series
                }],
                chart: {
                    type: 'bar',
                    height: 300,
                    background: 'transparent',
                    toolbar: {
                        show: false
                    },
                    fontFamily: 'Inter, sans-serif',
                    foreColor: '#a6afbd'
                },
                colors: dynamicColors,
                plotOptions: {
                    bar: {
                        borderRadius: 8,
                        columnWidth: '45%',
                        distributed: true
                    }
                },
                dataLabels: {
                    enabled: false
                },
                xaxis: {
                    categories: labels,
                    labels: {
                        style: {
                            colors: '#b8c2cf',
                            fontSize: '12px',
                            fontWeight: 600
                        }
                    },
                    axisBorder: {
                        show: false
                    },
                    axisTicks: {
                        show: false
                    }
                },
                yaxis: {
                    labels: {
                        style: {
                            colors: '#a6afbd'
                        },
                        formatter: function(value) {
                            if (value >= 1000000) return (value / 1000000).toFixed(1) + " Jt";
                            if (value >= 1000) return (value / 1000).toFixed(0) + " Rb";
                            return value;
                        }
                    }
                },
                tooltip: {
                    theme: 'dark',
                    y: {
                        formatter: function(val) {
                            return "Rp " + val.toLocaleString('id-ID');
                        }
                    }
                },
                grid: {
                    borderColor: '#3a4452',
                    strokeDashArray: 4,
                    yaxis: {
                        lines: {
                            show: true
                        }
                    }
                },
                legend: {
                    show: false
                }
            };

            var chart = new ApexCharts(document.querySelector("#ledgerChart"), options);
            chart.render();
        });
    </script>
</x-app-layout>
