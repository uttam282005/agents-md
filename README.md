# agents-md

One `AGENTS.md` with the coding rules a principal engineer would follow: rules for every
language, plus idioms for Go, Rust, Python, TypeScript/JavaScript, C++, C, Shell and SQL.
Agents that read `AGENTS.md` (Codex, Cursor, Copilot and others) pick it up directly.
Claude Code reads it through a `CLAUDE.md` that contains `@AGENTS.md`.

## Install

Run this in your project root:

```sh
curl -fsSL https://raw.githubusercontent.com/uttam282005/agents-md/main/install.sh | bash
```

It asks which languages the project uses. Then it downloads the template and writes an
`AGENTS.md` with only those language sections. If there is no `CLAUDE.md` yet, it also writes
one containing `@AGENTS.md`. It asks before overwriting an existing `AGENTS.md`.

To skip the prompt (for CI or scripts), pass the languages as arguments:

```sh
curl -fsSL https://raw.githubusercontent.com/uttam282005/agents-md/main/install.sh | bash -s -- go python
```

Languages: `go rust python typescript cpp c shell sql`, or `all` / `none`. Aliases such as
`ts`, `py`, `c++` and `bash` also work, and so do the numbers shown in the prompt.

## Editing the template

`AGENTS.md` here is the full template. Each language block is wrapped in markers:

```md
<!-- lang:go -->
### Go
...
<!-- /lang:go -->
```

To add a language, add a marked block (and a marked reference line if you like), add its key
and label to `LANGS`/`LABELS` in `install.sh`, then run `./test.sh`.

To install from a fork or a local checkout, set `AGENTS_MD_BASE_URL`
(for example `AGENTS_MD_BASE_URL=file://$PWD`).
