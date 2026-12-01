---
description: Reverse-engineers a reference URL and upgrades the existing target repository in place with user-supplied content and images using token-optimized agents.
---

Execute the `target repository` redesign request (`$ARGUMENTS`):

1. Create/switch to a feature branch (e.g., `feat/landing-redesign`) so `main` stays untouched until the user reviews.
2. Invoke `site-scout` ONCE to:
   a) Reverse-engineer the reference URL's UI/UX, layout rhythm, typography, color system, and animations into `DESIGN_BLUEPRINT.md`.
   b) Audit the existing `target repository` codebase (tech stack, build/deploy config, logo/favicon, SEO meta, contact/demo form endpoints, login links) into `EXISTING_SITE_AUDIT.md`.
3. Invoke `content-mapper` ONCE to combine the user's module texts & local image paths with the preserved `target repository` assets/endpoints into `content-manifest.json`.
4. Invoke `page-builder` ONCE to rebuild `target repository` IN PLACE using its own existing stack, reproducing the reference UI/UX standards and animations while preserving deploy config, SEO, logo, and form integrations.
5. Invoke `clone-qa` ONCE to verify zero leftover reference branding/URLs, valid local images, preserved form/login/deploy files, responsive CSS (1280px & 390px), and a clean project build. Fix only failing items.
6. Remove temporary `DESIGN_BLUEPRINT.md`, `EXISTING_SITE_AUDIT.md`, and `content-manifest.json`, then summarize changed files and local preview instructions for the user.
