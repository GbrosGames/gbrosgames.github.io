# Chronicle style guide

How Gbros Chronicle articles read. Derived from the published posts in `_posts/` (Stateless, MessageBroker, PowerObservables, Watchers, SerializeReference Commands) and the Gbros brand voice.

## Voice

- **"We", the studio.** Write as a small team of practitioners sharing something they use in their own games and tools. Never "I". Address the reader as "you".
- **Conversational but technical.** The way a senior developer explains a pattern to a colleague: plain words, real code, no corporate filler.
- **Practical first.** Every concept is tied to a problem it solves in a real Unity project. If a paragraph does not help the reader build something, cut it.
- **Confident, not loud.** State conclusions plainly ("This is our default for UI state."). The brand voice uses no emoji and avoids exclamation marks; let the content carry the energy. Skip hype words such as "game-changer", "unleash", "supercharge".
- **Honest about trade-offs.** Say where a technique hurts (boilerplate, editor cost, DI friction). A "Pros and Cons" section is welcome.
- **No AI tool or model** named in the article.
- **Brand spelling**: Gbros, Gbros Games, Gbros Toolkit. Never "GBros". Code identifiers (`Gbros.Watchers`) stay as they are in code.

## Hooks

The introduction names the pain before the solution, then says what the reader gets. Two patterns work well on this blog.

**Pain-point questions.** A few rhetorical questions the reader recognises, then the pivot.
> Have you ever jumped from window to window hunting for one value? ... In this post we introduce Watchers, the tool we built to stop doing that.

**Reveal.** Tease the answer, reveal it in a short line, give context.
> Our secret weapon? The SerializeReference attribute coupled with a Condition/Command pattern.

Keep the introduction to two or three short paragraphs.

## Structure

Sections in this order, adapted to the topic. All are `##` unless noted.

1. Hero image (no heading), directly after the front matter.
2. `Prerequisites` (optional): short bullets of what the reader should know.
3. `Introduction`: the hook.
4. `Why <Topic>`: 4 to 7 benefit bullets.
5. `Unity Installation` / `Getting Started`: packages, `manifest.json`, setup.
6. Core concepts: one `###` per abstraction (for example `### Boards`, `### Cards`), code next to the explanation.
7. Examples: `### Example 1 ...` or titled examples; link to the sample source on GitHub when it exists.
8. `Pros and Cons` (optional).
9. `Good Practices` (optional): short bullets.
10. `Summary`: 3 to 5 sentences, or a short bullet list plus one closing line.
11. `Where To Go From Here`: links to related Gbros posts (and the Gbros Toolkit page `/toolkit/` when relevant).
12. `Resources`: bullet list of every external library, repo and doc used.

Sections 11 and 12 are mandatory, use those exact headings, and are always last.

## Headings

- Title Case: `## Unity Installation`, `### Creating Watcher`.
- No trailing colons, question marks or full stops.
- Never `#` (H1) in the body; the title comes from front matter.
- Use `####` for variants of one idea ("#### Fluent Way", "#### Classic", "#### Nested"); avoid going deeper than `####`.
- Headings feed the table of contents, so keep them short.

## Code

- Simplest working version first, then build up.
- Realistic names (`PlayerHealth`, `OnDamageTaken`), not `Foo`.
- Explain what a block does in the sentence before it; mention non-obvious lines after it.
- Wrap editor-only code in `#if UNITY_EDITOR` as the real code would.
- For parameter walkthroughs, an inline numbered list is fine:

  ```text
  .AddProperty(1, 2, 3, 4)
  1 - display name of the property
  2 - property context, the class that holds it
  3 - getter
  4 - setter, optional, needed for two-way binding
  ```

## Lists

- Bullets for benefits, features, pros and cons.
- Numbered lists for steps.
- One idea per bullet; no trailing full stop unless the bullet is a full sentence.

## Tags and category

`categories: [Unity]` always (one entry) unless the author asks for another. Reader levels go in `tags`; `categories: [Unity, Intermediate]` is a common mistake that creates a stray category page.

| Tag | Use when |
|-----|----------|
| `Unity` | Every Unity article; always first |
| `UniRx` | Uses UniRx or reactive extensions |
| `Beginner` / `Intermediate` / `Advanced` | Reader level; several may apply |

These are the tags in use today. Add a new tag only when the article is clearly about it (for example `C#`, `Editor`, `UniTask`, `Toolkit`); each new tag creates a new `/tags/<name>/` page, so prefer reusing an existing one. Keep the order: `Unity`, topic tags, then levels.

## Length

Most posts are 1,200 to 2,500 words including code. The Chronicle card shows reading time at 200 words per minute; past 15 minutes, consider a series ("UniRx Series, Part 2").
