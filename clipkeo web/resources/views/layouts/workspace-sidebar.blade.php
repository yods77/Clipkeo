<button type="button" x-cloak x-show="sidebarOpen" @click="sidebarOpen = false" class="ck-sidebar-overlay" aria-label="Tutup navigasi"></button>
<aside class="ck-sidebar" :class="{ 'ck-sidebar-open': sidebarOpen }" aria-label="Navigasi Admin">
    <a href="{{ route('admin.dashboard') }}" class="ck-sidebar-brand"><span class="ck-brand-dark"><x-clipkeo-brand tone="light" size="nav" /></span><span class="ck-brand-light"><x-clipkeo-brand tone="dark" size="nav" /></span></a>
    <div class="ck-sidebar-account"><span class="ck-avatar">{{ mb_substr(auth()->user()->name ?? 'A', 0, 1) }}</span><div><strong>{{ auth()->user()->name }}</strong><small>Administrator</small></div></div>
    <p class="ck-nav-label">WORKSPACE</p>
    <nav class="ck-side-links" aria-label="Menu utama">
        <x-workspace-nav :href="route('admin.dashboard')" icon="fa-table-cells-large" :active="request()->routeIs('admin.dashboard')">Dashboard</x-workspace-nav>
        <x-workspace-nav :href="route('admin.bounties.review')" icon="fa-shield-halved" :active="request()->routeIs('admin.bounties.*')">Moderasi campaign</x-workspace-nav>
        <x-workspace-nav :href="route('admin.monitor.index')" icon="fa-chart-line" :active="request()->routeIs('admin.monitor.index', 'admin.monitoring')">Monitoring</x-workspace-nav>
        <x-workspace-nav :href="route('wallet.index')" icon="fa-wallet" :active="request()->routeIs('wallet.index')">Keuangan</x-workspace-nav>
        <x-workspace-nav :href="route('admin.users.index')" icon="fa-users" :active="request()->routeIs('admin.users.*')">Pengguna</x-workspace-nav>
    </nav>
    <p class="ck-nav-label">PENGATURAN</p>
    <nav class="ck-side-links" aria-label="Pengaturan akun">
        <x-workspace-nav :href="route('profile.edit')" icon="fa-gear" :active="request()->routeIs('profile.edit')">Profil &amp; keamanan</x-workspace-nav>
        <form method="POST" action="{{ route('logout') }}">@csrf<button type="submit" class="ck-side-link"><i class="fa-solid fa-arrow-right-from-bracket" aria-hidden="true"></i><span>Keluar</span></button></form>
    </nav>
    <div class="ck-sidebar-footer"><span>Clipkeo Admin</span><small>Workspace · © {{ date('Y') }}</small></div>
</aside>
