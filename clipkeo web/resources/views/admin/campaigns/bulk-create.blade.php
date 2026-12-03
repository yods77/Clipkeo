<x-app-layout>
    <div class="min-h-screen bg-[#f3f4f6] pt-32 pb-12">
        <div class="mx-auto max-w-6xl px-4 sm:px-6 lg:px-8">
            <div class="mb-8 flex flex-col gap-4 sm:flex-row sm:items-center sm:justify-between">
                <div>
                    <a href="{{ route('admin.campaigns.bulk.index') }}" class="mb-3 inline-flex items-center gap-2 text-xs font-black uppercase tracking-widest text-gray-500 hover:text-emerald-600">
                        <i class="fas fa-arrow-left"></i> Riwayat Batch
                    </a>
                    <h1 class="text-3xl font-black tracking-tight text-gray-900">Buat Campaign Massal</h1>
                    <p class="mt-2 text-sm text-gray-500">Enam campaign sudah disiapkan otomatis. Periksa brief dan reward, lalu unggah banner sesuai nama file pada setiap campaign.</p>
                </div>
                <div class="rounded-2xl border border-lime-200 bg-lime-50 px-5 py-3 text-right">
                    <p class="text-[9px] font-black uppercase tracking-widest text-gray-500">Batas Budget Batch</p>
                    <p class="text-xl font-black text-gray-900">Rp10.000.000</p>
                </div>
            </div>

            @if ($errors->any())
                <div class="mb-6 rounded-2xl border border-rose-200 bg-rose-50 px-5 py-4">
                    <p class="mb-2 text-sm font-black text-rose-700">Periksa kembali data campaign:</p>
                    <ul class="list-inside list-disc space-y-1 text-xs text-rose-600">
                        @foreach ($errors->all() as $error)
                            <li>{{ $error }}</li>
                        @endforeach
                    </ul>
                </div>
            @endif

            @if ($publishers->isEmpty())
                <div class="rounded-3xl border border-amber-200 bg-amber-50 p-6 text-sm font-bold text-amber-800">
                    Belum ada akun dengan role Publisher. Buat atau aktifkan akun Publisher terlebih dahulu.
                </div>
            @else
                <form action="{{ route('admin.campaigns.bulk.store') }}" method="POST" enctype="multipart/form-data"
                    class="space-y-6"
                    x-data="{
                        campaigns: @js($campaignPresets),
                        nextId: 7,
                        totalBudget: @js($presetTotalBudget),
                        walletBalance: 0,
                        maxBudget: {{ $maxBatchBudget }},
                        addCampaign() {
                            if (this.campaigns.length >= {{ $maxCampaigns }}) return;
                            this.campaigns.push({
                                id: this.nextId++,
                                image_filename: 'Pilih banner campaign',
                                title: '',
                                category: 'Brand Campaign',
                                description: '',
                                source_link: '',
                                deadline_at: '2026-12-17',
                                platform: ['tiktok', 'youtube_shorts', 'instagram_reels'],
                                reward_amount: 50000,
                                distribution_strategy: 'performance_tiered',
                                tiers: [
                                    { target_views: 10000, reward: 50000 },
                                    { target_views: '', reward: '' },
                                    { target_views: '', reward: '' }
                                ],
                                required_hashtags: '',
                                required_mentions: ''
                            });
                            this.updateTotal();
                        },
                        removeCampaign(id) {
                            if (this.campaigns.length > 1) {
                                this.campaigns = this.campaigns.filter(campaign => campaign.id !== id);
                                this.updateTotal();
                            }
                        },
                        updateTotal() {
                            this.totalBudget = this.campaigns.reduce((sum, campaign) => sum + (Number(campaign.reward_amount) || 0), 0);
                        },
                        formatMoney(value) {
                            return new Intl.NumberFormat('id-ID', { maximumFractionDigits: 0 }).format(value || 0);
                        }
                    }"
                    @input="updateTotal()">

                    @csrf

                    <section class="card-timbul rounded-3xl p-6 sm:p-8">
                        <div class="mb-5">
                            <h2 class="text-lg font-black text-gray-900">1. Pilih Akun Publisher</h2>
                            <p class="mt-1 text-xs text-gray-500">Semua campaign dalam batch ini akan menjadi milik Publisher yang dipilih.</p>
                        </div>
                        <label class="mb-2 block text-[10px] font-black uppercase tracking-widest text-gray-400">Akun Publisher</label>
                        <select name="publisher_id" required
                            @change="walletBalance = Number($event.target.selectedOptions[0]?.dataset.balance || 0)"
                            class="input-neumorph-inset w-full rounded-2xl border-0 px-5 py-4 text-sm font-bold text-gray-800 outline-none focus:ring-2 focus:ring-emerald-500/20">
                            <option value="">-- Pilih Publisher --</option>
                            @foreach ($publishers as $publisher)
                                <option value="{{ $publisher->id }}" data-balance="{{ (float) $publisher->wallet_balance }}">
                                    {{ $publisher->name }} — {{ $publisher->email }}
                                </option>
                            @endforeach
                        </select>
                        <div class="mt-4 grid grid-cols-1 gap-3 sm:grid-cols-3">
                            <div class="progress-track rounded-2xl p-4">
                                <p class="text-[9px] font-black uppercase tracking-widest text-gray-400">Saldo Publisher</p>
                                <p class="mt-1 text-lg font-black text-gray-900" x-text="'Rp' + formatMoney(walletBalance)">Rp0</p>
                            </div>
                            <div class="progress-track rounded-2xl p-4">
                                <p class="text-[9px] font-black uppercase tracking-widest text-gray-400">Total Budget Campaign</p>
                                <p class="mt-1 text-lg font-black text-emerald-600" x-text="'Rp' + formatMoney(totalBudget)">Rp10.000.000</p>
                            </div>
                            <div class="progress-track rounded-2xl p-4">
                                <p class="text-[9px] font-black uppercase tracking-widest text-gray-400">Sisa dari Batas Batch</p>
                                <p class="mt-1 text-lg font-black text-gray-900" x-text="'Rp' + formatMoney(Math.max(0, maxBudget - totalBudget))">Rp10.000.000</p>
                            </div>
                        </div>
                        <p class="mt-3 text-[11px] leading-relaxed text-gray-500">Sistem akan memeriksa saldo aktual Publisher sebelum menyimpan. Total budget batch tidak boleh melebihi Rp10.000.000.</p>
                    </section>

                    <div class="flex flex-col gap-3 sm:flex-row sm:items-center sm:justify-between">
                        <div>
                            <h2 class="text-xl font-black text-gray-900">2. Detail Campaign</h2>
                            <p class="mt-1 text-xs text-gray-500">Isi data, banner, link materi, dan budget secara terpisah untuk setiap campaign.</p>
                        </div>
                        <button type="button" @click="addCampaign()" :disabled="campaigns.length >= {{ $maxCampaigns }}"
                            class="inline-flex items-center justify-center gap-2 rounded-xl bg-gray-900 px-5 py-3 text-xs font-black text-white transition hover:bg-emerald-600 disabled:cursor-not-allowed disabled:opacity-40">
                            <i class="fas fa-plus"></i> Tambah Campaign
                        </button>
                    </div>

                    <template x-for="(campaign, index) in campaigns" :key="campaign.id">
                        <section class="card-timbul rounded-3xl p-5 sm:p-7">
                            <div class="mb-6 flex items-center justify-between border-b border-gray-200/70 pb-4">
                                <div class="flex items-center gap-3">
                                    <span class="flex h-9 w-9 items-center justify-center rounded-xl bg-[#d8ff15] text-sm font-black text-gray-900" x-text="index + 1"></span>
                                    <div>
                                        <h3 class="font-black text-gray-900" x-text="'Campaign ' + (index + 1)"></h3>
                                        <p class="text-[10px] text-gray-400">Detail dan budget campaign ini berdiri sendiri.</p>
                                    </div>
                                </div>
                                <button type="button" @click="removeCampaign(campaign.id)" x-show="campaigns.length > 1"
                                    class="rounded-xl px-3 py-2 text-[10px] font-black uppercase tracking-wider text-rose-500 transition hover:bg-rose-50">
                                    <i class="fas fa-trash mr-1"></i> Hapus
                                </button>
                            </div>

                            <div class="grid grid-cols-1 gap-5 md:grid-cols-2">
                                <div class="space-y-2">
                                    <label class="block text-[10px] font-black uppercase tracking-widest text-gray-400">Judul Campaign</label>
                                    <input type="text" :name="'campaigns[' + index + '][title]'" x-model="campaign.title" required maxlength="255"
                                        placeholder="Masukkan judul campaign"
                                        class="input-neumorph-inset w-full rounded-xl border-0 px-4 py-3 text-sm font-bold text-gray-800">
                                </div>
                                <div class="space-y-2">
                                    <label class="block text-[10px] font-black uppercase tracking-widest text-gray-400">Kategori</label>
                                    <input type="text" :name="'campaigns[' + index + '][category]'" x-model="campaign.category" :list="'campaign-category-options-' + campaign.id" required
                                        placeholder="Contoh: Brand Campaign"
                                        class="input-neumorph-inset w-full rounded-xl border-0 px-4 py-3 text-sm font-bold text-gray-800">
                                    <datalist :id="'campaign-category-options-' + campaign.id">
                                        <option value="Brand Campaign"></option>
                                        <option value="Stream Clipping"></option>
                                        <option value="Podcast Clipping"></option>
                                        <option value="Music Clipping"></option>
                                        <option value="UGC Campaign"></option>
                                        <option value="Miscellaneous"></option>
                                    </datalist>
                                </div>
                                <div class="space-y-2 md:col-span-2">
                                    <label class="block text-[10px] font-black uppercase tracking-widest text-gray-400">Banner Campaign</label>
                                    <input type="file" :name="'campaigns[' + index + '][image]'" accept=".jpg,.jpeg,.png,.gif,.webp" required
                                        class="block w-full rounded-xl border border-dashed border-gray-300 bg-white/60 px-4 py-4 text-xs font-bold text-gray-600 file:mr-4 file:rounded-lg file:border-0 file:bg-gray-900 file:px-4 file:py-2 file:text-[10px] file:font-black file:uppercase file:text-white">
                                    <p class="text-[10px] text-gray-400">Pilih file: <strong x-text="campaign.image_filename"></strong>. JPG, PNG, GIF, atau WEBP, maksimal 4 MB.</p>
                                </div>
                                <div class="space-y-2 md:col-span-2">
                                    <label class="block text-[10px] font-black uppercase tracking-widest text-gray-400">Deskripsi dan Ketentuan</label>
                                    <textarea :name="'campaigns[' + index + '][description]'" x-model="campaign.description" required rows="4"
                                        placeholder="Jelaskan brief, ketentuan konten, dan hal yang wajib dilakukan Clipper."
                                        class="input-neumorph-inset w-full rounded-xl border-0 px-4 py-3 text-sm text-gray-800"></textarea>
                                </div>
                                <div class="space-y-2">
                                    <label class="block text-[10px] font-black uppercase tracking-widest text-gray-400">Link Materi / Referensi</label>
                                    <input type="url" :name="'campaigns[' + index + '][source_link]'" x-model="campaign.source_link" required
                                        placeholder="https://drive.google.com/..."
                                        class="input-neumorph-inset w-full rounded-xl border-0 px-4 py-3 text-sm font-bold text-gray-800">
                                    <p class="text-[10px] text-gray-400">Google Drive, Dropbox, OneDrive, WeTransfer, TikTok, Instagram, atau YouTube.</p>
                                </div>
                                <div class="space-y-2">
                                    <label class="block text-[10px] font-black uppercase tracking-widest text-gray-400">Deadline Campaign</label>
                                    <input type="date" :name="'campaigns[' + index + '][deadline_at]'" x-model="campaign.deadline_at" min="{{ now()->addDay()->toDateString() }}" required
                                        class="input-neumorph-inset w-full rounded-xl border-0 px-4 py-3 text-sm font-bold text-gray-800">
                                </div>
                                <div class="space-y-3 md:col-span-2">
                                    <label class="block text-[10px] font-black uppercase tracking-widest text-gray-400">Platform yang Diizinkan</label>
                                    <div class="flex flex-wrap gap-3">
                                        <label class="flex items-center gap-2 rounded-xl bg-white/70 px-4 py-3 text-xs font-bold text-gray-700 shadow-sm">
                                            <input type="checkbox" :name="'campaigns[' + index + '][platform][]'" value="tiktok" x-model="campaign.platform" class="rounded border-gray-300 text-emerald-600 focus:ring-emerald-500"> TikTok
                                        </label>
                                        <label class="flex items-center gap-2 rounded-xl bg-white/70 px-4 py-3 text-xs font-bold text-gray-700 shadow-sm">
                                            <input type="checkbox" :name="'campaigns[' + index + '][platform][]'" value="youtube_shorts" x-model="campaign.platform" class="rounded border-gray-300 text-emerald-600 focus:ring-emerald-500"> YouTube Shorts
                                        </label>
                                        <label class="flex items-center gap-2 rounded-xl bg-white/70 px-4 py-3 text-xs font-bold text-gray-700 shadow-sm">
                                            <input type="checkbox" :name="'campaigns[' + index + '][platform][]'" value="instagram_reels" x-model="campaign.platform" class="rounded border-gray-300 text-emerald-600 focus:ring-emerald-500"> Instagram Reels
                                        </label>
                                    </div>
                                </div>
                                <div class="space-y-2">
                                    <label class="block text-[10px] font-black uppercase tracking-widest text-gray-400">Total Budget Campaign (Rp)</label>
                                    <input type="number" :name="'campaigns[' + index + '][reward_amount]'" x-model.number="campaign.reward_amount" data-budget-input min="50000" step="1000" required
                                        placeholder="Contoh: 1500000"
                                        class="input-neumorph-inset w-full rounded-xl border-0 px-4 py-3 text-sm font-black text-gray-900">
                                    <p class="text-[10px] text-gray-400">Minimal Rp50.000. Budget ini ditahan dari saldo Publisher.</p>
                                </div>
                                <div class="space-y-2">
                                    <label class="block text-[10px] font-black uppercase tracking-widest text-gray-400">Skema Reward</label>
                                    <select :name="'campaigns[' + index + '][distribution_strategy]'" x-model="campaign.distribution_strategy" required
                                        class="input-neumorph-inset w-full rounded-xl border-0 px-4 py-3 text-sm font-bold text-gray-800">
                                        <option value="performance_tiered">Bertingkat berdasarkan views</option>
                                        <option value="cpm">CPM (bayaran per view)</option>
                                    </select>
                                </div>

                                <div x-show="campaign.distribution_strategy === 'performance_tiered'" class="space-y-3 rounded-2xl bg-white/60 p-4 md:col-span-2">
                                    <div>
                                        <p class="text-xs font-black text-gray-800">Tingkat Reward</p>
                                        <p class="mt-1 text-[10px] text-gray-400">Isi minimal satu tingkat. Tingkat kedua dan ketiga boleh dikosongkan.</p>
                                    </div>
                                    <div class="grid grid-cols-1 gap-3 sm:grid-cols-3">
                                        <div>
                                            <label class="mb-1 block text-[9px] font-black uppercase text-gray-400">Target Views 1</label>
                                            <input type="number" min="1000" :name="'campaigns[' + index + '][tiers][0][target_views]'" x-model="campaign.tiers[0].target_views" placeholder="10000"
                                                class="input-neumorph-inset w-full rounded-xl border-0 px-3 py-3 text-sm font-bold">
                                        </div>
                                        <div>
                                            <label class="mb-1 block text-[9px] font-black uppercase text-gray-400">Reward 1 (Rp)</label>
                                            <input type="number" min="1000" :name="'campaigns[' + index + '][tiers][0][reward]'" x-model="campaign.tiers[0].reward" placeholder="50000"
                                                class="input-neumorph-inset w-full rounded-xl border-0 px-3 py-3 text-sm font-bold">
                                        </div>
                                        <div class="hidden sm:block"></div>
                                        <div>
                                            <label class="mb-1 block text-[9px] font-black uppercase text-gray-400">Target Views 2</label>
                                            <input type="number" min="1000" :name="'campaigns[' + index + '][tiers][1][target_views]'" x-model="campaign.tiers[1].target_views" placeholder="25000"
                                                class="input-neumorph-inset w-full rounded-xl border-0 px-3 py-3 text-sm font-bold">
                                        </div>
                                        <div>
                                            <label class="mb-1 block text-[9px] font-black uppercase text-gray-400">Reward 2 (Rp)</label>
                                            <input type="number" min="1000" :name="'campaigns[' + index + '][tiers][1][reward]'" x-model="campaign.tiers[1].reward" placeholder="100000"
                                                class="input-neumorph-inset w-full rounded-xl border-0 px-3 py-3 text-sm font-bold">
                                        </div>
                                        <div class="hidden sm:block"></div>
                                        <div>
                                            <label class="mb-1 block text-[9px] font-black uppercase text-gray-400">Target Views 3</label>
                                            <input type="number" min="1000" :name="'campaigns[' + index + '][tiers][2][target_views]'" x-model="campaign.tiers[2].target_views" placeholder="50000"
                                                class="input-neumorph-inset w-full rounded-xl border-0 px-3 py-3 text-sm font-bold">
                                        </div>
                                        <div>
                                            <label class="mb-1 block text-[9px] font-black uppercase text-gray-400">Reward 3 (Rp)</label>
                                            <input type="number" min="1000" :name="'campaigns[' + index + '][tiers][2][reward]'" x-model="campaign.tiers[2].reward" placeholder="150000"
                                                class="input-neumorph-inset w-full rounded-xl border-0 px-3 py-3 text-sm font-bold">
                                        </div>
                                    </div>
                                </div>

                                <div x-show="campaign.distribution_strategy === 'cpm'" class="grid grid-cols-1 gap-4 rounded-2xl bg-white/60 p-4 sm:grid-cols-2 md:col-span-2">
                                    <div>
                                        <label class="mb-1 block text-[9px] font-black uppercase text-gray-400">Rate per View (Rp)</label>
                                        <input type="number" min="0.1" step="0.01" :name="'campaigns[' + index + '][rate_per_view]'"
                                            x-model="campaign.rate_per_view" placeholder="0.50" class="input-neumorph-inset w-full rounded-xl border-0 px-3 py-3 text-sm font-bold">
                                    </div>
                                    <div>
                                        <label class="mb-1 block text-[9px] font-black uppercase text-gray-400">Minimal Views</label>
                                        <input type="number" min="1000" :name="'campaigns[' + index + '][min_views]'"
                                            x-model="campaign.min_views" placeholder="10000" class="input-neumorph-inset w-full rounded-xl border-0 px-3 py-3 text-sm font-bold">
                                    </div>
                                </div>

                                <div class="space-y-2">
                                    <label class="block text-[10px] font-black uppercase tracking-widest text-gray-400">Hashtag Wajib (Opsional)</label>
                                    <input type="text" :name="'campaigns[' + index + '][required_hashtags]'" x-model="campaign.required_hashtags" placeholder="#brand #campaign"
                                        class="input-neumorph-inset w-full rounded-xl border-0 px-4 py-3 text-sm font-bold text-gray-800">
                                </div>
                                <div class="space-y-2">
                                    <label class="block text-[10px] font-black uppercase tracking-widest text-gray-400">Mention (Tidak Wajib)</label>
                                    <input type="text" :name="'campaigns[' + index + '][required_mentions]'" x-model="campaign.required_mentions" placeholder="@akunbrand"
                                        class="input-neumorph-inset w-full rounded-xl border-0 px-4 py-3 text-sm font-bold text-gray-800">
                                </div>
                            </div>
                        </section>
                    </template>

                    <section class="card-inset-panel rounded-3xl p-6 sm:p-8">
                        <h2 class="text-lg font-black text-gray-900">3. Konfirmasi Batch</h2>
                        <div class="mt-4 grid grid-cols-1 gap-4 sm:grid-cols-3">
                            <div>
                                <p class="text-[9px] font-black uppercase tracking-widest text-gray-400">Jumlah Campaign</p>
                                <p class="mt-1 text-2xl font-black text-gray-900" x-text="campaigns.length">6</p>
                            </div>
                            <div>
                                <p class="text-[9px] font-black uppercase tracking-widest text-gray-400">Total Budget</p>
                                <p class="mt-1 text-2xl font-black text-emerald-600" x-text="'Rp' + formatMoney(totalBudget)">Rp0</p>
                            </div>
                            <div>
                                <p class="text-[9px] font-black uppercase tracking-widest text-gray-400">Sisa Saldo Setelah Ditahan</p>
                                <p class="mt-1 text-2xl font-black text-gray-900" x-text="'Rp' + formatMoney(Math.max(0, walletBalance - totalBudget))">Rp0</p>
                            </div>
                        </div>
                        <div class="mt-5 rounded-2xl border border-amber-200 bg-amber-50 p-4 text-xs leading-relaxed text-amber-800">
                            Setelah disimpan, sistem akan menahan total budget dari saldo Publisher dan membuat setiap campaign dengan status <strong>Menunggu Moderasi</strong>. Jika salah satu campaign gagal dibuat, seluruh proses batch dibatalkan agar saldo dan data tetap konsisten.
                        </div>
                        <div class="mt-6 flex flex-col-reverse gap-3 sm:flex-row sm:justify-end">
                            <a href="{{ route('admin.campaigns.bulk.index') }}" class="rounded-xl border border-gray-300 px-6 py-3 text-center text-xs font-black text-gray-600 transition hover:bg-white">Batal</a>
                            <button type="submit"
                                :disabled="totalBudget > maxBudget || walletBalance < totalBudget"
                                class="rounded-xl bg-[#d8ff15] px-7 py-3 text-xs font-black uppercase tracking-widest text-gray-900 shadow-lg shadow-lime-200/60 transition hover:-translate-y-0.5 disabled:cursor-not-allowed disabled:opacity-40">
                                <i class="fas fa-layer-group mr-2"></i> Buat Semua Campaign
                            </button>
                        </div>
                        <p x-show="totalBudget > maxBudget" class="mt-3 text-right text-xs font-bold text-rose-600">Total budget melebihi batas Rp10.000.000.</p>
                        <p x-show="walletBalance > 0 && walletBalance < totalBudget" class="mt-2 text-right text-xs font-bold text-rose-600">Saldo Publisher belum mencukupi total budget batch.</p>
                    </section>
                </form>
            @endif
        </div>
    </div>
</x-app-layout>
