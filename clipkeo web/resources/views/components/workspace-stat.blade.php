@props(['label','value','icon','variant'=>'green','href'=>null])
@if($href)<a href="{{ $href }}" class="ck-stat ck-stat-{{ $variant }}">@else<div class="ck-stat ck-stat-{{ $variant }}">@endif
    <span class="ck-stat-icon"><i class="fa-solid {{ $icon }}" aria-hidden="true"></i></span>
    <div><strong>{{ number_format($value, 0, ',', '.') }}</strong><span>{{ $label }}</span></div>
    @if($href)<i class="fa-solid fa-chevron-right ck-stat-arrow" aria-hidden="true"></i>@endif
@if($href)</a>@else</div>@endif
