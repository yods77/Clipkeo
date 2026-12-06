@php
    $ckUnread = auth()->user()->unreadNotifications();
    $ckUnreadCount = $ckUnread->count();
    $ckNotifications = $ckUnread->latest()->limit(10)->get();
@endphp
<header class="ck-topbar">
    <div class="ck-topbar-left">
        <button type="button" class="ck-icon-button ck-mobile-menu" @click="sidebarOpen = !sidebarOpen" :aria-expanded="sidebarOpen.toString()" aria-label="Buka navigasi"><i class="fa-solid fa-bars" aria-hidden="true"></i></button>
        <div class="ck-breadcrumb"><span>Workspace</span><i class="fa-solid fa-chevron-right" aria-hidden="true"></i><strong>{{ match (request()->route()?->getName()) { 'admin.bounties.review' => 'Moderasi campaign', 'admin.monitor.index' => 'Monitoring', 'admin.monitoring' => 'Antrian submission', 'wallet.index' => 'Keuangan', 'admin.users.index' => 'Pengguna', 'profile.edit' => 'Profil & keamanan', default => 'Dashboard' } }}</strong></div>
    </div>
    <div class="ck-topbar-actions">
        <span class="ck-topbar-date">{{ now()->format('d M Y') }}</span>
        <button type="button" class="ck-icon-button" @click="toggleTheme()" :aria-label="theme === 'dark' ? 'Aktifkan tema terang' : 'Aktifkan tema gelap'" :title="theme === 'dark' ? 'Tema terang' : 'Tema gelap'"><i class="fa-solid" :class="theme === 'dark' ? 'fa-sun' : 'fa-moon'" aria-hidden="true"></i></button>
        <div class="ck-topbar-menu" x-data="{ open: false }" @click.outside="open = false" @keydown.escape.stop="open = false">
            <button type="button" class="ck-icon-button ck-bell" @click="open = !open" :aria-expanded="open.toString()" aria-label="Notifikasi"><i class="fa-regular fa-bell" aria-hidden="true"></i>@if($ckUnreadCount > 0)<span>{{ $ckUnreadCount > 99 ? '99+' : $ckUnreadCount }}</span>@endif</button>
            <div class="ck-dropdown" x-cloak x-show="open"><div class="ck-dropdown-heading"><strong>Notifikasi</strong>@if($ckUnreadCount > 0)<a href="{{ route('notifications.readAll') }}">Tandai baca</a>@endif</div>
                @forelse($ckNotifications as $notif)
                    <a class="ck-notification" href="{{ route('notifications.open', $notif->id) }}"><strong>{{ $notif->data['title'] ?? 'Info baru' }}</strong><span>{{ $notif->data['message'] ?? '' }}</span><small>{{ $notif->created_at->diffForHumans() }}</small></a>
                @empty
                    <p class="ck-dropdown-empty">Tidak ada notifikasi baru.</p>
                @endforelse
            </div>
        </div>
        <a class="ck-avatar ck-topbar-profile" href="{{ route('profile.edit') }}" aria-label="Profil Admin">{{ mb_substr(auth()->user()->name ?? 'A', 0, 1) }}</a>
    </div>
</header>
