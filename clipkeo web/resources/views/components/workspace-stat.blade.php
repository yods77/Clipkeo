@props(['label','value','icon','variant'=>'neutral','href'=>null])
@if($href)<a href="{{ $href }}" class="ck-stat">@else<div class="ck-stat">@endif
    <div class="ck-stat-head"><span>{{ $label }}</span><span class="ck-stat-icon {{ $variant === 'amber' && $value > 0 ? 'ck-stat-attention' : '' }}"><i class="fa-solid {{ $icon }}" aria-hidden="true"></i></span></div>
    <div class="ck-stat-value"><strong>{{ number_format($value, 0, ',', '.') }}</strong>@if($href)<i class="fa-solid fa-chevron-right ck-stat-arrow" aria-hidden="true"></i>@endif</div>
    @if($variant === 'amber')<span class="ck-stat-caption">{{ $value > 0 ? 'Menunggu diproses' : 'Tidak ada antrian' }}</span>@else<span class="ck-stat-caption">{{ $label === 'Total pengguna' ? 'Pengguna terdaftar' : 'Campaign berjalan' }}</span>@endif
@if($href)</a>@else</div>@endif
