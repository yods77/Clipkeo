@props(['href', 'icon', 'active' => false])
<a href="{{ $href }}" class="ck-side-link {{ $active ? 'ck-side-active' : '' }}" @if($active) aria-current="page" @endif><i class="fa-solid {{ $icon }}" aria-hidden="true"></i><span>{{ $slot }}</span></a>
