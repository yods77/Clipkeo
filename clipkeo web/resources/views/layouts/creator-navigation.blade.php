@php
    $creatorUnread = auth()->user()->unreadNotifications()->count();
    $creatorNotifications = auth()->user()->unreadNotifications()->latest()->limit(10)->get();
    $creatorLinks = [
        ['route'=>'dashboard','label'=>'Home','icon'=>'fa-house'],
        ['route'=>'bounties.index','label'=>'Explore','icon'=>'fa-compass'],
        ['route'=>'submissions.my','label'=>'Submission','icon'=>'fa-clapperboard'],
        ['route'=>'wallet.index','label'=>'Wallet','icon'=>'fa-wallet'],
    ];
@endphp
<header class="ck-creator-nav" x-data="{ menu: false }" @keydown.escape.window="menu = false">
    <div class="ck-creator-nav-inner">
        <a class="ck-creator-brand" href="{{ route('dashboard') }}" aria-label="Clipkeo Home"><span class="ck-brand-dark"><x-clipkeo-brand tone="light" size="nav" /></span><span class="ck-brand-light"><x-clipkeo-brand tone="dark" size="nav" /></span></a>
        <nav class="ck-creator-links" aria-label="Navigasi creator">
            @foreach($creatorLinks as $link)
                <a href="{{ route($link['route']) }}" class="{{ request()->routeIs($link['route']) ? 'ck-creator-active' : '' }}" @if(request()->routeIs($link['route'])) aria-current="page" @endif><i class="fa-solid {{ $link['icon'] }}" aria-hidden="true"></i>{{ $link['label'] }}</a>
            @endforeach
        </nav>
        <div class="ck-creator-nav-actions">
            <button type="button" class="ck-icon-button" @click="toggleTheme()" :aria-label="theme === 'dark' ? 'Aktifkan tema terang' : 'Aktifkan tema gelap'"><i class="fa-solid" :class="theme === 'dark' ? 'fa-sun' : 'fa-moon'" aria-hidden="true"></i></button>
            <div class="ck-topbar-menu" x-data="{ open: false }" @click.outside="open = false" @keydown.escape.stop="open = false">
                <button type="button" class="ck-icon-button ck-bell" @click="open = !open" :aria-expanded="open.toString()" aria-label="Notifikasi"><i class="fa-regular fa-bell" aria-hidden="true"></i>@if($creatorUnread > 0)<span>{{ $creatorUnread > 99 ? '99+' : $creatorUnread }}</span>@endif</button>
                <div class="ck-dropdown" x-cloak x-show="open"><div class="ck-dropdown-heading"><strong>Notifikasi</strong>@if($creatorUnread > 0)<a href="{{ route('notifications.readAll') }}">Tandai baca</a>@endif</div>@forelse($creatorNotifications as $notif)<a class="ck-notification" href="{{ route('notifications.open', $notif->id) }}"><strong>{{ $notif->data['title'] ?? 'Info baru' }}</strong><span>{{ $notif->data['message'] ?? '' }}</span><small>{{ $notif->created_at->diffForHumans() }}</small></a>@empty<p class="ck-dropdown-empty">Tidak ada notifikasi baru.</p>@endforelse</div>
            </div>
            <div class="ck-topbar-menu" x-data="{ open: false }" @click.outside="open = false" @keydown.escape.stop="open = false">
                <button class="ck-avatar" type="button" @click="open = !open" :aria-expanded="open.toString()" aria-label="Menu akun">{{ mb_substr(auth()->user()->name ?: 'C',0,1) }}</button>
                <div class="ck-dropdown ck-creator-account-menu" x-cloak x-show="open"><div class="ck-dropdown-heading"><strong>{{ auth()->user()->name }}</strong><span class="ck-creator-muted">Clipper</span></div><a class="ck-notification" href="{{ route('profile.edit') }}">Profil &amp; keamanan</a><a class="ck-notification" href="{{ route('linked-accounts.index') }}">Akun media sosial</a><a class="ck-notification" href="{{ route('payout-methods.index') }}">Rekening bank</a><form method="POST" action="{{ route('logout') }}">@csrf<button type="submit" class="ck-notification">Keluar</button></form></div>
            </div>
            <button type="button" class="ck-icon-button ck-creator-mobile-toggle" @click="menu = !menu" :aria-expanded="menu.toString()" aria-label="Buka navigasi"><i class="fa-solid fa-bars" aria-hidden="true"></i></button>
        </div>
    </div>
    <nav class="ck-creator-mobile-links" x-show="menu" x-cloak aria-label="Navigasi mobile">@foreach($creatorLinks as $link)<a href="{{ route($link['route']) }}" class="{{ request()->routeIs($link['route']) ? 'ck-creator-active' : '' }}"><i class="fa-solid {{ $link['icon'] }}" aria-hidden="true"></i>{{ $link['label'] }}</a>@endforeach</nav>
</header>
