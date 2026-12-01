# Patterns that passed verification

Framework-agnostic: the CSS and the two functions below work in any stack. They were verified in a static Astro build at 1280 / 768 / 390 px, with and without `prefers-reduced-motion`.

## 1. Markup

```html
<head>
  <!-- before first paint, so hidden states never flash and never apply without JS -->
  <script>document.documentElement.classList.add('js');</script>
</head>

<!-- text / list items: plain fade, optional stagger -->
<p data-reveal="fade" style="--reveal-delay: 80ms">…</p>

<!-- hero title: rises from flat -->
<h1 data-reveal="tilt-in">…</h1>

<!-- standard media: flips up from -45deg -->
<div class="media" data-reveal="flip"> <img … loading="lazy" decoding="async" alt="…"> </div>

<!-- showcase media: starts tilted on three axes, settles flat when ~35% visible -->
<div class="tilt-stage">
  <div class="media" data-reveal="tilt-settle">
    <video autoplay loop muted playsinline preload="none"
           poster="/media/x.jpg" data-src="/media/x.mp4"
           width="1280" height="1004" style="aspect-ratio: 1280 / 1004" aria-label="…"></video>
  </div>
</div>

<!-- hero video only: real src, so it starts without waiting for the observer -->
<video autoplay loop muted playsinline preload="metadata" poster="…" src="/media/hero.mp4" …></video>
```

Why `data-src`: a `<video autoplay>` with a `src` downloads immediately no matter what `preload` says. Without a `src` the attribute is inert until the observer assigns one, so four videos cost one download at page load instead of four.

## 2. CSS

```css
.section    { overflow-x: clip; }            /* 3D-transformed children must not widen the page */
.tilt-stage { perspective: 1200px; overflow: visible; }
.media      { border-radius: 8px; overflow: hidden; }
.media > video, .media > img { display: block; width: 100%; height: auto; object-fit: cover; }

/* Scroll reveals: hidden states only when JS is running */
html.js [data-reveal] {
  opacity: 0;
  transition:
    opacity 1.2s var(--ease-out),
    transform 1.2s var(--ease-out);
  transition-delay: var(--reveal-delay, 0ms);
}

html.js [data-reveal="flip"] {
  transform: perspective(800px) rotateX(-45deg);
  transform-origin: 50% 100%;
}

html.js [data-reveal="tilt-in"] {
  transform: perspective(800px) rotateX(-90deg);
  transform-origin: 50% 100%;
}

html.js [data-reveal="pop"] {
  transform: scale(0.9);
}

html.js [data-reveal="tilt-settle"] {
  opacity: 0.55;
  transform: rotateX(38deg) rotateY(-18deg) rotateZ(6deg) scale(0.82) translateY(48px);
  transform-origin: 50% 60%;
  transition:
    transform 1.6s var(--ease-out),
    opacity 1.2s var(--ease-out);
  will-change: transform;
}

html.js [data-revealed] {
  opacity: 1;
  transform: none;
}

html.js [data-reveal="tilt-settle"][data-revealed] {
  opacity: 1;
  transform: none;
  will-change: auto;
}

@media (prefers-reduced-motion: reduce) {
  html {
    scroll-behavior: auto;
  }

  html.js [data-reveal] {
    opacity: 1 !important;
    transform: none !important;
    transition: none !important;
  }

  .pill:hover {
    transform: none;
  }
}
```

Only `transform` and `opacity` are animated. `will-change` is dropped once the showcase box has settled so the layer is not kept alive for the rest of the session.

Hover without animating colour (when project rules allow only composited properties): give the button `position: relative; isolation: isolate`, add a `::before` wash (`inset: -2px; z-index: -1; opacity: 0`) and transition its `opacity` plus a 2 px `translateY` on the button. Inside an isolated stacking context a negative z-index child paints above the button's own background and below its label.

## 3. Script

```ts
/** Reduced-motion check shared by small UI animations. */
export function prefersReducedMotion(): boolean {
  if (typeof window === 'undefined') return false;
  return window.matchMedia('(prefers-reduced-motion: reduce)').matches;
}

/**
 * Scroll reveals: observes [data-reveal] once and sets data-revealed.
 * Hidden states exist only under html.js (see global.css).
 */
export function initReveals(): void {
  if (typeof document === 'undefined') return;
  document.documentElement.classList.add('js');

  const els = Array.from(document.querySelectorAll<HTMLElement>('[data-reveal]'));
  if (!els.length) return;

  if (prefersReducedMotion() || !('IntersectionObserver' in window)) {
    els.forEach((el) => el.setAttribute('data-revealed', ''));
    return;
  }

  const make = (threshold: number) =>
    new IntersectionObserver(
      (entries, obs) => {
        for (const entry of entries) {
          if (!entry.isIntersecting) continue;
          entry.target.setAttribute('data-revealed', '');
          obs.unobserve(entry.target);
        }
      },
      { threshold },
    );

  const standard = make(0.2);
  const settle = make(0.35);
  els.forEach((el) => (el.dataset.reveal === 'tilt-settle' ? settle : standard).observe(el));
}

/**
 * Lazy videos: sets src from data-src when near the viewport, plays while
 * visible and pauses when not. Reduced motion: no autoplay, native controls.
 */
export function initLazyVideos(): void {
  if (typeof document === 'undefined') return;
  const videos = Array.from(document.querySelectorAll<HTMLVideoElement>('video'));
  if (!videos.length) return;

  const reduce = prefersReducedMotion();
  const load = (video: HTMLVideoElement) => {
    const src = video.dataset.src;
    if (src && !video.getAttribute('src')) {
      video.src = src;
      video.load();
    }
  };

  videos.forEach((video) => {
    video.muted = true;
    if (reduce) {
      video.controls = true;
      video.autoplay = false;
      video.pause();
    }
  });

  if (!('IntersectionObserver' in window)) {
    videos.forEach(load);
    return;
  }

  const observer = new IntersectionObserver(
    (entries) => {
      for (const entry of entries) {
        const video = entry.target as HTMLVideoElement;
        if (entry.isIntersecting) {
          load(video);
          if (!reduce) video.play().catch(() => {});
        } else if (!reduce) {
          video.pause();
        }
      }
    },
    { rootMargin: '300px 0px' },
  );
  videos.forEach((video) => observer.observe(video));
}
```

Call both once from a module script at the end of `<body>`.

## 4. Checking it in a browser

```js
// overflow while stepping down the page (tilted boxes overflow only at some scroll positions)
(async () => {
  const H = document.documentElement.scrollHeight; let maxW = 0;
  for (let y = 0; y < H; y += Math.floor(innerHeight / 2)) {
    scrollTo(0, y); await new Promise(r => setTimeout(r, 250));
    maxW = Math.max(maxW, document.documentElement.scrollWidth);
  }
  await new Promise(r => setTimeout(r, 1800));           // let the longest transition finish
  return JSON.stringify({
    vw: innerWidth, maxDocW: maxW,
    unrevealed: document.querySelectorAll('[data-reveal]:not([data-revealed])').length,
    videos: [...document.querySelectorAll('video')].map(v => v.currentSrc.split('/').pop() + (v.paused ? ' paused' : ' playing')),
  });
})()
```

`maxDocW` must not exceed `vw`, `unrevealed` must be 0. Larger steps or shorter waits produce false "unrevealed" counts — that is the test outrunning the observer, not a page bug.
