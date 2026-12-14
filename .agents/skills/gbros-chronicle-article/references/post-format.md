# Chronicle post format

Technical rules for a post file on gbrosgames.github.io (Jekyll 4, kramdown + Rouge, Gbros layouts on top of Chirpy 5). These match the conventions the existing posts were brought to in the article-styling pass.

## Files and URLs

| | Draft | Published post |
|---|---|---|
| Folder | `_drafts/` | `_posts/` |
| Filename | `Title-With-Hyphens.md` | `YYYY-MM-DD-Title-With-Hyphens.md` |
| Built | only with `jekyll serve --drafts` | always |

- Title-Case words joined by hyphens, no spaces, no em dashes, no brackets.
- The URL is `/posts/<slug>/`, where the slug is the filename without the date and `.md`. Example: `2022-06-11-Watchers.md` -> `/posts/Watchers/`. Older filenames with spaces were slugified (`UniRx - PowerObservables` -> `/posts/UniRx-PowerObservables/`); check `_site/posts/` after a build when unsure.
- Never change the `permalink` setting or rename a published post: links depend on it.

## Front matter

```yaml
---
title: "Composing Gameplay With ScriptableObject Events"
date: 2026-12-13
categories: [Unity]
tags: [Unity, Intermediate]
description: "How we wire gameplay systems together with ScriptableObject events, and where the pattern stops paying off."
---
```

- `title`: quoted, Title Case. Shown as the page heading and on the Chronicle card.
- `date`: `YYYY-MM-DD`; posts only.
- `categories`: one-element array, `[Unity]` by default. Reader levels are tags, not categories.
- `tags`: see the style guide.
- `description`: one sentence, under about 26 words, no Markdown. Used as the card excerpt and meta description; without it the card falls back to the first long paragraph.
- Do **not** add `layout`, `toc`, `comments`, `permalink` or `image`; they come from `_config.yml` defaults or are unused.

## Hero and images

The hero is an inline `<img>`, first thing in the body:

```html
<img src="/assets/img/posts/<topic>/hero.webp" alt="Watchers window tracking a goblin character's stats" />
```

- Images live in `assets/img/posts/<topic>/`, one lowercase hyphenated folder per post or series.
- Reference them with absolute paths starting `/assets/`.
- `.webp` for every still image, `.gif` for short demos. Convert `.png` and `.jpg` before committing: lossless for editor screenshots so text stays sharp, quality 85 for renders and photos. With libwebp: `cwebp -lossless shot.png -o shot.webp` and `cwebp -q 85 render.jpg -o render.webp`; with Pillow: `Image.open(src).save(dst, "WEBP", lossless=True)` or `quality=85`. Typical saving is half the size or more.
- Lowercase, hyphens, no spaces in filenames.
- Use HTML `<img>`, not Markdown `![]()`, to match existing posts.
- Every image has a specific `alt` that describes what is shown, not "image" or "screenshot".
- Never show code as a screenshot; put it in a code block.

### Asset placeholders

When the author still has to produce an image, write the comment and the final tag together:

```html
<!-- ASSET: gif "Countdown(3) ticking down after Space is pressed, then the complete callback firing" -> assets/img/posts/power-observables/countdown.gif -->
<img src="/assets/img/posts/power-observables/countdown.gif" alt="Countdown demo: Space starts a three second countdown" />
```

- Types: `hero`, `screenshot`, `gif`, `diagram`.
- The description must tell the author exactly what to capture.
- html-proofer fails on the missing file until the asset is added. That is deliberate: the post cannot deploy half-finished.
- HTML comments survive into the built page source, so delete the `ASSET` comment once its file is in place.

## Captions

A caption is a short paragraph followed by the kramdown class line, placed under the demo or code it describes:

```markdown
Sequence: Countdown(3) -> 2 -> 1 -> done with 3rd tick
{: .caption}
```

No `<center>`, `<br>`, `<p align>` or inline styles. Use a blank line for spacing.

## Code blocks

Fenced blocks with a language, always:

````markdown
```csharp
public sealed class PlayerHealth : MonoBehaviour
{
    [SerializeField] private int max = 100;
}
```
````

- Languages in use: `csharp`, `json` (for `manifest.json`), `text` (sequences, plain output, numbered parameter notes), `yaml`, `bash`. Rouge also knows `xml`, `javascript`, `css` and `hlsl`/`glsl` if needed.
- The layout adds the framed block and a language label; do not add titles, line numbers or `{% highlight %}` tags (older posts still have them; leave those alone unless asked).
- Indent with 4 spaces inside C#; no tabs.
- Inline code with single backticks for identifiers: `SerializeReference`, `MessageBroker.Default`.

### Liquid pitfalls

Jekyll runs Liquid over posts before Markdown. Code containing `{{` or `{%` (string interpolation in templates, shader includes, Handlebars) breaks the build or vanishes. Wrap such a block:

````markdown
{% raw %}
```text
{{ player.name }}
```
{% endraw %}
````

C# string interpolation (`$"{value}"`) is safe; only double braces and `{%` matter.

## Links

- Internal: root-relative, `[Watchers](/posts/Watchers/)`. html-proofer checks these, so a typo fails the build. Copy the slug's letter case exactly from `_site/posts/`: GitHub Pages paths are case-sensitive.
- Site pages: `/toolkit/`, `/game/`, `/chronicle/`. They come with the redesign (PR #1); a post linking them cannot be deployed from `main` before that lands, because html-proofer blocks the whole deploy on the broken link.
- Unity docs: link the current `https://docs.unity.com/en-us/engine/<version>/...` pages (script reference under `script-reference/unityengine/...` or `script-reference/unityeditor/...`). Old `docs.unity3d.com/<version>/Documentation/...` links still redirect, but do not rely on the redirect.
- External: normal Markdown links. Every external library or doc used in the article also goes in `## Resources` as `- [Name](url)`.
- Link text names the target ("the UniRx repository"), never "here".

## Callouts

Use a plain blockquote for a side note or warning:

```markdown
> UniRx is no longer maintained; for new projects consider R3, its successor.
```

Chirpy `{: .prompt-tip }` classes are not styled by the Gbros layout; do not use them.

## Preview and verify

From the repo root (Ruby setup notes are in `CLAUDE.md`):

```bash
bundle exec jekyll serve --drafts            # preview drafts and posts at http://127.0.0.1:4000
JEKYLL_ENV=production bundle exec jekyll b -d _site
bundle exec htmlproofer --disable-external --check-html --allow_hash_href _site
```

On Ruby 3.3 prefix html-proofer with `LC_ALL=C.UTF-8`, or it stops with `"\xC2" on US-ASCII`. html-proofer runs with `--disable-external`, so open the external links yourself.

The deploy runs that html-proofer check; a post with broken internal links, missing images or invalid HTML blocks the whole site from publishing.
