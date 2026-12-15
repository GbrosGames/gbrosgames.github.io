# Gbros Games Blog — Project Guidelines

Jekyll blog for **Gbros Games**, a Unity-focused indie game studio. Built on the [Chirpy theme](https://github.com/cotes2020/jekyll-theme-chirpy) (~5.0), hosted on GitHub Pages.

## Build & Dev

```bash
bundle install
bundle exec jekyll serve   # local preview at http://127.0.0.1:4000
```

Deploy is automated via GitHub Actions (`push` to `main`). The `tools/deploy.sh` script only runs inside the Actions environment — do **not** invoke it locally.

> GitHub Actions uses `fetch-depth: 0` (full history). This is required by `_plugins/posts-lastmod-hook.rb`, which reads git commit dates to populate `last_modified_at` on posts.

## Writing Posts

For any new Chronicle article, follow the repository skill in `.agents/skills/gbros-chronicle-article/` (`SKILL.md` plus `references/style-guide.md`, `references/post-format.md` and `assets/post-template.md`). It is the full guide to voice, structure and markup; the summary below must stay consistent with it and with `CLAUDE.md` / `AGENTS.md`.

**File naming**: `_posts/YYYY-MM-DD-Title-With-Hyphens.md` (unfinished articles: `_drafts/Title-With-Hyphens.md`, preview with `bundle exec jekyll serve --drafts`)

**Required front matter**:
```yaml
---
title: "Post Title"
date: YYYY-MM-DD
categories: [Unity]
tags: [Unity, Intermediate]
description: "One sentence; becomes the Chronicle card excerpt."
---
```

- `categories` — single-element array matching existing category (e.g. `[Unity]`); reader levels such as `Intermediate` go in `tags`, never here
- `tags` — array of relevant keywords
- `description` — optional but recommended; one sentence used as the card excerpt and meta description
- Featured images are embedded inline in the post body, not set with `image:` (that field only overrides the link-preview card, which defaults to the brand image)
- Always set `description:` (under 160 characters): it is the link-preview text and the Chronicle card excerpt
- Every post ends with `## Where To Go From Here` then `## Resources`; headings in Title Case, no trailing colons
- Brand spelling is **Gbros** (Gbros Games, Gbros Toolkit), never "GBros"; no emoji in posts

## Images & Assets

Store post images under `assets/img/posts/<topic>/` — create a new topic subfolder per post series.

- Format: `.webp` for new posts (convert `.png`/`.jpg` first, lossless for screenshots); `.gif` for short demos
- Reference images with absolute paths: `/assets/img/posts/<topic>/filename.webp`
- **Avoid spaces in filenames** — existing posts use URL-encoded paths (`%20`) which is error-prone
- Internal links must match the built slug's letter case (GitHub Pages is case-sensitive); `/toolkit/`, `/game/`, `/chronicle/` exist only once the redesign is on `main`
- Unity docs links use the current `docs.unity.com/en-us/engine/<version>/...` addresses

## Conventions

- All posts have **TOC enabled** globally (via `_config.yml` defaults)
- Comments: posts default to `comments: true`, but no comment provider is configured, so none render
- Kramdown is the Markdown renderer; Rouge is the syntax highlighter
- Every code block names its language. New posts use fenced blocks (```` ```csharp ````, ```` ```json ````, ```` ```text ````); older posts still use `{% highlight csharp %}`, which renders the same framed block. No line numbers, no screenshots of code
- Give every `<img>` an `alt`; put a caption under a demo as a paragraph followed by `{: .caption}` (not `<center>`)
- Localization strings live in `_data/locales/` — `en.yml` is the source of truth
- Social links configured in `_data/contact.yml`; sharing targets in `_data/share.yml`
- Theme-level layouts/includes/sass are provided by the gem — do not recreate them locally unless overriding

## Key Files

| File | Purpose |
|------|---------|
| `_config.yml` | Site-wide config (author, URL, analytics, defaults) |
| `_plugins/posts-lastmod-hook.rb` | Auto-sets `last_modified_at` from git history |
| `_tabs/about.md` | About page content |
| `tools/deploy.sh` | CI build + html-proofer test + deploy (CI only) |
