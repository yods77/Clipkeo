<x-app-layout>

        <x-slot name="header">
            <div class="flex justify-between items-center">
                <h2 class="font-semibold text-xl text-gray-800 leading-tight">
                    {{ __('Publisher Workspace') }}
                </h2>
                <span
                    class="px-3 py-1 bg-indigo-100 text-indigo-700 border border-indigo-200 rounded-2xl text-xs font-bold uppercase tracking-widest">
                    Publisher
                </span>
            </div>
        </x-slot>

        <div class="py-12 bg-[#f3f4f6] min-h-screen">
            <div class="max-w-7xl mx-auto sm:px-6 lg:px-8 space-y-8">

                {{-- [CARD] HEADER UTAMA / WELCOME BANNER --}}
                <div class="card-neumorphism relative overflow-hidden group border-none rounded-3xl">
                    <div class="p-8 relative z-10">
                        <div class="flex flex-col md:flex-row justify-between items-start md:items-center gap-6">
                            <div>
                                <h3 class="text-3xl font-bold text-gray-800 mb-2">
                                    Halo, {{ Auth::user()->name }}! 👋
                                </h3>
                                <p class="text-gray-500 text-lg max-w-2xl">
                                    Siap mencari clipper terbaik untuk campaignmu hari ini?
                                </p>
                            </div>

                            {{-- Action Buttons --}}
                            <div class="flex flex-wrap gap-4">
                                {{-- Button Buat Campaign (Timbul & Berwarna) --}}
                                <a href="{{ route('bounties.create') }}"
                                    class="btn-neumorph-primary !rounded-2xl py-3 px-8 text-indigo-600 font-bold hover:text-indigo-800 flex items-center gap-2 transition-all active:scale-95">
                                    <svg class="w-5 h-5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                                        <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2.5"
                                            d="M12 4v16m8-8H4"></path>
                                    </svg>
                                    <span>Buat Campaign</span>
                                </a>

                                {{-- Button Top Up (Timbul Standar) --}}
                                <a href="{{ route('deposits.create') }}"
                                    class="btn-neumorph-primary !rounded-2xl py-3 px-8 text-indigo-600 font-bold hover:text-indigo-800 flex items-center gap-2 transition-all active:scale-95">
                                    <svg class="w-5 h-5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                                        <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2.5"
                                            d="M12 6v6m0 0v6m0-6h6m-6 0H6"></path>
                                    </svg>
                                    <span>Top Up Saldo</span>
                                </a>
                            </div>
                        </div>
                    </div>

                    {{-- Dekorasi Background Abstrak (Tetap dipertahankan dengan gaya soft) --}}
                    <div
                        class="absolute -right-10 -bottom-10 transform rotate-12 group-hover:scale-110 transition-transform duration-700 pointer-events-none">
                        <img src="{{ asset('images/campaign.png') }}" alt="Badge"
                            class="w-48 h-48 object-contain opacity-10">
                    </div>
                </div>

                {{-- [CONTAINER] GRID STATISTIK (4 KARTU) --}}
                <div class="grid grid-cols-1 md:grid-cols-2 xl:grid-cols-4 gap-6">

                    {{-- [CARD 1] Misi Aktif (Blue Theme) --}}
                    <div class="card-timbul relative overflow-hidden group border-none rounded-3xl p-6">
                        <div class="relative z-10">
                            <p class="text-emerald-500 text-sm font-bold uppercase tracking-wider">Misi Aktif</p>
                            <p class="text-4xl font-black text-gray-900 mt-2">{{ $activeCampaigns }}</p>
                            <p class="text-xs text-gray-400 font-medium mt-1">Campaign berjalan</p>
                        </div>
                        {{-- Icon Background Overlay --}}
                        <div
                            class="absolute -right-6 -bottom-6 transform rotate-12 group-hover:scale-110 transition-transform duration-500">
                            <img src="{{ asset('images/misi.png') }}" alt="Badge"
                                class="w-40 h-40 object-contain opacity-10">
                        </div>
                    </div>

                    {{-- [CARD 2] Total Pelamar (Green Theme) --}}
                    <div class="card-timbul relative overflow-hidden group border-none rounded-3xl p-6">
                        <div class="relative z-10">
                            <p class="text-emerald-500 text-sm font-bold uppercase tracking-wider">Total Pelamar</p>
                            <p class="text-4xl font-black text-gray-900 mt-2">{{ $totalApplicants }}</p>
                            <p class="text-xs text-gray-400 font-medium mt-1">Content Creator</p>
                        </div>
                        {{-- Icon Background Overlay --}}
                        <div
                            class="absolute -right-6 -bottom-6 transform rotate-12 group-hover:scale-110 transition-transform duration-500">
                            <img src="{{ asset('images/people.png') }}" alt="Badge"
                                class="w-40 h-40 object-contain opacity-10">
                        </div>
                    </div>

                    {{-- [CARD 3] Sisa Saldo Utama (Indigo Theme) --}}
                    <div class="card-timbul relative overflow-hidden group border-none rounded-3xl p-6">
                        <div class="relative z-10">
                            <p class="text-emerald-500 text-sm font-bold uppercase tracking-wider">Saldo Utama</p>
                            <p class="text-3xl font-black text-gray-600 mt-2 truncate">
                                Rp {{ number_format($currentBalance, 0, ',', '.') }}
                            </p>
                            <p class="text-xs text-gray-400 font-medium mt-1">Wallet tersedia</p>
                        </div>
                        {{-- Icon Background Overlay --}}
                        <div
                            class="absolute -right-6 -bottom-6 transform rotate-12 group-hover:scale-110 transition-transform duration-500">
                            <img src="{{ asset('images/wallet.png') }}" alt="Badge"
                                class="w-40 h-40 object-contain opacity-10">
                        </div>
                    </div>

                    {{-- [CARD 4] Dana Tertahan (Amber Theme) --}}
                    <div class="card-timbul relative overflow-hidden group border-none rounded-3xl p-6">
                        <div class="relative z-10">
                            <p class="text-emerald-500 text-sm font-bold uppercase tracking-wider">Dana Escrow</p>
                            <p class="text-3xl font-black text-gray-600 mt-2 truncate">
                                Rp {{ number_format($lockedFunds ?? 0, 0, ',', '.') }}
                            </p>
                            <p class="text-xs text-gray-400 font-medium mt-1">Tertahan di campaign</p>
                        </div>
                        <div
                            class="absolute -right-6 -bottom-6 transform rotate-12 group-hover:scale-110 transition-transform duration-500">
                            <img src="{{ asset('images/escrow.png') }}" alt="Badge"
                                class="w-40 h-40 object-contain opacity-10">
                        </div>
                    </div>
                </div>

                {{-- [TABLE] KELOLA SAYEMBARA (BOUNTIES) --}}
                <div class="card-timbul overflow-hidden border-none rounded-3xl">
                    {{-- Header Kartu --}}
                    <div class="px-8 py-6 flex justify-between items-center">
                        <div>
                            <h3 class="text-xl font-extrabold text-gray-800">Kelola Sayembara</h3>
                            <p class="text-xs text-gray-400 mt-1 font-medium">Total: {{ $myBounties->count() }} Misi
                                Terdaftar</p>
                        </div>
                        {{-- Menghapus bg-gray-50/50 agar menyatu dengan card --}}
                    </div>

                    {{-- Area Tabel dengan Efek Inset (Cekung) --}}
                    <div class="mx-4 mb-4 card-inset-panel overflow-hidden">
                        <div class="overflow-x-auto max-h-[400px] overflow-y-auto custom-scrollbar">
                            <table class="w-full text-left text-sm text-gray-600 border-collapse">
                                <thead
                                    class="bg-gray-50/50 text-gray-400 uppercase text-[10px] tracking-widest font-bold border-b border-gray-100 sticky top-0 z-20">
                                    <tr>
                                        <th class="px-8 py-5">Judul Misi</th>
                                        <th class="px-8 py-5">Kategori</th>
                                        <th class="px-8 py-5">Reward</th>
                                        <th class="px-8 py-5">Sisa Anggaran</th>
                                        <th class="px-8 py-5 text-center">Pelamar</th>
                                        <th class="px-8 py-5 text-center">Status</th>
                                        <th class="px-8 py-5 text-right">Aksi</th>
                                    </tr>
                                </thead>
                                <tbody class="divide-y divide-gray-50">
                                    @forelse($myBounties as $bounty)
                                        <tr class="hover:bg-white/50 transition-colors duration-200">

                                            {{-- 1. JUDUL MISI --}}
                                            <td class="px-8 py-6">
                                                <div class="font-bold text-gray-800 text-sm leading-tight">
                                                    {{ $bounty->title }}</div>
                                                <div
                                                    class="text-[10px] text-gray-400 mt-1.5 flex items-center gap-1.5 font-medium">
                                                    <svg class="w-3.5 h-3.5" fill="none" stroke="currentColor"
                                                        viewBox="0 0 24 24">
                                                        <path stroke-linecap="round" stroke-linejoin="round"
                                                            stroke-width="2.5"
                                                            d="M12 8v4l3 3m6-3a9 9 0 11-18 0 9 9 0 0118 0z"></path>
                                                    </svg>
                                                    Deadline:
                                                    {{ \Carbon\Carbon::parse($bounty->deadline_at)->format('d M Y') }}
                                                </div>
                                            </td>

                                            {{-- 2. KATEGORI --}}
                                            <td class="px-8 py-5 align-middle text-left">
                                                @php
                                                    $catStyle = match ($bounty->distribution_strategy) {
                                                        'performance_tiered' => [
                                                            'label' => 'Performance',
                                                            'color' => 'text-amber-600',
                                                        ],
                                                        default => [
                                                            'label' => 'CPM',
                                                            'color' => 'text-emerald-500',
                                                        ],
                                                    };
                                                @endphp

                                                {{-- Wrapper dengan class card-timbul --}}
                                                <div
                                                    class="card-timbul inline-flex items-center justify-center px-2 py-1 border-none rounded-lg">
                                                    <span
                                                        class="text-[8px] font-black {{ $catStyle['color'] }} uppercase tracking-widest whitespace-nowrap">
                                                        {{ $catStyle['label'] }}
                                                    </span>
                                                </div>
                                            </td>

                                            {{-- 3. TOTAL REWARD --}}
                                            <td class="px-8 py-6">
                                                <span class="font-bold text-[12px] text-gray-700 font-mono">Rp.
                                                    {{ number_format($bounty->reward_amount, 0, ',', '.') }}</span>
                                            </td>

                                            {{-- 4. SISA DANA (DENGAN NEUMORPH BAR) --}}
                                            <td class="px-8 py-6">
                                                @php
                                                    $percent =
                                                        $bounty->reward_amount > 0
                                                            ? ($bounty->remaining_budget / $bounty->reward_amount) * 100
                                                            : 0;
                                                    $barColor =
                                                        $percent > 50
                                                            ? 'bg-green-500'
                                                            : ($percent > 20
                                                                ? 'bg-amber-500'
                                                                : 'bg-red-500');
                                                @endphp
                                                <div class="min-w-[140px]">
                                                    <div class="flex justify-between items-end mb-2">
                                                        <span class="text-[11px] font-bold text-gray-600 font-mono">
                                                            Rp.
                                                            {{ number_format($bounty->remaining_budget, 0, ',', '.') }}
                                                        </span>
                                                        <span
                                                            class="text-[10px] text-gray-400 font-black">{{ round($percent) }}%</span>
                                                    </div>
                                                    <div class="progress-track w-full h-2 rounded-full p-[2px]">
                                                        <div class="{{ $barColor }} h-full rounded-full transition-all duration-700 shadow-sm"
                                                            style="width: {{ $percent }}%"></div>
                                                    </div>
                                                </div>
                                            </td>

                                            {{-- 5. PELAMAR --}}
                                            <td class="px-8 py-5 align-middle">
                                                <div
                                                    class="card-timbul p-2 flex items-center justify-center min-w-[80px] rounded-lg">
                                                    @if ($bounty->submissions_count > 0)
                                                        <span
                                                            class="text-xs font-black text-gray-600 bg-gray-100 flex items-center gap-2">
                                                            <svg class="w-4 h-4" fill="none" stroke="currentColor"
                                                                viewBox="0 0 24 24">
                                                                <path stroke-linecap="round" stroke-linejoin="round"
                                                                    stroke-width="2.5"
                                                                    d="M17 20h5v-2a3 3 0 00-5.356-1.857M17 20H7m10 0v-2c0-.656-.126-1.283-.356-1.857M7 20H2v-2a3 3 0 015.356-1.857M7 20v-2c0-.656.126-1.283.356-1.857m0 0a5.002 5.002 0 019.288 0M15 7a3 3 0 11-6 0 3 3 0 016 0zm6 3a2 2 0 11-4 0 2 2 0 014 0zM7 10a2 2 0 11-4 0 2 2 0 014 0z">
                                                                </path>
                                                            </svg>
                                                            {{ $bounty->submissions_count }} Clipper
                                                        </span>
                                                    @else
                                                        <span
                                                            class="text-gray-300 text-xs italic font-medium">Kosong</span>
                                                    @endif
                                                </div>
                                            </td>

                                            {{-- 6. STATUS --}}
                                            <td class="px-8 py-6 text-center">
                                                @if ($bounty->status == 'active')
                                                    <span
                                                        class="card-timbul p-2 flex items-center justify-center min-w-[80px] rounded-lg flex items-center px-3 py-1.5 rounded-full text-[10px] font-black bg-green-50 text-green-600 uppercase tracking-widest">
                                                        <span
                                                            class="w-1.5 h-1.5 rounded-full bg-green-500 mr-2 animate-pulse"></span>
                                                        Aktif
                                                    </span>
                                                @elseif($bounty->status == 'pending_review')
                                                    <span
                                                        class="inline-flex items-center px-3 py-1.5 rounded-full text-[10px] font-black bg-amber-50 text-amber-600 border border-amber-100 uppercase tracking-widest">
                                                        Ditinjau
                                                    </span>
                                                @elseif($bounty->status == 'rejected')
                                                    <div class="flex items-center justify-center gap-2">
                                                        <span
                                                            class="inline-flex items-center px-3 py-1.5 rounded-full text-[10px] font-black bg-red-50 text-red-600 border border-red-100 uppercase tracking-widest">
                                                            Ditolak
                                                        </span>
                                                        @if ($bounty->rejection_reason)
                                                            <div class="group relative">
                                                                <div
                                                                    class="w-5 h-5 rounded-full bg-white border border-red-200 text-red-400 flex items-center justify-center text-[10px] font-bold cursor-help shadow-sm">
                                                                    ?</div>
                                                                <div
                                                                    class="absolute bottom-full mb-3 left-1/2 -translate-x-1/2 w-48 p-3 bg-gray-900 text-white text-[10px] rounded-xl shadow-2xl opacity-0 invisible group-hover:opacity-100 group-hover:visible transition-all z-[60] text-center">
                                                                    {{ $bounty->rejection_reason }}
                                                                    <div
                                                                        class="absolute top-full left-1/2 -translate-x-1/2 border-4 border-transparent border-t-gray-900">
                                                                    </div>
                                                                </div>
                                                            </div>
                                                        @endif
                                                    </div>
                                                @else
                                                    <span
                                                        class="px-3 py-1.5 rounded-full text-[10px] font-black bg-gray-100 text-gray-500 border border-gray-200 uppercase tracking-widest">
                                                        {{ $bounty->status }}
                                                    </span>
                                                @endif
                                            </td>

                                            {{-- 7. AKSI --}}
                                            <td class="px-8 py-6 text-right">
                                                <div class="flex justify-end gap-3">
                                                    @php
                                                        $isLocked =
                                                            in_array(strtolower($bounty->status), [
                                                                'completed',
                                                                'rejected',
                                                            ]) || $bounty->remaining_budget < 10000;
                                                        $pendingCount = $bounty->submissions
                                                            ->where('status', 'pending')
                                                            ->count();
                                                    @endphp

                                                    {{-- Tombol View --}}
                                                    <a href="{{ route('bounties.submissions', $bounty->id) }}"
                                                        class="btn-neumorph-primary !p-2.5 !rounded-xl relative group"
                                                        title="Lihat Pelamar">
                                                        <svg class="w-4 h-4 text-indigo-600" fill="none"
                                                            stroke="currentColor" viewBox="0 0 24 24">
                                                            <path stroke-linecap="round" stroke-linejoin="round"
                                                                stroke-width="2.5"
                                                                d="M15 12a3 3 0 11-6 0 3 3 0 016 0z"></path>
                                                            <path stroke-linecap="round" stroke-linejoin="round"
                                                                stroke-width="2.5"
                                                                d="M2.458 12C3.732 7.943 7.523 5 12 5c4.478 0 8.268 2.943 9.542 7-1.274 4.057-5.064 7-9.542 7-4.477 0-8.268-2.943-9.542-7z">
                                                            </path>
                                                        </svg>
                                                        @if ($pendingCount > 0)
                                                            <span class="absolute -top-1 -right-1 flex h-4 w-4 z-10">
                                                                <span
                                                                    class="animate-ping absolute inline-flex h-full w-full rounded-full bg-red-400 opacity-75"></span>
                                                                <span
                                                                    class="relative inline-flex rounded-full h-4 w-4 bg-red-500 text-[8px] text-white items-center justify-center font-bold">{{ $pendingCount }}</span>
                                                            </span>
                                                        @endif
                                                    </a>

                                                    {{-- Tombol Edit --}}
                                                    @if (!$isLocked)
                                                        <a href="{{ route('bounties.edit', $bounty->id) }}"
                                                            class="btn-neumorph-primary !p-2.5 !rounded-xl text-gray-500 hover:text-green-600"
                                                            title="Edit">
                                                            <svg class="w-4 h-4" fill="none" stroke="currentColor"
                                                                viewBox="0 0 24 24">
                                                                <path stroke-linecap="round" stroke-linejoin="round"
                                                                    stroke-width="2.5"
                                                                    d="M15.232 5.232l3.536 3.536m-2.036-5.036a2.5 2.5 0 113.536 3.536L6.5 21.036H3v-3.572L16.732 3.732z">
                                                                </path>
                                                            </svg>
                                                        </a>
                                                    @endif

                                                    {{-- Tombol Hapus --}}
                                                    @if (!$isLocked && $bounty->submissions_count == 0)
                                                        <form action="{{ route('bounties.destroy', $bounty->id) }}"
                                                            method="POST"
                                                            onsubmit="return confirm('Hapus bounty ini?');">
                                                            @csrf @method('DELETE')
                                                            <button type="submit"
                                                                class="btn-neumorph-primary !p-2.5 !rounded-xl text-red-400 hover:text-red-600"
                                                                title="Hapus">
                                                                <svg class="w-4 h-4" fill="none"
                                                                    stroke="currentColor" viewBox="0 0 24 24">
                                                                    <path stroke-linecap="round"
                                                                        stroke-linejoin="round" stroke-width="2.5"
                                                                        d="M19 7l-.867 12.142A2 2 0 0116.138 21H7.862a2 2 0 01-1.995-1.858L5 7m5 4v6m4-6v6m1-10V4a1 1 0 00-1-1h-4a1 1 0 00-1 1v3M4 7h16">
                                                                    </path>
                                                                </svg>
                                                            </button>
                                                        </form>
                                                    @endif
                                                </div>
                                            </td>
                                        </tr>
                                    @empty
                                        <tr>
                                            <td colspan="7" class="px-8 py-20 text-center">
                                                <div class="flex flex-col items-center justify-center opacity-40">
                                                    <div
                                                        class="progress-track w-16 h-16 rounded-full flex items-center justify-center mb-4">
                                                        <svg class="w-8 h-8 text-gray-400" fill="none"
                                                            stroke="currentColor" viewBox="0 0 24 24">
                                                            <path stroke-linecap="round" stroke-linejoin="round"
                                                                stroke-width="2"
                                                                d="M20 13V6a2 2 0 00-2-2H6a2 2 0 00-2 2v7m16 0v5a2 2 0 01-2 2H6a2 2 0 01-2-2v-5m16 0h-2.586a1 1 0 00-.707.293l-2.414 2.414a1 1 0 01-.707.293h-3.172a1 1 0 01-.707-.293l-2.414-2.414A1 1 0 006.586 13H4">
                                                            </path>
                                                        </svg>
                                                    </div>
                                                    <p
                                                        class="text-gray-500 font-bold uppercase tracking-widest text-xs">
                                                        Belum ada sayembara</p>
                                                </div>
                                            </td>
                                        </tr>
                                    @endforelse
                                </tbody>
                            </table>
                        </div>
                    </div>
                </div>

                {{-- [TABLE] RIWAYAT DEPOSIT --}}
                <div class="card-timbul overflow-hidden border-none rounded-3xl">
                    {{-- Header Kartu --}}
                    <div class="px-8 py-6 flex justify-between items-center">
                        <div>
                            <h3 class="text-xl font-extrabold text-gray-800">Riwayat Deposit</h3>
                            <p class="text-xs text-gray-400 mt-1 font-medium">Transaksi terakhir akun Anda</p>
                        </div>
                        <a href="{{ route('deposits.create') }}"
                            class="btn-neumorph-primary !py-2 !px-5 !text-[11px] font-black text-indigo-600 uppercase tracking-wider !rounded-full">
                            + Deposit Baru
                        </a>
                    </div>

                    {{-- Area Tabel dengan Efek Inset (Cekung) --}}
                    <div class="mx-4 mb-5 card-neumorphism overflow-hidden rounded-3xl">
                        <div class="overflow-x-auto max-h-[350px] overflow-y-auto custom-scrollbar">
                            <table class="w-full text-left text-sm text-gray-600 border-collapse">
                                <thead
                                    class="bg-gray-50/50 text-gray-400 uppercase text-[10px] tracking-widest font-bold border-b border-gray-100 sticky top-0 z-20">
                                    <tr>
                                        <th class="px-8 py-5">Tanggal</th>
                                        <th class="px-8 py-5">Ref ID</th>
                                        <th class="px-8 py-5">Jumlah</th>
                                        <th class="px-8 py-5 text-center">Status</th>
                                    </tr>
                                </thead>
                                <tbody class="divide-y divide-gray-50">
                                    @forelse($myDeposits as $deposit)
                                        <tr class="hover:bg-white/50 transition-colors duration-200">
                                            {{-- 1. TANGGAL --}}
                                            <td class="px-8 py-6 whitespace-nowrap">
                                                <div class="font-bold text-gray-700 text-sm">
                                                    {{ \Carbon\Carbon::parse($deposit->created_at)->format('d M Y') }}
                                                </div>
                                                <div class="text-[11px] text-gray-400 mt-0.5 font-medium">
                                                    {{ \Carbon\Carbon::parse($deposit->created_at)->format('H:i') }}
                                                    WIB
                                                </div>
                                            </td>

                                            {{-- 2. REF ID --}}
                                            <td class="px-8 py-6">
                                                <span
                                                    class="font-mono text-[11px] text-gray-500 bg-white/40 px-2 py-1 rounded-md border border-white/60">
                                                    {{ $deposit->reference_id }}
                                                </span>
                                            </td>

                                            {{-- 3. JUMLAH --}}
                                            <td class="px-8 py-6">
                                                <div class="text-green-600 font-black text-base">
                                                    Rp {{ number_format($deposit->amount, 0, ',', '.') }}
                                                </div>
                                            </td>

                                            {{-- 4. STATUS --}}
                                            <td class="px-8 py-6 text-center align-middle">
                                                <div class="flex justify-center">
                                                    @if ($deposit->status == 'pending')
                                                        <div
                                                            class="card-timbul inline-flex items-center px-4 py-1.5 rounded-full border-none">
                                                            <span
                                                                class="text-[10px] font-black text-amber-600 uppercase tracking-widest flex items-center gap-1.5">
                                                                <span
                                                                    class="w-1.5 h-1.5 rounded-full bg-amber-500 animate-pulse"></span>
                                                                Pending
                                                            </span>
                                                        </div>
                                                    @elseif($deposit->status == 'success')
                                                        <div
                                                            class="card-timbul inline-flex items-center px-4 py-1.5 rounded-full border-none">
                                                            <span
                                                                class="text-[10px] font-black text-green-600 uppercase tracking-widest">
                                                                Berhasil
                                                            </span>
                                                        </div>
                                                    @elseif($deposit->status == 'failed')
                                                        <div class="group relative inline-block">
                                                            <div
                                                                class="card-timbul inline-flex items-center px-4 py-1.5 rounded-full border-none cursor-help">
                                                                <span
                                                                    class="text-[10px] font-black text-red-600 uppercase tracking-widest">
                                                                    Ditolak
                                                                </span>
                                                            </div>
                                                            {{-- Tooltip Alasan --}}
                                                            <div
                                                                class="absolute bottom-full mb-3 left-1/2 -translate-x-1/2 w-48 p-3 bg-gray-900 text-white text-[10px] rounded-xl shadow-2xl opacity-0 invisible group-hover:opacity-100 group-hover:visible transition-all z-[60] text-center leading-relaxed">
                                                                <p
                                                                    class="font-bold text-red-300 mb-1 uppercase tracking-wider">
                                                                    Alasan Penolakan:</p>
                                                                {{ $deposit->rejection_reason ?? 'Tidak ada alasan spesifik.' }}
                                                                <div
                                                                    class="absolute top-full left-1/2 -translate-x-1/2 border-4 border-transparent border-t-gray-900">
                                                                </div>
                                                            </div>
                                                        </div>
                                                    @endif
                                                </div>
                                            </td>
                                        </tr>
                                    @empty
                                        <tr>
                                            <td colspan="4" class="px-8 py-20 text-center">
                                                <div class="flex flex-col items-center justify-center opacity-40">
                                                    <div
                                                        class="progress-track w-16 h-16 rounded-full flex items-center justify-center mb-4">
                                                        <svg class="w-8 h-8 text-gray-400" fill="none"
                                                            stroke="currentColor" viewBox="0 0 24 24">
                                                            <path stroke-linecap="round" stroke-linejoin="round"
                                                                stroke-width="2"
                                                                d="M12 8c-1.657 0-3 .895-3 2s1.343 2 3 2 3 .895 3 2-1.343 2-3 2m0-8c1.11 0 2.08.402 2.599 1M12 8V7m0 1v8m0 0v1m0-1c-1.11 0-2.08-.402-2.599-1M21 12a9 9 0 11-18 0 9 9 0 0118 0z">
                                                            </path>
                                                        </svg>
                                                    </div>
                                                    <p
                                                        class="text-gray-500 font-bold uppercase tracking-widest text-xs italic">
                                                        Belum ada riwayat deposit</p>
                                                </div>
                                            </td>
                                        </tr>
                                    @endforelse
                                </tbody>
                            </table>
                        </div>
                    </div>
                </div>
            </div>
        </div>
</x-app-layout>
