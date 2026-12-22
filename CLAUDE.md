# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

The Gbros Games website (https://gbrosgames.github.io): a Jekyll site for a small indie studio that makes games and Unity tools in C#. It started from the Chirpy starter (`jekyll-theme-chirpy` 5.0.2, pulled in as a gem), so most layouts, includes and Sass on `main` live inside the gem, not in this repo. Run `bundle info --path jekyll-theme-chirpy` to read them. Override a theme file by creating one with the same path locally (for example `_layouts/home.html`).

`.github/copilot-instructions.md` holds the post-writing conventions for other AI tools, and `AGENTS.md` points Codex and other agents at this file. Keep them in sync with this file when conventions change. All three, and the skill folders below, are excluded from the built site (`exclude:` in `_config.yml`; Jekyll also skips dot-folders).

## Writing Chronicle articles

Use the `gbros-chronicle-article` skill for any new post. Its source of truth is `.agents/skills/gbros-chronicle-article/` (`SKILL.md`, `references/style-guide.md`, `references/post-format.md`, `assets/post-template.md`), which Codex discovers directly. `.claude/skills/gbros-chronicle-article/SKILL.md` is only a pointer to it so Claude Code finds the same skill; edit the skill in `.agents/skills/` and keep the pointer's `name` and `description` identical. Change a post convention there and here together.

## Commands

```bash
bundle install
bundle exec jekyll serve                      # preview at http://127.0.0.1:4000
JEKYLL_ENV=production bundle exec jekyll b -d _site
bundle exec htmlproofer --disable-external --check-html --allow_hash_href _site   # the CI test
bash tools/deploy.sh --dry-run                # build + html-proofer exactly as CI does, no deploy
```

There are no unit tests. html-proofer over the built `_site` is the only check, and it fails the deploy on broken internal links, missing images or invalid HTML.

`tools/deploy.sh` without `--dry-run` refuses to run outside GitHub Actions. Never run it that way: it force-pushes the built site to `gh-pages`.

**Ruby version.** CI uses Ruby 2.7 and the committed `Gemfile.lock` pins Jekyll 4.2.1. On Ruby 3.3 that lock does not build. Use a scratch Gemfile outside the commit (Jekyll ~> 4.4 plus the `csv`, `base64` and `bigdecimal` gems, same Chirpy and html-proofer versions) via `BUNDLE_GEMFILE=...`, and never commit its lock file or a changed `Gemfile.lock`. Run html-proofer with `LC_ALL=C.UTF-8` there, or it crashes on non-ASCII text.

## Deploy pipeline

`.github/workflows/pages-deploy.yml` runs on every push to `main`: checkout with `fetch-depth: 0`, Ruby 2.7, then `tools/deploy.sh`, which builds, runs html-proofer and force-pushes `_site` to the `gh-pages` branch that GitHub Pages serves. Pushing to `main` is publishing to production. Feature branches and PRs are not built by CI, so run the dry run locally before merging.

`_plugins/posts-lastmod-hook.rb` sets each post's `last_modified_at` from `git log`. It needs full history; in a shallow clone it silently stops setting the date.

## Content model

- **Posts** (`_posts/`): Unity and C# technical articles. Filename `YYYY-MM-DD-Title.md`. Front matter is `title`, `date`, `categories: [Unity]` (one category) and `tags`. The hero image is an inline `<img>` at the top of the body, not an `image:` field (`image:` only sets the link-preview card, see below). URLs are `/posts/:title/` (set in `_config.yml` defaults); don't change that, existing links depend on it. Older filenames contain spaces and em dashes; give new posts hyphenated names without spaces.
- **Post markup** (new posts): fenced code blocks that always name a language (`csharp`, `json`, `text`), no `{% highlight %}`, no line numbers, no code screenshots; every `<img>` has a specific `alt`; captions are a paragraph followed by `{: .caption}`, never `<center>` or `<br>`; headings in Title Case with no trailing colon; `categories: [Unity]` only, reader levels go in `tags`; internal links match the built slug's letter case, and links to `/toolkit/`, `/game/` or `/chronicle/` need the redesign on `main`; every post ends with `## Where To Go From Here` then `## Resources`. Optional `description:` front matter becomes the Chronicle card excerpt. Unfinished articles go in `_drafts/` (preview with `jekyll serve --drafts`).
- **Link previews** (WhatsApp, X, Slack, search): `jekyll-seo-tag` (`{% seo %}` in `_layouts/gb.html`) writes the description and Open Graph tags. Each page's `description:` front matter is its preview text (posts without one fall back to their first paragraph, so give every post one); `site.description` in `_config.yml` is the fallback. `site.url` must stay the custom domain `https://www.gbrosgames.com` or canonical and `og:url` point at github.io. The preview image defaults to `assets/img/brand/og-default.jpg` (a `_config.yml` default); a page can set its own `image:` (1200x630 JPG, as `/game/` and `/toolkit/` do; JPG, not WebP, since some apps skip WebP previews). Apps cache previews: re-scrape with the Facebook Sharing Debugger after a change.
- **Post images**: `assets/img/posts/<topic>/`, referenced with absolute paths. New posts use `.webp` (convert `.png`/`.jpg` first; lossless for screenshots) or `.gif` for demos, no spaces in filenames.
- **Tabs** (`_tabs/*.md`): the top-level pages (About, Archives, Categories, Tags). They are a Jekyll collection with `layout: page`, `permalink: /:title/`, ordered by `order:`.
- **Site data** (`_data/`): `contact.yml` (sidebar social icons), `share.yml` (post share targets), `locales/en.yml` (UI strings, the source of truth). Identity, social links and Google Analytics are in `_config.yml`.
- Comments: posts default to `comments: true`, but `comments.active` in `_config.yml` is empty, so no comment provider is rendered.

## Toolkit documentation (/toolkit/docs/)

The Gbros Toolkit manual and API reference are static DocFX snapshots built in the Toolkit repo and copied here, one folder per Toolkit release: `toolkit/docs/<toolkit-release>/`. Jekyll copies them as-is (no front matter) and html-proofer checks them with the rest of the site.

- `_data/toolkit_docs.yml` is the only version list (newest first, labelled by Toolkit release, never by Unity or module versions). Published: 1.0.0 (Dec 22, 2026). It drives the `/toolkit/docs/` landing page, the Documentation button on `/toolkit/` (shown once the list has an entry) and `/toolkit/docs/versions.json`, the catalog the DocFX header dropdown reads (shown with two or more releases).
- Register a snapshot only with `ruby tools/toolkit-docs-import.rb <snapshot-folder> --expect <release> --verification <verification.json>`. It refuses preview builds, a missing or mismatched release version and failed checks, and never replaces an existing version with different content unless `--replace-archive <sha256>` names the published archive (only with Bart's yes, for a release that has not shipped). If release.json records uncommitted docs tooling, it also needs `--tool-fix-commit <sha>`, the Generators commit that has since recorded those changes. Use `--check` to see the verdict without copying. `.gitattributes` keeps version folders byte-for-byte (`-text`).
- `toolkit/docs/brand.css` restyles every docs version (colours, fonts, logo only). `_plugins/gbros-tokens-root.rb` pulls the font import and `:root` tokens from `assets/css/gbros-tokens.css` into it, because the token file's element rules would break DocFX.
- Never edit files inside a version folder: they are the verified snapshot.
- When a Toolkit docs handoff arrives, use the `gbros-toolkit-docs-import` skill (`.agents/skills/gbros-toolkit-docs-import/`, with a pointer in `.claude/skills/`). It holds the handoff checks, the import, the verification list and the PR steps.

## In-flight redesign (not on `main` yet)

Draft PR #1 (branch `claude/project-thread-byo5mj`) replaces the Chirpy look with the Gbros Games brand while keeping all posts and their `/posts/:title/` URLs. Check that branch before restyling anything, or you will redo or conflict with it. Its shape:

- Local overrides of every Chirpy layout (`_layouts/gb.html` as the shell, `home`, `page`, `post`, archive/tag/category layouts) and `gb-*` includes for nav, footer, post cards, dividers and social channels.
- Design tokens in `assets/css/gbros-tokens.css`, site styles in `assets/css/gbros.css`. The tokens come from Bart's design system artifact (titled "GBros Games Design System"); take colours and type from the tokens rather than hardcoding.
- New pages: `/toolkit/` (`toolkit.html`, the Gbros Toolkit Unity asset), `/game/` (`game.html`), `/chronicle/` (the blog index). Page copy lives in `_data/*.yml` (`toolkit.yml`, `game.yml`, `social.yml`, `nav.yml`) and the templates loop over it, so edit copy in the data files.
- Brand assets are WebP: logos in `assets/img/brand/`, concept art in `assets/img/game/`, social icons in `assets/img/social/`.

Brand voice: dark tenebrist look, Cinzel / Spectral / JetBrains Mono, torch-gold accent, no emoji and no exclamation marks in site copy. The studio name is spelled **Gbros** (Gbros Games, Gbros Toolkit), never "GBros", in copy, titles and alt text. Older pages and the PR #1 branch still use "GBros" in places; correct it when you touch them. Asset filenames and CSS names (`gbros-*`) stay lowercase.
