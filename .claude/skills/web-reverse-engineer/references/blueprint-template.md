# DESIGN_BLUEPRINT.md — template

Reference: <url> — measured in a real browser at 1280x800 on <date>.
Structure and design system only. No brand names, copy, font files or images from the reference.

## 1. Reference, as measured

- **Theme.** One or two sentences on how the page creates depth (flat canvas + floating media? cards? glass?). Exact values: page base colour, overlays/gradients, header and footer backgrounds.
- **Layout rhythm.** Grid width, media width, the repeating module pattern (heading → media → list → link), vertical gap between modules, alignment of each heading level.
- **Type.** Family character (do not name commercial fonts as something to use), sizes/weights per level as rendered at 1280.
- **Media frame.** Radius, shadow, border, `object-fit`.
- **Buttons.** Shape, height, border, fill, label size, hover behaviour and duration.
- **Motion.** One line per animation actually found: what it is attached to, the keyframe start → end values, duration, easing, delay, trigger.

Anything not measurable: write "not measured" — never fill the gap with a guess.

## 2. Our build spec

State first which project rules override the reference, and what each override changes.

### Tokens
Literal values: colours (with the contrast ratio of text on each background), font families, easing.

### Type scale
One `clamp()` per level, with weight, line-height and letter-spacing.

### Layout
Container, section padding, header behaviour, then the sections in order — each with its `id`, its content slots, its media and its grid at each breakpoint. Say where content that has no counterpart in the reference goes.

### Media
Frame CSS, exact `<video>` markup, image pipeline settings (widths, sizes, loading).

### Motion
The literal CSS for every reveal variant, the observer thresholds, the reduced-motion rule, hover rules.

## 3. Cleanup
Files that become unused and get removed; files that must not be touched.
