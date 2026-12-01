# claude-web-clone-skill

A set of [Claude Code](https://claude.com/claude-code) commands, subagents, rules and a skill for reverse-engineering the UI/UX of a reference web page and rebuilding your own site to that standard, using your own copy, images and videos.

The reference site is used only as a source of **design standards** — layout rhythm, proportions, colour depth, type scale and motion choreography. Its brand names, copy, images, fonts and asset URLs are never carried over.

## What it does

1. **Measures the reference in a real browser.** A plain text fetch returns no styles, so the skill runs a measurement script in the browser to extract the type scale, painted surfaces, button styles, media framing and every attached animation with its keyframes.
2. **Audits your existing repository.** It records the tech stack, build and deploy files (kept untouched), logo, favicon, SEO tags, outbound links and form endpoints.
3. **Maps your content.** Your module copy and local media are placed verbatim into a manifest, with real pixel dimensions and factual alt text.
4. **Rebuilds the page in place** using your repository's existing stack and conventions, with scroll reveals, tilt effects, lazy video and reduced-motion fallbacks.
5. **Verifies the result.** Independent QA checks for leftover reference branding, broken asset paths, preserved integrations, responsive layout at 1280px / 768px / 390px, and a clean production build.

## Multi-agent architecture (token-optimised)

Each step runs in a specialised subagent, and the cheapest model that can do the job is used for each one.

| Agent | Model | Role | Tools |
| --- | --- | --- | --- |
| `site-scout` | Sonnet | Reverse-engineers the reference into `DESIGN_BLUEPRINT.md` and audits the repo into `EXISTING_SITE_AUDIT.md` | WebFetch, Read, Write, Glob |
| `content-mapper` | Haiku | Maps your copy and local media into `content-manifest.json` | Read, Write, Glob |
| `page-builder` | Sonnet | Rebuilds the page in place from the blueprint and manifest | Read, Edit, Write, Glob |
| `clone-qa` | Haiku | Verifies branding leftovers, assets, integrations, responsive CSS and the build; guided by the `ui-ux-pro` rule | Read, Bash, Grep |

Shared standards live in `.claude/rules/ui-ux-pro.md`: an 8px spacing scale, WCAG AA contrast, animation limited to `transform` and `opacity`, `prefers-reduced-motion` support, and zero horizontal overflow at the target widths.

## Repository layout

```
.claude/
├── commands/
│   └── web-clone.md                  # /web-clone orchestration command
├── agents/
│   ├── site-scout.md
│   ├── content-mapper.md
│   ├── page-builder.md
│   └── clone-qa.md
├── rules/
│   └── ui-ux-pro.md                  # UI/UX standards enforced by clone-qa
└── skills/
    └── web-reverse-engineer/
        ├── SKILL.md                  # Method, pitfalls and verification steps
        ├── references/
        │   ├── blueprint-template.md
        │   └── patterns.md           # Reveal, tilt-settle and lazy-video code
        └── scripts/
            ├── measure-reference.js  # Browser-side design-system extraction
            ├── contact-sheet.swift   # Timestamped frame grid from a video (macOS)
            └── transcode.swift       # Multi-segment trim, scale, H.264, poster (macOS)
```

## Installation

Copy the `.claude/` folder into the target project, or into your user-level Claude configuration to make it available everywhere.

**Per project** (run from the root of the project you want to upgrade):

```bash
cp -R /path/to/claude-web-clone-skill/.claude ./
```

**User-wide** (available in every project):

```bash
cp -R /path/to/claude-web-clone-skill/.claude/commands/web-clone.md ~/.claude/commands/
cp -R /path/to/claude-web-clone-skill/.claude/agents/. ~/.claude/agents/
cp -R /path/to/claude-web-clone-skill/.claude/rules/. ~/.claude/rules/
cp -R /path/to/claude-web-clone-skill/.claude/skills/web-reverse-engineer ~/.claude/skills/
```

Requirements: Claude Code, a browser tool for measuring the reference (the Claude in-app or Chrome browser), and macOS with Xcode command-line tools if you want to use the Swift video scripts. `ffmpeg` can replace the Swift scripts.

## Usage

Start Claude Code in the target project and run the command with the reference URL and your content:

```text
/web-clone Reference: https://reference.example.com
Goal: upgrade the landing page to match the reference's layout and motion.

Hero:
  Title: <your hero title>
  Description: <your hero paragraph>
  Image: ./assets/hero.png
  CTA: <button label> -> <your URL>

Module 1:
  Title: <module title>
  Lines:
    - <short line>
    - <short line>
  Media: ./assets/module-1.mp4
  Poster: ./assets/module-1.jpg

Constraints:
  - Keep the build and deploy files untouched.
  - Keep the contact form endpoint and login links as they are.
```

The command creates a feature branch, runs the four agents in order, removes its temporary planning files and reports the changed files and how to preview the result.

## Notes

- The skill is designed to keep the reference's **standard** and never its **content**. Review the output against your own brand before publishing.
- Only use reference sites you have the right to study and imitate in this way. Use your own copy, images and media in the final page.
- Keep raw recordings out of the repository. The skill recommends ignoring the raw-source folder in `.gitignore` and `.dockerignore`.

## License

[MIT](LICENSE)
