---
name: web-reverse-engineer
description: Reverse-engineer a reference web page's design system (layout rhythm, colours, type scale, scroll/hover animations, 3D tilt reveals) by measuring it in a real browser, then rebuild an existing site in place to that standard with the user's own copy, images and videos. Use this whenever the user gives a reference URL and says things like "bu siteye benzet", "şu sayfanın UI/UX'ini uygula", "referans siteyi klonla", "tersine mühendislik", "make it look like this site", "clone this landing page", "match this design", or runs /web-clone — and also when they hand over raw screen recordings or large videos to put on a landing page, even if they never say "reverse-engineer". Covers the parts that go wrong without it: fetch-only analysis that returns no styles, oversized or privacy-leaking media, blind page builds, and animation checks that give false failures.
---

# Reverse-engineering a reference page into an existing site

The job has one rule that shapes everything else: **take the reference's standard, never its stuff.** Layout rhythm, proportions, colour depth, motion choreography are fair game. Brand names, copy, images, font files, class names and asset URLs are not — the page that ships contains only the user's content and assets.

What follows is the order that worked, and at each step the specific way it failed the first time.

## 0. Before touching anything

- Create a feature branch so the default branch stays reviewable.
- Read the project's own rules (`CLAUDE.md`, `.claude/rules/*`). They outrank the reference. A reference may use an overshooting easing or colour transitions while the project rules allow only `transform`/`opacity` with one fixed curve; in that case the reference's motion is re-expressed inside those limits. Decide such conflicts once, write them down, and tell the user at the end.

## 1. Measure the reference in a real browser

A text/markdown fetch of a page returns words and nothing else — no colours, sizes, gradients, keyframes or transforms. An analysis built on it comes back as a list of "not determinable", and anything it then proposes is invented, not measured. So:

1. Open the URL in a browser tool at 1280x800. Decline cookie banners (most privacy-preserving option).
2. Run `scripts/measure-reference.js` through the browser's JS tool. It returns one JSON blob (~15 KB): type scale, painted surfaces and gradients, button styles, media framing, every attached animation with its keyframes, and the common column widths.
3. Scroll-reveal animations sit `paused` until their element enters the viewport, so they are present in computed styles even before they run — read the keyframes, don't try to catch them mid-flight.
4. Take 6–8 screenshots down the page (scroll, wait ~3 s for reveals, capture at reduced scale). Computed styles miss what the eye sees: wrappers often report an inherited text colour that differs from the visible one, so confirm heading/accent colours visually.
5. Measure behaviour over time, not only at rest. Read the header's `opacity`/`transform` at the top of the page, while scrolling, and a couple of seconds after scrolling stops. Some references fade their header out while the page is scrolled and still; a static measurement records it as a plain sticky header, so the difference is only visible over time.
6. Note what you must replace: commercial fonts (pick the nearest open font that covers the content language's glyphs — check ğ/ş/ı/İ for Turkish), page-builder class names, their icons.

Check the reference's own contrast before copying its palette. A reference may put light text on a mid-tone blue at about 3:1 — fine for large headings, a failure for body text. Darkening the base slightly and keeping body text high-contrast kept the look and passed AA.

## 2. Audit the existing repo

Record, with file:line: stack and versions, build/deploy files (treat as do-not-touch), logo, favicon, SEO/OG/JSON-LD, every outbound link, contact/demo endpoints, design tokens, existing motion helpers, which components the entry page renders.

**A "preserve X" instruction does not mean X exists.** A brief may say to keep a login link while the repo has none. Don't silently invent one and don't silently drop the button: put the best-supported value in a single constants object (`links.login`), and flag it for confirmation in the final report.

## 3. Look inside every media file before using it

Never place a video you have not seen frames of. Run `scripts/contact-sheet.swift` (or `ffmpeg -vf fps=…,tile`) to get a grid of timestamped frames, coarse first, then dense over the interesting part. This check catches problems such as:

- a "product demo" recording that is mostly unrelated desktop activity (browsing, chats, personal pages) with the product on screen for only a few minutes. Shipping it would publish private activity;
- a browser context menu popping up for 1.5 s mid-clip, and an OS file dialog at the end of another;
- long stretches where nothing moves (useless in a loop).

Also check paths on disk rather than trusting the brief — a file referenced with diacritics may be named without them on disk. Give web copies ASCII kebab-case names.

## 4. Optimise media

Target: a short silent loop of the *active* part, sized for its rendered width, plus a poster frame.

`scripts/transcode.swift` trims one or more segments, scales, re-encodes H.264 with fast-start, drops audio and writes a poster — no ffmpeg required (macOS only; with ffmpeg available use the equivalent `-ss/-t`, `scale`, `-an`, `-movflags +faststart`). Multiple segments (`"0:11.3,13.3:13.7"`) let you cut *around* an artefact instead of losing everything after it.

```bash
swiftc -O scripts/transcode.swift -o /tmp/transcode
/tmp/transcode in.mp4 public/media/out.mp4 "0:12" 1280 1000 30 public/media/out.jpg
#            input    output            segments  width kbps fps  poster
```

Numbers that held up for UI screen recordings (low motion, variable frame rate): 1280 px wide at ~1000 kbps ≈ 85 KB/s; a portrait phone capture at 604 px and 700 kbps. Typical outcome: hundreds of MB of raw recordings reduce to a few MB of short loops plus posters.

Screenshots go through the framework's image pipeline (e.g. Astro `<Image>` → responsive WebP: 452 KB PNG → 25–82 KB), not into `public/` as-is.

Keep raw sources out of the repo and the build context: add the folder to `.gitignore` and `.dockerignore`. **Anchor the pattern** (`/assets/`): an unanchored `assets/` also ignored `src/assets/` and the optimised images silently vanished from `git status`.

## 5. Write the blueprint, then the manifest

Blueprint (`references/blueprint-template.md`) has two halves: *reference as measured* and *our build spec*. The second half must be prescriptive — literal token values, clamp() scales, section order with ids, exact media markup, the reveal CSS — because whoever builds from it (you, or a subagent with no browser) should not have to re-derive taste.

**Copy density decides whether the result feels like the reference.** Count words per section on the reference and in the brief before building. A common failure: the brief has several hero paragraphs and a title-plus-description for every feature, where the reference has a heading, one big media box and a line or two. Every string can be placed faithfully, with layout and motion matched, and the page still reads as cluttered and nothing like the reference. The fix was to cut each block to heading → media → three or four short lines with no descriptions, and to drop the button rows. So when the brief is several times denser than the reference, say so before building and propose the cut (which lines survive as short headings, which paragraphs go); do not shrink type or pack grids to make everything fit, and do not delete copy silently either.

When cutting, change the amount of copy, not the reference's item format. A second common mistake: the trimmed lines were restyled as a centred stack separated by hairlines. That drifted from the reference's check-icon grid, and four stacked lines under a tall media box no longer fit one screen. Keep the reference's item pattern (icon + title, two or three per row), and check that a media box and its lines fit one viewport together — on desktop cap the media by height, e.g. `max-width: min(910px, max(560px, calc((100svh - 300px) * var(--ar))))`.

The content manifest holds every string verbatim, media paths with real pixel dimensions and factual alt text, and links. Parse it with a real JSON parser before using it.

## 6. Build in place

Use the repo's own stack and conventions; copy lives where the repo keeps copy. Proven patterns, with code, are in `references/patterns.md`:

- **Scroll reveals** gated on an `html.js` class so content is visible without JS; one `IntersectionObserver`, fire once.
- **3D flip-in** for media and a stronger **tilt-settle** for a showcase box (perspective on the parent, start rotated on three axes, settle flat when ~35% visible).
- **Lazy autoplay video**: the tag keeps `autoplay loop muted playsinline` but carries `data-src` instead of `src`, so nothing downloads until an observer brings it near the viewport; play in view, pause out of view; only the hero video has a real `src`.
- **Scroll-idle state**: one passive scroll listener with a ~180 ms "settled" timer drives both a header that shows while scrolling and fades once the page is still (kept visible at the top, on keyboard focus, with the menu open, or when the pointer nears the top edge), and heading lines that sit dim until their list is on screen *and* scrolling has stopped, then light up in turn. Opacity/transform only.
- Sections containing 3D-transformed boxes get `overflow-x: clip`, otherwise the tilted box widens the page on phones.
- Reduced motion: reveals render flat, videos get controls instead of autoplay.

Remove components the new page no longer renders, together with their content keys and types — a deleted component's types otherwise linger and fail the type check. Leave untouched files untouched.

## 7. Verify for real

1. Production build must pass.
2. Run the dev server and look at it — 1280, 768 and 390 wide. At each width check `documentElement.scrollWidth <= innerWidth` while stepping down the page (a tilted box can overflow only at certain scroll positions).
3. Watch the special animation happen: read the element's computed `transform` before and after it enters view.
4. Confirm videos: correct `currentSrc`, playing in view, paused out of view.
5. Open the mobile menu; check tap targets are at least 44 px.

Two false alarms to recognise instead of "fixing":

- **Elements stuck hidden / a blank band in a screenshot** after a scripted scroll. Jumping the scroll position in large steps with short waits outruns `IntersectionObserver` callbacks. Step at most half a viewport, wait ≥250 ms per step, then wait out the longest transition before judging. Real scrolling does not have this problem.
- **Squashed or faint text right after load.** The screenshot landed mid-reveal. Wait and retake.

## 8. Independent QA, cleanup, report

Give QA explicit greps, not adjectives: the reference's brand and product names, its platform's class/keyframe prefixes, its font names, its asset host; every external URL against an allow-list; every referenced asset exists in the build output; every manifest string appears verbatim in the built HTML; preserved files show no diff against the base branch.

Delete the temporary planning files. Report to the user: what changed, what was removed, each place the project rules overrode the reference, media before/after sizes and what was cut out (and why), any value you had to assume (flagged), and how to preview.

## Running this with subagents

It works, with these adjustments learned the hard way:

- The **analysis** agent needs a browser. With fetch alone it can audit the repo but cannot analyse the reference — do the browser measurement in the main session.
- A **builder** without a shell cannot build, delete files or see the page. Hand it a prescriptive blueprint, ask it to list files to delete and lines it is unsure compile, then build and look yourself.
- A **mapper** without a shell cannot validate its JSON — validate it yourself.
- Media work (contact sheets, transcoding) needs a shell and eyes on frames; keep it in the main session.

## Bundled files

- `scripts/measure-reference.js` — browser-side design-system extraction.
- `scripts/contact-sheet.swift` — timestamped frame grid from any video (macOS).
- `scripts/transcode.swift` — multi-segment trim + scale + H.264 + poster (macOS).
- `references/patterns.md` — reveal, tilt-settle and lazy-video code that passed verification.
- `references/blueprint-template.md` — the two-part blueprint skeleton.
