# AGENTS.md

Guidance for Codex and other coding agents working in this repository.

Read `CLAUDE.md` first: it is the main guide for this repo (what the site is, build and html-proofer commands, the Ruby version caveat, the deploy pipeline, the content model and brand rules). Everything in it applies to you too, except notes that name Claude-specific tooling.

The essentials:

- Pushing to `main` publishes to production. Work on a branch and open a pull request.
- Never run `tools/deploy.sh` without `--dry-run`.
- The studio name is spelled **Gbros** (Gbros Games, Gbros Toolkit), never "GBros".

## Skills

Repository skills live in `.agents/skills/`.

- `gbros-chronicle-article`: write a new Chronicle (blog) article in the house voice and post format. Use it for any new post.
- `gbros-toolkit-docs-import`: publish a Gbros Toolkit documentation build from a Toolkit docs handoff at `/toolkit/docs/<release>/`.

## Keeping instructions in sync

`CLAUDE.md`, `AGENTS.md` and `.github/copilot-instructions.md` describe the same conventions for different tools. When a convention changes, update all three, and the skill if it touches posts. They are excluded from the built site in `_config.yml`.
