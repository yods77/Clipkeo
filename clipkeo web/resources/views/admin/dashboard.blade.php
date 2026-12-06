<x-app-layout>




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
                    <p class="ck-eyebrow">WORKSPACE / OVERVIEW</p>
                    <h1>Dashboard Admin</h1>
                    <p class="ck-subtitle">Pantau keuangan dan aktivitas operasional Clipkeo.</p>
                </div>
                <a class="ck-pill ck-primary" href="#withdrawals"><i class="fa-solid fa-arrow-down" aria-hidden="true"></i> Lihat antrian penarikan</a>
            </header>

            <section class="ck-metrics" aria-label="Statistik operasional">
                <x-workspace-stat label="Penarikan pending" :value="$pendingWithdrawalsCount" icon="fa-arrow-up-right-from-square" variant="amber" href="#withdrawals" />
                <x-workspace-stat label="Deposit pending" :value="$pendingDepositsCount" icon="fa-arrow-down" variant="amber" />
                <x-workspace-stat label="Total pengguna" :value="$totalUsers" icon="fa-users" :href="route('admin.users.index')" />
                <x-workspace-stat label="Campaign aktif" :value="$activeBounties" icon="fa-bullhorn" :href="route('bounties.index')" />
            </section>

            @php
                $fundTotal = max(0, (float) $totalUserBalances) + max(0, (float) $totalEscrowBounties);
                $walletShare = $fundTotal > 0 ? max(0, (float) $totalUserBalances) / $fundTotal * 100 : 0;
                $ledgerRows = collect($chartLabels)->map(fn($label, $index) => [
                    'label' => $label, 'amount' => max(0, (float) ($chartSeries[$index] ?? 0)),
                ])->sortByDesc('amount')->values();
                $ledgerMax = (float) ($ledgerRows->max('amount') ?? 0);
                $ledgerNames = ['Deposit' => 'Deposit', 'Bounty Hold' => 'Dana campaign', 'Bounty Prize' => 'Hadiah campaign', 'Bounty Refund' => 'Refund campaign', 'Withdrawal' => 'Penarikan', 'Withdraw' => 'Penarikan', 'Withdrawal Refund' => 'Refund penarikan', 'Platform Fee' => 'Biaya platform'];
            @endphp

            <section class="ck-analysis" aria-label="Ringkasan keuangan">
                <article class="ck-panel ck-chart" id="ledgerChart">
                    <div class="ck-panel-heading">
                        <div><h2>Volume transaksi</h2><p>Akumulasi nominal ledger berdasarkan jenis</p></div>
                        <span class="ck-period"><i class="fa-regular fa-calendar" aria-hidden="true"></i> Seluruh riwayat</span>
                    </div>
                    <div class="ck-ledger-key"><span>Jenis transaksi</span><span>Nominal (IDR)</span></div>
                    <div class="ck-ledger-rows" role="list" aria-label="Volume per jenis transaksi">
                        @forelse ($ledgerRows as $row)
                            <div class="ck-ledger-row" role="listitem">
                                <div class="ck-ledger-label"><span>{{ $ledgerNames[$row['label']] ?? $row['label'] }}</span><strong>Rp {{ number_format($row['amount'], 0, ',', '.') }}</strong></div>
                                <div class="ck-ledger-track" aria-hidden="true"><span class="{{ $row['label'] === 'Deposit' ? 'ck-bar-highlight' : '' }}" style="width: {{ $ledgerMax > 0 ? min(100, $row['amount'] / $ledgerMax * 100) : 0 }}%"></span></div>
                            </div>
                        @empty
                            <div class="ck-empty"><i class="fa-solid fa-chart-simple" aria-hidden="true"></i><strong>Belum ada transaksi</strong><span>Volume akan tampil setelah transaksi tercatat.</span></div>
                        @endforelse
                    </div>
                    <div class="ck-panel-foot"><span>Nominal absolut · semua status</span><a href="{{ route('wallet.index') }}">Lihat transaksi <i class="fa-solid fa-chevron-right" aria-hidden="true"></i></a></div>
                </article>

                <div class="ck-finance-stack">
                    <article class="ck-panel ck-funds">
                        <div class="ck-panel-heading"><div><h2>Komposisi dana</h2><p>Saldo pengguna dan escrow aktif</p></div><span class="ck-period">IDR</span></div>
                        <div class="ck-fund-total"><span>Total dana terendap</span><strong>Rp {{ number_format($totalEscrowFunds, 0, ',', '.') }}</strong></div>
                        <div class="ck-composition">
                            <div class="ck-donut {{ $fundTotal > 0 ? '' : 'ck-donut-empty' }}" style="--ck-share: {{ $walletShare }}%" role="img" aria-label="{{ $fundTotal > 0 ? 'Saldo pengguna '.round($walletShare).'% dan escrow '.round(100-$walletShare).'%' : 'Tidak ada dana' }}"><span>{{ $fundTotal > 0 ? round(100-$walletShare).'%' : '—' }}<small>Escrow</small></span></div>
                            <div class="ck-composition-detail">
                                <div class="ck-fund-item"><span><i class="ck-legend-wallet"></i> Saldo pengguna</span><strong>Rp {{ number_format($totalUserBalances, 0, ',', '.') }}</strong></div>
                                <div class="ck-fund-item"><span><i class="ck-legend-escrow"></i> Escrow campaign</span><strong>Rp {{ number_format($totalEscrowBounties, 0, ',', '.') }}</strong></div>
                            </div>
                        </div>
                        <p class="ck-fund-note">Kewajiban dana platform, bukan saldo bank atau Xendit.</p>
                    </article>
                    <article class="ck-panel ck-revenue">
                        <div class="ck-revenue-icon"><i class="fa-solid fa-coins" aria-hidden="true"></i></div>
                        <div><p>Revenue platform</p><strong>Rp {{ number_format($platformRevenue, 0, ',', '.') }}</strong><small>Akumulasi biaya platform pada ledger</small></div>
                        <a href="#ledgerChart" class="ck-revenue-link" aria-label="Lihat volume ledger"><i class="fa-solid fa-arrow-up-right-from-square" aria-hidden="true"></i></a>
                    </article>
                </div>
            </section>

            <div class="ck-ops-title"><div><h2>Aktivitas operasional</h2><p class="ck-subtitle">Permintaan terbaru yang membutuhkan perhatian.</p></div><span class="ck-meta">10 penarikan · 5 pesan terbaru (maks.)</span></div>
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
                                        <td colspan="3" class="ck-empty-cell">
                                            <div class="ck-empty">
                                                <div
                                                    class="w-12 h-12 bg-gray-100 rounded-full flex items-center justify-center mb-3">
                                                    <svg class="w-6 h-6 text-gray-300" fill="none"
                                                        stroke="currentColor" viewBox="0 0 24 24">
                                                        <path stroke-linecap="round" stroke-linejoin="round"
                                                            stroke-width="2"
                                                            d="M9 12l2 2 4-4m6 2a9 9 0 11-18 0 9 9 0 0118 0z"></path>
                                                    </svg>
                                                </div>
                                                <strong>Tidak ada antrian</strong><span>Penarikan baru akan tampil di sini.</span>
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
                                <tr><td colspan="4" class="ck-empty-cell"><div class="ck-empty"><i class="fa-regular fa-envelope" aria-hidden="true"></i><strong>Belum ada pesan</strong><span>Pesan pengguna akan tampil di sini.</span></div></td></tr>
                            @endforelse
                        </tbody>
                    </table>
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

        });
    </script>
</x-app-layout>
