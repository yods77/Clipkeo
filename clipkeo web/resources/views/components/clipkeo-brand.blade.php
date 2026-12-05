@props(['tone' => 'light', 'size' => 'nav'])

@php
    $height = match ($size) {
        'auth' => 34,
        'footer' => 31,
        default => 25,
    };
    $wordmarkClass = match ($tone) {
        'dark' => 'brightness-0',
        'auto' => 'brightness-0 dark:brightness-100',
        default => '',
    };
@endphp

<span {{ $attributes->merge(['class' => 'inline-flex items-center shrink-0 select-none']) }}
      role="img" aria-label="Clipkeo"
      style="display:inline-flex;align-items:center;gap:8px;line-height:1;max-width:100%">
    <img src="{{ asset('images/brand/clipkeo-mark.svg') }}" alt="" aria-hidden="true"
         width="{{ round($height * 2400 / 1477) }}" height="{{ $height }}"
         style="display:block;width:auto;height:{{ $height }}px;flex-shrink:0;object-fit:contain">
    <img src="{{ asset('images/brand/clipkeo-wordmark.svg') }}" alt="" aria-hidden="true"
         width="{{ round($height * 315 / 104) }}" height="{{ $height }}"
         class="{{ $wordmarkClass }}"
         style="display:block;width:auto;height:{{ $height }}px;flex-shrink:0;object-fit:contain">
</span>
