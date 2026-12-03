<x-app-layout>
    <div class="min-h-screen bg-[#f3f4f6] pt-32 pb-12">
        <div class="mx-auto max-w-6xl px-4 sm:px-6 lg:px-8">
            <div class="mb-8 flex flex-col gap-4 sm:flex-row sm:items-center sm:justify-between">
                <div>
                    <a href="{{ route('admin.campaigns.bulk.index') }}" class="mb-3 inline-flex items-center gap-2 text-xs font-black uppercase tracking-widest text-gray-500 hover:text-emerald-600">
                        <i class="fas fa-arrow-left"></i> Riwayat Batch
                    </a>
                    <h1 class="text-3xl font-black tracking-tight text-gray-900">Detail Batch Campaign</h1>
                    <p class="mt-2 text-sm text-gray-500">{{ $batch->batch_code }}</p>
                </div>
                <a href="{{ route('admin.campaigns.bulk.create') }}" class="inline-flex items-center justify-center gap-2 rounded-2xl bg-[#d8ff15] px-5 py-3 text-sm font-black text-gray-900 shadow-lg shadow-lime-200/60 transition hover:-translate-y-0.5">
                    <i class="fas fa-plus"></i> Buat Batch Baru
                </a>
            </div>

            <div class="mb-8 grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-4">
                <div class="card-timbul rounded-3xl p-5">
                    <p class="text-[10px] font-black uppercase tracking-widest text-gray-400">Publisher</p>
                    <p class="mt-2 font-black text-gray-900">{{ $batch->publisher->name ?? '-' }}</p>
                    <p class="mt-1 truncate text-xs text-gray-400">{{ $batch->publisher->email ?? '-' }}</p>
                </div>
                <div class="card-timbul rounded-3xl p-5">
                    <p class="text-[10px] font-black uppercase tracking-widest text-gray-400">Jumlah Campaign</p>
                    <p class="mt-2 text-2xl font-black text-gray-900">{{ $batch->campaign_count }}</p>
                </div>
                <div class="card-timbul rounded-3xl p-5">
                    <p class="text-[10px] font-black uppercase tracking-widest text-gray-400">Total Budget Batch</p>
                    <p class="mt-2 text-2xl font-black text-emerald-600">Rp{{ number_format((float) $batch->total_budget, 0, ',', '.') }}</p>
                </div>
                <div class="card-timbul rounded-3xl p-5">
                    <p class="text-[10px] font-black uppercase tracking-widest text-gray-400">Dibuat Oleh</p>
                    <p class="mt-2 font-black text-gray-900">{{ $batch->creator->name ?? 'Admin' }}</p>
                    <p class="mt-1 text-xs text-gray-400">{{ $batch->created_at->format('d M Y, H:i') }}</p>
                </div>
            </div>

            <div class="mb-6 rounded-2xl border border-amber-200 bg-amber-50 px-5 py-4 text-xs leading-relaxed text-amber-800">
                Setiap campaign pada batch ini memiliki status moderasi dan transaksi penahanan budget masing-masing. Jika satu campaign ditolak, proses refund mengikuti mekanisme campaign tersebut tanpa membatalkan campaign lainnya.
            </div>

            <div class="space-y-4">
                @forelse ($batch->bounties as $bounty)
                    @php
                        [$statusLabel, $statusClass] = match ($bounty->status) {
                            'pending_review' => ['Menunggu Moderasi', 'bg-amber-100 text-amber-700'],
                            'active' => ['Aktif', 'bg-emerald-100 text-emerald-700'],
                            'rejected' => ['Ditolak', 'bg-rose-100 text-rose-700'],
                            'completed' => ['Selesai', 'bg-sky-100 text-sky-700'],
                            'canceled' => ['Dibatalkan', 'bg-gray-200 text-gray-700'],
                            default => [ucfirst($bounty->status), 'bg-gray-100 text-gray-600'],
                        };
                    @endphp
                    <div class="card-timbul rounded-3xl p-5 sm:p-6">
                        <div class="flex flex-col gap-5 md:flex-row">
                            <div class="h-36 w-full shrink-0 overflow-hidden rounded-2xl bg-gray-200 md:w-56">
                                @if ($bounty->image_path)
                                    <img src="{{ asset('storage/' . $bounty->image_path) }}" alt="{{ $bounty->title }}" class="h-full w-full object-cover">
                                @else
                                    <div class="flex h-full items-center justify-center text-gray-400"><i class="fas fa-image text-3xl"></i></div>
                                @endif
                            </div>
                            <div class="min-w-0 flex-1">
                                <div class="mb-2 flex flex-wrap items-center gap-2">
                                    <span class="rounded-full bg-gray-200 px-3 py-1 text-[10px] font-black uppercase tracking-wider text-gray-600">{{ $bounty->category }}</span>
                                    <span class="rounded-full px-3 py-1 text-[10px] font-black {{ $statusClass }}">{{ $statusLabel }}</span>
                                </div>
                                <h2 class="text-xl font-black text-gray-900">{{ $bounty->title }}</h2>
                                <p class="mt-2 line-clamp-3 text-sm leading-relaxed text-gray-500">{{ $bounty->description }}</p>
                                <div class="mt-4 grid grid-cols-2 gap-3 lg:grid-cols-4">
                                    <div>
                                        <p class="text-[9px] font-black uppercase tracking-widest text-gray-400">Budget</p>
                                        <p class="mt-1 font-black text-gray-900">Rp{{ number_format((float) $bounty->reward_amount, 0, ',', '.') }}</p>
                                    </div>
                                    <div>
                                        <p class="text-[9px] font-black uppercase tracking-widest text-gray-400">Sisa Budget</p>
                                        <p class="mt-1 font-black text-gray-900">Rp{{ number_format((float) $bounty->remaining_budget, 0, ',', '.') }}</p>
                                    </div>
                                    <div>
                                        <p class="text-[9px] font-black uppercase tracking-widest text-gray-400">Platform</p>
                                        <p class="mt-1 font-bold text-gray-700">{{ implode(', ', $bounty->platform ?? []) }}</p>
                                    </div>
                                    <div>
                                        <p class="text-[9px] font-black uppercase tracking-widest text-gray-400">Deadline</p>
                                        <p class="mt-1 font-bold text-gray-700">{{ $bounty->deadline_at?->format('d M Y') ?? '-' }}</p>
                                    </div>
                                </div>
                                @if ($bounty->distribution_strategy === 'performance_tiered' && !empty($bounty->rules['tiers']))
                                    <div class="mt-4 flex flex-wrap gap-2">
                                        @foreach ($bounty->rules['tiers'] as $tier)
                                            <span class="rounded-xl bg-white/80 px-3 py-2 text-[10px] font-bold text-gray-600 shadow-sm">
                                                {{ number_format($tier['target_views']) }} views · Rp{{ number_format($tier['reward'], 0, ',', '.') }}
                                            </span>
                                        @endforeach
                                    </div>
                                @elseif ($bounty->distribution_strategy === 'cpm')
                                    <p class="mt-4 text-xs font-bold text-gray-600">CPM: Rp{{ number_format((float) $bounty->rate_per_view, 2, ',', '.') }} per view · Minimal {{ number_format((int) $bounty->min_views) }} views</p>
                                @endif
                                <div class="mt-4">
                                    <a href="{{ $bounty->source_link }}" target="_blank" rel="noopener noreferrer" class="inline-flex items-center gap-2 text-xs font-black text-emerald-700 hover:text-emerald-500">
                                        Buka link materi <i class="fas fa-external-link-alt text-[10px]"></i>
                                    </a>
                                </div>
                            </div>
                        </div>
                    </div>
                @empty
                    <div class="card-inset-panel rounded-3xl p-12 text-center text-sm text-gray-500">Belum ada campaign dalam batch ini.</div>
                @endforelse
            </div>
        </div>
    </div>
</x-app-layout>
