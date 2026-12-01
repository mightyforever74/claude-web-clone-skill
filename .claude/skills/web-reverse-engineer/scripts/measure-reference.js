// Paste into the browser's JS execution tool on the reference page (desktop viewport, e.g. 1280x800).
// Returns one compact JSON string describing the design system as the browser actually computed it.
// A text/markdown fetch of the page cannot give you any of this: colours, type scale, gradients,
// keyframes and media framing only exist in computed styles and stylesheets.
(() => {
  const cs = (el) => getComputedStyle(el);
  const vis = (el) => { const r = el.getBoundingClientRect(); return r.width > 0 && r.height > 0; };
  const all = [...document.querySelectorAll('body *')];
  const short = (s, n = 160) => (s || '').replace(/\s+/g, ' ').slice(0, n);

  // 1. Type scale: every distinct heading/paragraph style, with where it sits on the page.
  const typeSeen = new Map();
  for (const el of document.querySelectorAll('h1,h2,h3,h4,p,li,a,button')) {
    if (!vis(el) || !(el.innerText || '').trim()) continue;
    const s = cs(el);
    const key = [el.tagName, s.fontSize, s.fontWeight, s.color].join('|');
    if (typeSeen.has(key)) { typeSeen.get(key).n++; continue; }
    typeSeen.set(key, {
      tag: el.tagName, size: s.fontSize, weight: s.fontWeight, lh: s.lineHeight, ls: s.letterSpacing,
      color: s.color, align: s.textAlign, transform: s.textTransform,
      font: short(s.fontFamily, 70), w: Math.round(el.getBoundingClientRect().width),
      y: Math.round(el.getBoundingClientRect().top + scrollY), n: 1,
    });
  }
  const type = [...typeSeen.values()].sort((a, b) => parseFloat(b.size) - parseFloat(a.size)).slice(0, 24);

  // 2. Surfaces: every large element that paints a background colour or gradient.
  const surfaces = [];
  for (const el of all) {
    const r = el.getBoundingClientRect();
    if (r.width < innerWidth * 0.6 || r.height < 60) continue;
    const s = cs(el);
    const bg = s.backgroundColor !== 'rgba(0, 0, 0, 0)' ? s.backgroundColor : '';
    const img = s.backgroundImage !== 'none' ? short(s.backgroundImage, 220) : '';
    if (!bg && !img) continue;
    surfaces.push({ y: Math.round(r.top + scrollY), h: Math.round(r.height), bg, img,
      opacity: s.opacity, position: s.position, id: short(el.id, 30) });
  }

  // 3. Buttons / pills.
  const buttons = [];
  const btnSeen = new Set();
  for (const el of document.querySelectorAll('a,button,[role=button]')) {
    if (!vis(el)) continue;
    const s = cs(el);
    if (s.borderRadius === '0px' && s.borderTopWidth === '0px' && s.backgroundColor === 'rgba(0, 0, 0, 0)') continue;
    const key = [s.backgroundColor, s.border, s.borderRadius, s.color].join('|');
    if (btnSeen.has(key)) continue; btnSeen.add(key);
    const r = el.getBoundingClientRect();
    buttons.push({ bg: s.backgroundColor, color: s.color, border: s.border, radius: s.borderRadius,
      pad: s.padding, size: s.fontSize, weight: s.fontWeight, h: Math.round(r.height),
      transition: short(s.transition, 90) });
  }

  // 4. Media frames: radius, shadow, fit and rendered size of big images/videos.
  const media = [];
  for (const el of document.querySelectorAll('img,video')) {
    const r = el.getBoundingClientRect();
    if (r.width < 300) continue;
    let radius = '0px', shadow = 'none', p = el;
    for (let i = 0; i < 4 && p; i++, p = p.parentElement) {
      const s = cs(p);
      if (radius === '0px' && s.borderRadius !== '0px') radius = s.borderRadius;
      if (shadow === 'none' && s.boxShadow !== 'none') shadow = s.boxShadow;
    }
    media.push({ tag: el.tagName, w: Math.round(r.width), h: Math.round(r.height),
      y: Math.round(r.top + scrollY), fit: cs(el).objectFit, radius, shadow,
      video: el.tagName === 'VIDEO' ? { autoplay: el.autoplay, loop: el.loop, muted: el.muted, playsInline: el.playsInline, preload: el.preload } : undefined });
  }

  // 5. Motion: which animations are attached to what, and the keyframes behind them.
  const animated = [];
  const names = new Set();
  for (const el of all) {
    const s = cs(el);
    const hasAnim = s.animationName && s.animationName !== 'none';
    const has3d = s.transform.startsWith('matrix3d') || s.perspective !== 'none';
    if (!hasAnim && !has3d) continue;
    s.animationName.split(',').forEach((n) => names.add(n.trim()));
    const r = el.getBoundingClientRect();
    animated.push({ tag: el.tagName, w: Math.round(r.width), h: Math.round(r.height),
      y: Math.round(r.top + scrollY), animation: short(s.animation, 260),
      state: s.animationPlayState, transform: short(s.transform, 90), perspective: s.perspective,
      timeline: s.animationTimeline });
  }
  const keyframes = {};
  for (const sheet of document.styleSheets) {
    let rules; try { rules = sheet.cssRules; } catch (e) { continue; } // cross-origin sheets throw
    const walk = (rs) => { for (const r of rs) {
      if (r.type === CSSRule.KEYFRAMES_RULE && names.has(r.name) && !keyframes[r.name]) keyframes[r.name] = short(r.cssText, 600);
      else if (r.cssRules) walk(r.cssRules);
    } };
    walk(rules);
  }
  const animSummary = {};
  for (const a of animated) { const k = a.animation || a.transform; (animSummary[k] = animSummary[k] || { count: 0, example: a }).count++; }

  // 6. Grid: the content column width most blocks share.
  const widths = {};
  for (const el of document.querySelectorAll('section > *, main > *, [class*=container], [class*=wrap]')) {
    const w = Math.round(el.getBoundingClientRect().width);
    if (w > 500 && w < innerWidth) widths[w] = (widths[w] || 0) + 1;
  }
  const columns = Object.entries(widths).sort((a, b) => b[1] - a[1]).slice(0, 5).map(([w, n]) => `${w}px x${n}`);

  return JSON.stringify({
    viewport: [innerWidth, innerHeight], docHeight: document.documentElement.scrollHeight,
    bodyBg: cs(document.body).backgroundColor,
    fontsLoaded: [...document.fonts].filter((f) => f.status === 'loaded').map((f) => f.family).slice(0, 10),
    columns, type, surfaces: surfaces.slice(0, 14), buttons: buttons.slice(0, 8), media: media.slice(0, 8),
    animations: Object.values(animSummary).slice(0, 12), keyframes,
  });
})()
