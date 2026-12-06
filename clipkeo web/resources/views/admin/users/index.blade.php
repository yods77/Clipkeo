<x-app-layout>
    @php
        $totalAccounts = (int) $roleCounts->sum();
        $clipperCount = (int) $roleCounts->get('clipper', 0);
        $publisherCount = (int) $roleCounts->get('publisher', 0);
        $otherCount = max(0, $totalAccounts - $clipperCount - $publisherCount);
        $roleLabels = ['clipper' => 'Clipper', 'publisher' => 'Publisher'];
    @endphp

    <div class="ck-review-page ck-users-page"
         x-data="{ detail: null, ban: null, trigger: null, openDetail(payload, button) { this.trigger = button; this.detail = payload; this.$nextTick(() => this.$refs.detailClose?.focus()); }, openBan(payload, button) { this.trigger = button; this.ban = payload; this.$nextTick(() => this.$refs.banCancel?.focus()); }, closeDialog() { this.detail = null; this.ban = null; this.$nextTick(() => this.trigger?.focus()); }, trap(event) { const items = [...event.currentTarget.querySelectorAll('button:not([disabled]), a[href], input:not([disabled])')]; if (!items.length) return; const first = items[0], last = items[items.length - 1]; if (event.shiftKey && document.activeElement === first) { event.preventDefault(); last.focus(); } else if (!event.shiftKey && document.activeElement === last) { event.preventDefault(); first.focus(); } } }"
         @keydown.escape.window="if (detail || ban) closeDialog()">
        <div class="ck-review-inner">
            <header class="ck-heading">
                <div>
                    <p class="ck-eyebrow">WORKSPACE / USERS</p>
                    <h1>Pengguna</h1>
                    <p class="ck-subtitle">Kelola akun Clipper dan Publisher serta pantau saldo dompet mereka.</p>
                </div>
                <a href="{{ route('admin.dashboard') }}" class="ck-review-button"><i class="fa-solid fa-arrow-left" aria-hidden="true"></i> Dashboard</a>
            </header>

            <section class="ck-review-metrics" aria-label="Ringkasan pengguna">
                <div class="ck-stat"><div class="ck-stat-head"><span>Total pengguna</span><span class="ck-stat-icon"><i class="fa-solid fa-users" aria-hidden="true"></i></span></div><div class="ck-stat-value"><strong>{{ number_format($totalAccounts, 0, ',', '.') }}</strong></div><span class="ck-stat-caption">Akun non-Admin yang belum dihapus</span></div>
                <a class="ck-stat" href="{{ route('admin.users.index', ['role' => 'clipper']) }}"><div class="ck-stat-head"><span>Clipper</span><span class="ck-stat-icon"><i class="fa-solid fa-clapperboard" aria-hidden="true"></i></span></div><div class="ck-stat-value"><strong>{{ number_format($clipperCount, 0, ',', '.') }}</strong><i class="fa-solid fa-chevron-right ck-stat-arrow" aria-hidden="true"></i></div><span class="ck-stat-caption">Kreator yang terdaftar</span></a>
                <a class="ck-stat" href="{{ route('admin.users.index', ['role' => 'publisher']) }}"><div class="ck-stat-head"><span>Publisher</span><span class="ck-stat-icon"><i class="fa-solid fa-bullhorn" aria-hidden="true"></i></span></div><div class="ck-stat-value"><strong>{{ number_format($publisherCount, 0, ',', '.') }}</strong><i class="fa-solid fa-chevron-right ck-stat-arrow" aria-hidden="true"></i></div><span class="ck-stat-caption">Penerbit campaign yang terdaftar</span></a>
            </section>

            <section class="ck-panel ck-users-composition" aria-label="Komposisi peran">
                <header class="ck-panel-heading"><div><h2>Komposisi pengguna</h2><p>Distribusi role seluruh akun dalam cakupan manajemen pengguna.</p></div><span class="ck-period">Seluruh akun</span></header>
                <div class="ck-monitor-stack" aria-hidden="true">
                    <span class="ck-users-segment ck-users-clipper" style="width: {{ $totalAccounts ? $clipperCount / $totalAccounts * 100 : 0 }}%"></span>
                    <span class="ck-users-segment ck-users-publisher" style="width: {{ $totalAccounts ? $publisherCount / $totalAccounts * 100 : 0 }}%"></span>
                    @if($otherCount > 0)<span class="ck-users-segment ck-users-other" style="width: {{ $otherCount / $totalAccounts * 100 }}%"></span>@endif
                </div>
                <div class="ck-finance-legend">
                    <div><span><i class="ck-users-clipper"></i>Clipper</span><strong>{{ $totalAccounts ? number_format($clipperCount / $totalAccounts * 100, 1, ',', '.') : '0' }}%</strong></div>
                    <div><span><i class="ck-users-publisher"></i>Publisher</span><strong>{{ $totalAccounts ? number_format($publisherCount / $totalAccounts * 100, 1, ',', '.') : '0' }}%</strong></div>
                    @if($otherCount > 0)<div><span><i class="ck-users-other"></i>Role lain</span><strong>{{ number_format($otherCount / $totalAccounts * 100, 1, ',', '.') }}%</strong></div>@endif
                </div>
            </section>

            <section class="ck-panel ck-review-list">
                <header class="ck-review-list-head">
                    <div><h2>Daftar pengguna</h2><p class="ck-subtitle">Akun non-Admin yang belum dihapus, terbaru terlebih dahulu.</p></div>
                    <span class="ck-review-tag">{{ number_format($users->total(), 0, ',', '.') }} hasil</span>
                </header>
                <form method="GET" action="{{ route('admin.users.index') }}" class="ck-review-toolbar ck-users-toolbar">
                    <label class="ck-review-search"><i class="fa-solid fa-magnifying-glass" aria-hidden="true"></i><input type="search" name="search" value="{{ $search }}" maxlength="120" placeholder="Cari nama, username atau email..." aria-label="Cari pengguna"></label>
                    <label class="ck-review-filter"><span class="sr-only">Filter role</span><select name="role"><option value="">Semua role</option><option value="clipper" @selected($role === 'clipper')>Clipper</option><option value="publisher" @selected($role === 'publisher')>Publisher</option></select></label>
                    <button type="submit" class="ck-review-button ck-review-approve"><i class="fa-solid fa-filter" aria-hidden="true"></i> Terapkan</button>
                    <a href="{{ route('admin.users.index') }}" class="ck-review-button"><i class="fa-solid fa-rotate-left" aria-hidden="true"></i> Reset</a>
                </form>

                @if($users->isEmpty())
                    <div class="ck-review-empty"><div class="ck-review-empty-icon"><i class="fa-solid fa-users" aria-hidden="true"></i></div><h3>Pengguna tidak ditemukan</h3><p>Belum ada akun pada daftar ini atau filter tidak cocok.</p><a class="ck-review-button" href="{{ route('admin.users.index') }}">Lihat semua pengguna</a></div>
                @else
                    <div class="ck-review-table-wrap">
                        <table class="ck-review-table ck-users-table">
                            <thead><tr><th>Pengguna</th><th>Role</th><th>Email</th><th>Bergabung</th><th class="ck-users-numeric">Saldo dompet</th><th>Aksi</th></tr></thead>
                            <tbody>
                            @foreach($users as $account)
                                @php
                                    $name = $account->name ?: 'Pengguna';
                                    $avatar = $account->avatar_url;
                                    $avatar = $avatar ? (Str::startsWith($avatar, ['https://','http://']) ? $avatar : asset('storage/' . ltrim($avatar, '/'))) : null;
                                    $roleLabel = $roleLabels[$account->role] ?? Str::headline($account->role ?? 'Tidak diketahui');
                                    $roleTone = in_array($account->role, ['clipper','publisher'], true) ? $account->role : 'other';
                                    $joined = $account->created_at?->format('d M Y') ?? '—';
                                    $wallet = 'Rp ' . number_format($account->wallet_balance ?? 0, 0, ',', '.');
                                    $payload = [
                                        'id' => $account->id, 'name' => $name, 'username' => $account->username ?: '—',
                                        'email' => $account->email ?: '—', 'role' => $roleLabel, 'tone' => $roleTone,
                                        'joined' => $joined, 'wallet' => $wallet, 'initial' => mb_substr($name, 0, 1),
                                        'destroyAction' => route('admin.users.destroy', $account->id),
                                    ];
                                @endphp
                                <tr>
                                    <td><div class="ck-review-publisher"><span class="ck-review-avatar ck-users-avatar"><span>{{ $payload['initial'] }}</span>@if($avatar)<img src="{{ $avatar }}" alt="" loading="lazy" onerror="this.style.display='none'">@endif</span><div class="ck-review-text"><strong>{{ $name }}</strong><span>{{ $account->username ? '@'.$account->username : 'ID #'.$account->id }}</span></div></div></td>
                                    <td><span class="ck-review-tag ck-users-role-{{ $roleTone }}"><i class="fa-solid fa-circle" aria-hidden="true"></i> {{ $roleLabel }}</span></td>
                                    <td><span class="ck-users-email">{{ $payload['email'] }}</span></td>
                                    <td><span class="ck-review-deadline">{{ $joined }}</span></td>
                                    <td class="ck-users-numeric"><strong class="ck-review-amount">{{ $wallet }}</strong></td>
                                    <td><div class="ck-users-actions"><button class="ck-review-button" type="button" @click="openDetail(@js($payload), $el)"><i class="fa-regular fa-eye" aria-hidden="true"></i> Detail</button><button class="ck-review-button ck-review-reject" type="button" @click="openBan(@js($payload), $el)"><i class="fa-solid fa-ban" aria-hidden="true"></i> Ban</button></div></td>
                                </tr>
                            @endforeach
                            </tbody>
                        </table>
                    </div>
                @endif

                <footer class="ck-review-list-foot">
                    <span>{{ $users->firstItem() ?? 0 }}–{{ $users->lastItem() ?? 0 }} dari {{ $users->total() }} pengguna</span>
                    <div class="ck-monitor-pagination">
                        @if($users->onFirstPage())<span class="ck-review-button ck-pagination-disabled">Sebelumnya</span>@else<a class="ck-review-button" href="{{ $users->previousPageUrl() }}">Sebelumnya</a>@endif
                        <span>{{ $users->currentPage() }} / {{ $users->lastPage() }}</span>
                        @if($users->hasMorePages())<a class="ck-review-button" href="{{ $users->nextPageUrl() }}">Berikutnya</a>@else<span class="ck-review-button ck-pagination-disabled">Berikutnya</span>@endif
                    </div>
                </footer>
            </section>
            <p class="ck-fund-note">Saldo dompet adalah saldo yang tercatat pada akun, bukan saldo rekening bank. Daftar ini tidak menunjukkan status online pengguna.</p>
        </div>

        <template x-if="detail">
            <div class="ck-review-overlay" @click.self="closeDialog()">
                <section class="ck-review-dialog ck-finance-dialog" role="dialog" aria-modal="true" aria-labelledby="ck-user-detail-title" @keydown.tab="trap($event)">
                    <header class="ck-review-dialog-head"><div><p class="ck-eyebrow">USERS / PROFILE</p><h2 id="ck-user-detail-title">Detail pengguna</h2></div><button type="button" class="ck-icon-button" x-ref="detailClose" @click="closeDialog()" aria-label="Tutup detail"><i class="fa-solid fa-xmark" aria-hidden="true"></i></button></header>
                    <div class="ck-review-dialog-body ck-finance-detail-body">
                        <div class="ck-users-detail-profile"><span class="ck-review-avatar" x-text="detail.initial"></span><div><strong x-text="detail.name"></strong><span x-text="'ID #' + detail.id"></span></div><span class="ck-review-tag" :class="'ck-users-role-' + detail.tone" x-text="detail.role"></span></div>
                        <article class="ck-review-detail-card"><h3>Saldo dompet</h3><strong class="ck-review-detail-money" x-text="detail.wallet"></strong></article>
                        <dl class="ck-finance-detail-dl"><div><dt>Username</dt><dd x-text="detail.username"></dd></div><div><dt>Email</dt><dd x-text="detail.email"></dd></div><div><dt>Bergabung</dt><dd x-text="detail.joined"></dd></div></dl>
                    </div>
                    <footer class="ck-review-dialog-foot"><button type="button" class="ck-review-button" @click="closeDialog()">Tutup</button></footer>
                </section>
            </div>
        </template>

        <template x-if="ban">
            <div class="ck-review-overlay" @click.self="closeDialog()">
                <section class="ck-review-dialog ck-review-reject-dialog" role="dialog" aria-modal="true" aria-labelledby="ck-user-ban-title" @keydown.tab="trap($event)">
                    <header class="ck-review-dialog-head"><div><p class="ck-eyebrow">KONFIRMASI AKUN</p><h2 id="ck-user-ban-title">Ban pengguna?</h2></div><button type="button" class="ck-icon-button" @click="closeDialog()" aria-label="Tutup"><i class="fa-solid fa-xmark" aria-hidden="true"></i></button></header>
                    <form :action="ban.destroyAction" method="POST" onsubmit="return confirm('Konfirmasi pemblokiran akun ini?')">
                        @csrf
                        @method('DELETE')
                        <div class="ck-review-dialog-body"><div class="ck-users-detail-profile"><span class="ck-review-avatar" x-text="ban.initial"></span><div><strong x-text="ban.name"></strong><span x-text="ban.email"></span></div></div><div class="ck-review-warning"><i class="fa-solid fa-triangle-exclamation" aria-hidden="true"></i><p>Akun akan dihapus secara lunak (soft delete) melalui mekanisme Ban yang sudah ada dan tidak akan tampil di daftar pengguna. Periksa dampak terhadap campaign, submission dan dana pengguna sebelum melanjutkan.</p></div><p class="ck-subtitle">Saldo tercatat: <strong x-text="ban.wallet"></strong></p></div>
                        <footer class="ck-review-dialog-foot"><button type="button" class="ck-review-button" x-ref="banCancel" @click="closeDialog()">Batal</button><button type="submit" class="ck-review-button ck-review-danger">Konfirmasi ban</button></footer>
                    </form>
                </section>
            </div>
        </template>
    </div>
</x-app-layout>
