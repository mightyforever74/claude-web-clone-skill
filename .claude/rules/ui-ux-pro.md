# UI/UX Professional Standards

1. Visual Hierarchy & Spacing:
   - Use an 8px spacing scale, generous section breathing room, and readable copy measure (`max-width: 65ch`).
   - Keep one clear primary CTA per viewport; secondary actions must stay visually subordinate.
2. Typography & Contrast:
   - Enforce WCAG AA contrast (at least 4.5:1 for body text, 3:1 for large headings/UI controls).
   - Use fluid `clamp()` heading scales and max 2 font families.
3. Motion & Performance:
   - Animate ONLY GPU-composited properties (`transform`, `opacity`) with subtle `cubic-bezier(0.16, 1, 0.3, 1)` curves.
   - Always support `@media (prefers-reduced-motion: reduce)`.
   - Never block first paint with heavy JS animations; use lightweight `IntersectionObserver` reveals.
4. Responsive & Anti-Clutter Discipline:
   - Zero horizontal overflow at 1280px, 768px, and 390px.
   - Avoid generic AI-template clutter (no excessive neon glows, rainbow gradients, or redundant badges on every card).
   - Every image must have clean aspect-ratio framing (`object-fit: cover` or `contain`), crisp `alt` text, and `loading="lazy"` below the fold.
