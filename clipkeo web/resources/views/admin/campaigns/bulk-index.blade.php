<x-app-layout>
    <div class="min-h-screen bg-[#f3f4f6] pt-32 pb-12">
        <div class="mx-auto max-w-7xl px-4 sm:px-6 lg:px-8">
            <div class="mb-8 flex flex-col gap-4 sm:flex-row sm:items-center sm:justify-between">
                <div>
                    <p class="mb-2 text-[10px] font-black uppercase tracking-[0.25em] text-emerald-600">Admin Workspace</p>
                    <h1 class="text-3xl font-black tracking-tight text-gray-900">Campaign Massal</h1>
                    <p class="mt-2 text-sm text-gray-500">Kelola pembuatan beberapa campaign atas nama satu Publisher.</p>
                </div>
                <a href="{{ route('admin.campaigns.bulk.create') }}"
                    class="inline-flex items-center justify-center gap-2 rounded-2xl bg-[#d8ff15] px-6 py-3 text-sm font-black text-gray-900 shadow-lg shadow-lime-200/60 transition hover:-translate-y-0.5 hover:shadow-xl">
                    <i class="fas fa-plus"></i>
                    Buat Batch Campaign
                </a>
            </div>

            @if (session('success'))
                <div class="mb-6 rounded-2xl border border-emerald-200 bg-emerald-50 px-5 py-4 text-sm font-bold text-emerald-700">
                    {{ session('success') }}
                </div>
            @endif

            @if (session('error'))
                <div class="mb-6 rounded-2xl border border-rose-200 bg-rose-50 px-5 py-4 text-sm font-bold text-rose-700">
                    {{ session('error') }}
                </div>
            @endif

            <div class="mb-6 grid grid-cols-1 gap-4 sm:grid-cols-3">
                <div class="card-timbul rounded-3xl p-5">
                    <p class="text-[10px] font-black uppercase tracking-widest text-gray-400">Total Batch</p>
                    <p class="mt-2 text-3xl font-black text-gray-900">{{ $batches->total() }}</p>
                </div>
                <div class="card-timbul rounded-3xl p-5">
                    <p class="text-[10px] font-black uppercase tracking-widest text-gray-400">Batas Budget per Batch</p>
                    <p class="mt-2 text-2xl font-black text-gray-900">Rp10.000.000</p>
                </div>
                <div class="card-timbul rounded-3xl p-5">
                    <p class="text-[10px] font-black uppercase tracking-widest text-gray-400">Alur Campaign</p>
                    <p class="mt-2 text-sm font-black text-emerald-600">Menunggu Moderasi Admin</p>
                </div>
            </div>

            <div class="card-inset-panel overflow-hidden rounded-3xl">
                <div class="border-b border-gray-200/70 px-6 py-5">
                    <h2 class="text-lg font-black text-gray-900">Riwayat Batch Campaign</h2>
                    <p class="mt-1 text-xs text-gray-500">Setiap campaign tetap tersimpan sebagai campaign terpisah di akun Publisher.</p>
                </div>

                <div class="overflow-x-auto">
                    <table class="min-w-full divide-y divide-gray-200/70">
                        <thead class="bg-white/50">
                            <tr class="text-left text-[10px] font-black uppercase tracking-widest text-gray-400">
                                <th class="px-6 py-4">Batch</th>
                                <th class="px-6 py-4">Publisher</th>
                                <th class="px-6 py-4">Campaign</th>
                                <th class="px-6 py-4">Total Budget</th>
                                <th class="px-6 py-4">Status</th>
                                <th class="px-6 py-4">Dibuat</th>
                                <th class="px-6 py-4 text-right">Aksi</th>
                            </tr>
                        </thead>
                        <tbody class="divide-y divide-gray-200/60 bg-white/30">
                            @forelse ($batches as $batch)
                                <tr class="text-sm text-gray-700 transition hover:bg-white/60">
                                    <td class="whitespace-nowrap px-6 py-5">
                                        <span class="font-black text-gray-900">{{ $batch->batch_code }}</span>
                                        <p class="mt-1 text-[10px] text-gray-400">Oleh {{ $batch->creator->name ?? 'Admin' }}</p>
                                    </td>
                                    <td class="whitespace-nowrap px-6 py-5">
                                        <p class="font-bold text-gray-800">{{ $batch->publisher->name ?? 'Publisher tidak tersedia' }}</p>
                                        <p class="text-xs text-gray-400">{{ $batch->publisher->email ?? '-' }}</p>
                                    </td>
                                    <td class="whitespace-nowrap px-6 py-5 font-bold">{{ $batch->bounties_count }}</td>
                                    <td class="whitespace-nowrap px-6 py-5 font-black text-gray-900">
                                        Rp{{ number_format((float) $batch->total_budget, 0, ',', '.') }}
                                    </td>
                                    <td class="whitespace-nowrap px-6 py-5">
                                        <div class="flex flex-wrap gap-1.5">
                                            @if ($batch->pending_review_count)
                                                <span class="rounded-full bg-amber-100 px-2.5 py-1 text-[10px] font-black text-amber-700">{{ $batch->pending_review_count }} Pending</span>
                                            @endif
                                            @if ($batch->active_count)
                                                <span class="rounded-full bg-emerald-100 px-2.5 py-1 text-[10px] font-black text-emerald-700">{{ $batch->active_count }} Aktif</span>
                                            @endif
                                            @if ($batch->rejected_count)
                                                <span class="rounded-full bg-rose-100 px-2.5 py-1 text-[10px] font-black text-rose-700">{{ $batch->rejected_count }} Ditolak</span>
                                            @endif
                                        </div>
                                    </td>
                                    <td class="whitespace-nowrap px-6 py-5 text-xs text-gray-500">{{ $batch->created_at->format('d M Y, H:i') }}</td>
                                    <td class="whitespace-nowrap px-6 py-5 text-right">
                                        <a href="{{ route('admin.campaigns.bulk.show', $batch) }}"
                                            class="inline-flex items-center gap-2 rounded-xl bg-gray-900 px-4 py-2 text-xs font-black text-white transition hover:bg-emerald-600">
                                            Detail <i class="fas fa-arrow-right text-[10px]"></i>
                                        </a>
                                    </td>
                                </tr>
                            @empty
                                <tr>
                                    <td colspan="7" class="px-6 py-16 text-center">
                                        <div class="mx-auto mb-4 flex h-14 w-14 items-center justify-center rounded-2xl bg-white text-gray-300 shadow-inner">
                                            <i class="fas fa-layer-group text-2xl"></i>
                                        </div>
                                        <p class="font-black text-gray-700">Belum ada batch campaign</p>
                                        <p class="mt-1 text-xs text-gray-400">Batch yang dibuat Admin akan muncul di sini.</p>
                                    </td>
                                </tr>
                            @endforelse
                        </tbody>
                    </table>
                </div>

                @if ($batches->hasPages())
                    <div class="border-t border-gray-200/70 px-6 py-4">{{ $batches->links() }}</div>
                @endif
            </div>
        </div>
    </div>
</x-app-layout>
