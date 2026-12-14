---
name: gbros-chronicle-article
description: Write a new Chronicle article (Unity / C# / gamedev blog post) for the Gbros Games site in this repo, in the house voice and post format, ready to preview and publish. Use when asked to draft, write or outline a post, article or Chronicle entry.
---

# Gbros Chronicle article

The Chronicle is the blog of the Gbros Games site (`/chronicle/`). Every article is a Markdown file in `_posts/` (or `_drafts/` while unfinished), rendered by the Gbros post layout at `/posts/<slug>/`. This skill takes an idea plus the author's notes and code and turns it into a finished post file that builds cleanly.

Before drafting, read both references. They hold the details this file only names:

- `references/style-guide.md`: voice, structure, headings, tags, what to avoid.
- `references/post-format.md`: file naming, front matter, code blocks, images, captions, links, Liquid pitfalls.

`assets/post-template.md` is the skeleton to start from. For the house style in practice, read one or two posts in `_posts/` (the newest one first).

## 1. Gather the material

Ask for what is missing; do not start drafting without the required items.

Required:
- **Topic and angle**: what the article is about and which problem or pain it answers.
- **Audience level**: Beginner, Intermediate and/or Advanced.
- **The code**: every snippet that should appear, with a word on what it does. Never invent API behaviour; if a snippet is unclear, ask.
- **Rough outline**: bullet points are enough.

Useful:
- Visuals the author has or will capture (screenshots, GIFs, diagrams).
- Libraries, repos and docs to cite.
- Related Gbros posts to link (list `_posts/` to suggest some).
- Whether this is a draft (default) or should go live with a given date.

If the author dumps partial notes, ask at most five focused questions, then draft. Say which assumptions you made.

## 2. Draft

1. **File**: new articles start in `_drafts/<Title-With-Hyphens>.md` (no date in the name, no `date:` needed). Publishing means moving it to `_posts/YYYY-MM-DD-<Title-With-Hyphens>.md` and setting `date:`. If the author asks to publish straight away, write it in `_posts/` with today's date.
2. **Front matter**: `title`, `date` (posts only), `categories: [Unity]`, `tags`, and a one-sentence `description` (it becomes the Chronicle card excerpt and the meta description). Nothing else unless asked.
3. **Hero image** first in the body, then `## Introduction` with the hook.
4. **Body** in the order from the style guide: why it matters, installation or setup, core concepts with code, examples, optional pros and cons, summary.
5. **Closing**: `## Where To Go From Here` (related Gbros posts) and `## Resources` (external links), always both, always last.
6. **Visuals**: for every image the author still has to produce, put an `ASSET` comment plus the real `<img>` tag (format in `post-format.md`), and create the folder `assets/img/posts/<topic>/`. The missing file makes html-proofer fail, which is the intended guard: the post cannot be deployed until the asset exists.

## 3. Check

Go through this before handing over:

- [ ] Front matter is valid YAML; `categories` is exactly `[Unity]`; reader levels (`Beginner`, `Intermediate`, `Advanced`) are in `tags`, never in `categories` (a second category silently creates a new `/categories/<name>/` page); tags follow the tag table.
- [ ] No `#` H1 in the body; headings in Title Case, no trailing colons or question marks.
- [ ] Every code block is a fenced block with a language (`csharp`, `json`, `text`, `yaml`, `bash`). No `{% highlight %}` in new posts, no line numbers, no screenshots of code.
- [ ] Images are `.webp` (or `.gif` for animated demos); convert any `.png` or `.jpg` first, see `post-format.md`.
- [ ] Every `<img>` has a specific `alt`; captions are a paragraph followed by `{: .caption}`; no `<center>` or `<br>`.
- [ ] Internal links are root-relative `/posts/<slug>/`, match the built folder's letter case exactly (GitHub Pages paths are case-sensitive) and point at pages that exist on the branch the post will deploy from. `/toolkit/`, `/game/` and `/chronicle/` exist only once the redesign (PR #1) is on `main`.
- [ ] Unity docs links use the current `docs.unity.com/en-us/engine/<version>/...` addresses; old `docs.unity3d.com` links only redirect there.
- [ ] "Where To Go From Here" and "Resources" are present and last.
- [ ] Brand spelled **Gbros** (Gbros Games, Gbros Toolkit); no emoji; no AI tool or model named in the article.
- [ ] No `ASSET` comment is left whose file already exists (comments ship in the page source).
- [ ] Code containing `{{` or `{%` is wrapped in `{% raw %}` / `{% endraw %}`.
- [ ] Technical accuracy: the code compiles as shown, numbers quoted in the text (sample outputs, percentages) are recomputed from the code, and an API that needs a newer Unity says so (for example `[SerializeReference]` on a generic type instance needs Unity 2023.1 or later).
- [ ] Claims about Gbros Toolkit or studio internals (class names, fallback values, pipeline steps) are checked against the source, or listed for the author to confirm.

Then build it if Ruby is available (commands in `CLAUDE.md`): `bundle exec jekyll serve --drafts` to preview a draft, or the production build plus html-proofer for a post in `_posts/`. Report any failure other than the expected missing assets. After the build, list `_site/categories/` and `_site/tags/`: a folder you did not expect means a front matter mistake. On Ruby 3.3, run html-proofer with `LC_ALL=C.UTF-8`, or it crashes on non-ASCII text (`"\xC2" on US-ASCII`).

## 4. Reviewing a draft someone else wrote

When asked to review rather than write, run the step 3 checklist against the draft and compare it with the newest posts in `_posts/`. Build with `--drafts` so html-proofer covers it. Report a verdict first, then must-fix issues, then technical notes, then optional nits. Do not edit the file until the author asks.

## 5. Hand over

Tell the author, briefly:
- the file path and the URL it will have (`/posts/<slug>/`, see `post-format.md`),
- the list of `ASSET` placeholders still to capture, with target paths,
- open questions and any assumption you made about the code.

Do not push to `main`: on this repo that publishes to production. Work on a branch and open a PR unless the author says otherwise.
