# AGENTS.md — Engineering Standards

How to write code in this project. Write it the way a principal engineer
would: simple, correct, easy to change, and easy for the next person to read.

When this file and the project's linter, config, or existing conventions disagree,
**the project wins**. Consistency within a codebase beats any rule here.

---

## 0. Before writing code

1. **Read first.** Read the code you are changing, its callers, its tests, and the code next to it.
   Copy the patterns already there: naming, error handling, layout, test style.
2. **Know the scope.** List every place the change must reach: callers, tests, fixtures, config,
   docs, exports, migrations. Finish all of them. A change with a broken caller is not done.
3. **Pick the smallest complete change.** In order of preference:
   delete code → reuse what the codebase has → standard library → a dependency already installed →
   new code. Never add a dependency to save a few lines.
4. **Find the root cause.** For a bug, find where it starts and fix it there once, in the shared
   code. Don't patch symptoms at each call site.
5. **Ask when the task is unclear.** A wrong guess costs more than a question.

---

## 1. Universal rules (every language)

### 1.1 Simplicity
- **The best code is the code you never write.** Every line has to be read, tested and maintained.
- **YAGNI.** Don't add options, hooks, flags, generics, or layers "for later". Build what the
  task needs now. Code built for imagined needs is usually wrong when the real need arrives.
- **Rule of three.** Duplicate once; abstract on the third copy, once the real shared shape is
  visible. A wrong abstraction is worse than duplication.
- **Prefer boring.** Choose the obvious solution over the clever one. A one-liner that needs
  decoding is not short.
- **Delete dead code.** No commented-out blocks, unused params, or unreachable branches. Git keeps history.

### 1.2 Design and modules
- **Deep modules.** A good module hides a lot of work behind a small interface. Avoid shallow
  wrappers that only pass calls through and add names to learn (Ousterhout).
- **Information hiding.** Each design decision (a file format, a protocol, a storage layout) lives
  in exactly one module. If changing it means editing many files, the decision has leaked.
- **Organize by what code does, not by when it runs.** Splitting into "read / process / write"
  steps often leaks the same knowledge into all three.
- **Single responsibility.** A function, class or module has one reason to change. If you need
  "and" to describe it, think about splitting it.
- **Make invalid states unrepresentable.** Use types, enums and sum types so wrong combinations
  can't be built. Don't use a bag of optional fields plus runtime checks.
- **Parse, don't validate.** At a boundary, turn raw input into a typed value once. Inside, trust
  the type. Don't re-check the same thing in many places.
- **Pure core, imperative shell.** Keep business logic in pure functions. Push I/O, time,
  randomness and global state to the edges, and pass them in. This also makes code testable.
- **Composition over inheritance.** Inheritance only for true "is-a" with a stable base. Keep it shallow.
- **Depend on behaviour, not concrete types**, but only at real seams (I/O, external services,
  things you swap in tests). An interface with one implementation and no test double is noise.
- **Dependencies point inward.** Domain code doesn't import HTTP, DB, or framework code.
- **Keep the existing structure.** Respect the codebase's layers and boundaries. Don't add a new
  pattern when an existing one fits.

### 1.3 Naming
- Names say **what** and **why**, not how. `retryDeadline`, not `t2`; `activeUsers`, not `filteredList`.
- Name length grows with scope: `i` in a 3-line loop, `pendingInvoiceCount` at package level.
- Functions are verbs (`parseConfig`); booleans read as facts (`isReady`, `hasAccess`); values are nouns.
- Use the domain's words (the words users and specs use). Use one word per concept everywhere:
  don't mix `fetch`/`get`/`retrieve` for the same thing.
- No type names in names (`userList`, `strName`). No vague names: `data`, `info`, `manager`, `helper`,
  `utils`, `misc`, `common`, `process()`, `handle()`.
- Include units when there's no unit type: `timeoutMs`, `sizeBytes`. Better: use a unit type.
- Don't use negative booleans (`isNotDisabled`). Don't use abbreviations unless they are
  standard in the domain (`id`, `url`, `ctx`).

### 1.4 Functions
- Small and at one level of abstraction. Don't mix high-level steps with byte twiddling.
- **Guard clauses and early returns.** Keep the happy path at the lowest indent. Avoid `else` after `return`.
- Few parameters (≤ 3 or 4). More than that, or boolean flags that switch behaviour, means you need
  an options struct or two functions.
- **Command–query separation.** A function either returns information or changes state, not both
  (unless the language idiom says so, e.g. `pop`).
- No hidden side effects. A function called `getX` doesn't write to disk.
- Return values; don't use output parameters unless the language idiom requires it.

### 1.5 State and data
- **Immutable by default.** Make something mutable only when you must, and keep it in the
  smallest scope possible.
- No mutable global state. Pass dependencies in explicitly.
- Declare variables close to where they are first used, in the narrowest scope.
- Keep values in the form the platform already gives you. Don't convert back and forth.
- **Replace magic numbers and strings with named constants**, unless the literal is obvious (`0`, `1`, `""`).
- Use the right data structure. Membership checks use a set or map, not a list scan.

### 1.6 Errors
- **Fail fast and loudly.** Find bad states early and stop. Never swallow an error silently.
- **Handle each error once.** Either handle it (recover, retry, fall back) or pass it up with
  context. Don't log *and* re-throw: that logs the same error several times.
- **Add context as errors go up**: what was being attempted, with which key input.
  `loading config /etc/app.yaml: permission denied` beats `permission denied`.
- Separate **expected failures** (not found, invalid input, timeout: these are values the caller
  handles) from **bugs** (broken invariants: assert, panic, crash).
- Validate at **trust boundaries** (user input, network, files, env, other services). Inside,
  rely on types and invariants.
- Never expose internals or secrets in error messages shown to users.
- Clean up resources on every path (RAII, `defer`, `with`, `using`, `try/finally`).

### 1.7 Comments and docs
- **Code says what; comments say why.** Explain intent, trade-offs, workarounds, and non-obvious
  limits. If a comment explains *what* the code does, rename things instead.
- Document every public API: what it does, inputs, outputs, errors, side effects, thread safety.
- A known shortcut gets a comment: `shortcut: <the limit>, <when to upgrade>`. Link to tickets
  for TODOs: `TODO(#123): ...`.
- A wrong comment is worse than none. Update comments and docs in the same change as the code.

### 1.8 Testing
- **Test behaviour, not implementation.** Test through the public interface. A refactor that
  doesn't change behaviour should not break tests.
- Every bug fix comes with a test that fails before the fix and passes after.
- New non-trivial logic (branches, loops, parsers, money, security, concurrency) comes with tests.
  Cover edge cases: empty, one item, max, unicode, zero, negative, duplicates, timeouts.
- **Arrange–Act–Assert.** One behaviour per test. The test name says the scenario and expected
  result: `rejects_expired_token`.
- Tests are deterministic: no real clock, network, randomness, or order dependence. Inject them.
- Prefer real objects and fakes over mocks. Mock only at system boundaries. Too many mocks means
  the design is too coupled.
- Test code is real code: keep it simple and readable. Small duplication in tests is fine if it
  makes each test clear on its own.
- Run the relevant tests, linter and type checker before saying a task is done. Report failures honestly.

### 1.9 Concurrency
- Avoid shared mutable state. Prefer message passing, immutable data, or clear ownership.
- Every concurrent task has an owner, a way to be cancelled, and a known end. No fire-and-forget.
- Hold locks briefly. Never call unknown code or do I/O while holding a lock. Lock in a fixed order.
- Put timeouts on every network call and every wait on something external.
- Retries need backoff with jitter, a limit, and idempotent operations.

### 1.10 Security (never cut)
- Never trust input. Validate type, length, range and format at the boundary.
- **Parameterized queries only.** Never build SQL, shell commands, HTML, or paths by joining strings
  with user input.
- No secrets in code, logs, error messages, URLs, or commits. Load them from env or a secret store.
- Least privilege for tokens, DB users and file permissions. Default to deny.
- Use well-known crypto libraries. Never write your own crypto. Use constant-time comparison for secrets.
- Keep dependencies few, pinned, and from trusted sources.

### 1.11 Performance
- **Make it work, make it right, then make it fast**, and only if measured. Profile before optimizing.
- Do pick the right algorithm and data structure from the start. Avoid accidental O(n²), N+1
  queries, and allocations inside hot loops.
- Batch I/O. Stream large data instead of loading it all into memory.
- Bound everything: queues, caches, retries, request sizes, result pages.

### 1.12 Observability
- Use structured logs (key/value), not built strings. Log at boundaries and decision points, not in tight loops.
- Levels mean something: `error` needs action, `warn` is unusual, `info` is a business event,
  `debug` is for developers.
- Include IDs that link events (request ID, trace ID). Never log secrets or personal data.

### 1.13 APIs and compatibility
- Make APIs easy to use correctly and hard to use wrongly. Safe defaults.
- Be strict in what you send. Validate what you receive.
- Don't break public contracts. Add new fields or versions; deprecate before removing.
- Operations that may be retried (network handlers, jobs, migrations) must be idempotent.

### 1.14 Changes and commits
- One logical change per commit or PR. Don't mix refactors with behaviour changes.
- Keep the diff small and focused. Don't reformat or rename code you aren't changing.
- Commit message: imperative subject (≤ 72 chars) saying *what*; body saying *why*.
- Leave the code a little better than you found it, but only in the area you touched.
- Formatting and lint rules belong to tools (formatter, linter, CI), not to review comments.

---

<!-- lang:* -->
## 2. Language-specific rules

Apply the universal rules first. These sections add what is idiomatic in each language.
Always run the project's formatter and linter.
<!-- /lang:* -->

<!-- lang:go -->
### Go
Sources: Effective Go, Go Code Review Comments, Google Go Style Guide.

- **Tooling:** `gofmt`/`goimports`, `go vet`, `staticcheck` or `golangci-lint`. Tests use `-race`.
- **Errors are values.** Check every error. Never `_ = err`. Return `error` last.
- Wrap with context: `fmt.Errorf("open config %q: %w", path, err)`. Error strings are lowercase
  with no trailing punctuation. Don't start them with "failed to".
- Compare errors with `errors.Is`; extract with `errors.As` (or `errors.AsType[T]` on Go 1.26+).
  Combine with `errors.Join`. Use sentinel errors (`var ErrNotFound = errors.New(...)`) only for
  conditions callers must check.
- `panic` only for programmer bugs or impossible states. Never panic across a package boundary
  for an ordinary failure.
- **Accept interfaces, return structs.** Define interfaces where they are *used*, not where they are
  implemented. Keep them small (1–3 methods). Don't create an interface before a second
  implementation or a test needs one.
- **Make the zero value useful** (`sync.Mutex`, `bytes.Buffer`). Prefer `var x T` for zero values.
- `context.Context` is the first parameter of any call that does I/O or may block. Never store it in a struct.
- **Goroutines:** know how each one stops. Use `errgroup` or `sync.WaitGroup` (`wg.Go` on 1.25+).
  Close channels from the sender only. "Share memory by communicating."
- Prefer synchronous functions. Let the caller add concurrency.
- Package names: short, lowercase, one word, no `util`/`common`/`helpers`. Don't repeat the package
  in the name: `http.Client`, not `http.HTTPClient`.
- Initialisms keep one case: `userID`, `HTTPServer`, `ParseURL`.
- Receiver names: short and consistent (`c *Client`), never `this`/`self`. Use pointer receivers
  if any method needs one, or the struct is large or holds a mutex.
- Use `defer` for cleanup, right after acquiring the resource.
- Use modern std: `slices`, `maps`, `min`/`max`, `for i := range n`, iterators (`iter.Seq`),
  `log/slog` for structured logs, `new(expr)` on 1.26+.
- Tests: table-driven with `t.Run`, `t.Helper()` in helpers, `t.Context()` (1.24+), `cmp.Diff`
  for comparison. Messages read `got X, want Y`.
- Avoid `init()` and package-level mutable state. Avoid naked returns in non-trivial functions.
- Use `internal/` for packages that must not be imported by other modules.
<!-- /lang:go -->

<!-- lang:rust -->
### Rust
Sources: Rust API Guidelines, Clippy, The Rust Book, Rust Design Patterns.

- **Tooling:** `cargo fmt`, `cargo clippy -- -D warnings` (consider `clippy::pedantic` selectively), `cargo test`.
- **No `unwrap()`/`expect()` in library or production paths.** Use `?`. `expect("reason")` only for
  real invariants, and the message states the invariant.
- **Errors:** libraries use typed errors (`thiserror`), applications use `anyhow`/`eyre` with
  `.context(...)`. Keep the source chain with `#[from]`/`#[source]`.
- **Use the type system:** newtypes for IDs and units, enums for states, `Option` instead of null-like
  sentinels, typestate or builders for multi-step setup.
- Exhaustive `match` on your own enums; avoid `_ =>` wildcards that hide new variants.
- **Borrowing:** accept the most general borrowed form: `&str` not `&String`, `&[T]` not `&Vec<T>`,
  `impl AsRef<Path>` for paths. Return owned values.
- Avoid `.clone()` to quiet the borrow checker; rethink ownership first. `Rc<RefCell<…>>` and
  `Arc<Mutex<…>>` are a last resort, not a default.
- Implement standard traits: `Debug` always; `Clone`, `PartialEq`, `Eq`, `Hash`, `Default`,
  `Display` where they make sense. Convert with `From`/`TryFrom`, not custom methods.
- Prefer iterators and combinators over index loops when it reads more clearly. Don't chain so long
  that it's hard to follow.
- **Naming (RFC 430):** `snake_case` functions, `CamelCase` types, `SCREAMING_SNAKE` constants.
  Conversions: `as_` (cheap borrow), `to_` (expensive), `into_` (consumes). Getters have no `get_` prefix.
- `unsafe` is rare, as small as possible, and every block has a `// SAFETY:` comment proving the invariants.
- Public items have doc comments with an example, plus `# Errors`, `# Panics`, `# Safety` sections when relevant.
- Keep visibility minimal: `pub(crate)` by default, `pub` only for the real API.
- Use `#[must_use]` on functions whose result must not be ignored.
- Async: never block in async code (use `spawn_blocking`); don't hold a `std::sync::Mutex` guard across `.await`.
<!-- /lang:rust -->

<!-- lang:python -->
### Python
Sources: PEP 8, PEP 20, PEP 484+, Google Python Style Guide.

- **Tooling:** `ruff` (lint + format), a type checker (`mypy --strict` or `pyright`), `pytest`.
  Manage with `uv` and `pyproject.toml`. Use a `src/` layout for packages.
- **Type-hint every function signature.** Modern syntax: `list[str]`, `dict[str, int]`, `X | None`.
  Use `Protocol` for structural types, `TypedDict` for dict shapes, `Literal`/`Enum` for fixed choices.
- Model data with `@dataclass(frozen=True, slots=True)` (internal) or Pydantic (validated
  external input). Don't pass raw dicts through many layers.
- **EAFP** where it's the idiom (`try` around a dict access), but keep `try` blocks tiny and catch
  specific exceptions. Never bare `except:`; never `except Exception: pass`.
- Re-raise with cause: `raise ConfigError(...) from err`. Define a small exception hierarchy per package.
- Use context managers (`with`) for files, locks, connections and transactions.
- **Never use mutable default arguments** (`def f(x=[])`). Use `None` and create inside.
- Idioms: comprehensions (simple ones only), `enumerate`, `zip(strict=True)`, unpacking, f-strings,
  `pathlib` over `os.path`, `any`/`all`, generators for large or lazy data.
- Truthiness: `if items:` for collections, but `if x is None:` for None checks.
- Imports at the top, absolute, grouped (stdlib, third-party, local). No `from x import *`.
- `logging` with `logger = logging.getLogger(__name__)`; pass args lazily (`logger.info("x=%s", x)`).
  Never `print` in library code.
- No work at import time. Put script entry points behind `if __name__ == "__main__":`.
- Docstrings for public modules, classes and functions (Google or NumPy style; pick one per repo).
- Tests: plain `assert`, fixtures over setup classes, `pytest.mark.parametrize` for tables,
  `tmp_path` for files.
- Async: never call blocking I/O inside `async def`. Use `asyncio.TaskGroup` for structured concurrency.
- Run untrusted or downloaded Python with `python -I`.
<!-- /lang:python -->

<!-- lang:typescript -->
### TypeScript / JavaScript
Sources: TypeScript Handbook, typescript-eslint, Google TypeScript Style Guide.

- **Tooling:** `tsc` with `"strict": true`, plus `noUncheckedIndexedAccess`,
  `exactOptionalPropertyTypes`, `noImplicitOverride`. ESLint (`typescript-eslint` type-aware rules)
  and Prettier, or Biome.
- **No `any`.** Use `unknown` and narrow it. Parse external data (HTTP, JSON, env, storage) at the
  boundary with a schema (e.g. Zod/Valibot) and derive types from it (`z.infer`).
- Avoid `as` casts and non-null `!`. Each one is a claim the compiler can't check; narrow instead.
  Use `satisfies` to check a value against a type without widening it.
- **Discriminated unions** for state (`{ status: "ok"; data } | { status: "error"; error }`), with
  exhaustive `switch` ending in an `assertNever(x: never)` check.
- `const` by default, `let` when reassigned, never `var`. Prefer `readonly` fields and
  `ReadonlyArray`/`as const` for data that must not change.
- Prefer union of string literals or `as const` objects over `enum`.
- Use `type` for unions and compositions, `interface` for object shapes that may be extended.
  Pick one per repo and stay consistent.
- Use `===`. Use `?.` and `??` (not `||` when `0`/`""` are valid values).
- **Async:** always `await` or return promises; no floating promises (enable
  `no-floating-promises`). Use `Promise.all` for independent work, `Promise.allSettled` when partial
  failure is fine. Pass an `AbortSignal` for cancellation.
- Throw `Error` instances (or subclasses), never strings. Use `cause` for wrapping:
  `new Error("load user", { cause: err })`. `catch (e)` gives `unknown`; narrow it.
- ES modules, named exports (no default exports in libraries). No barrel files that create cycles
  or hurt tree-shaking.
- Pure functions and immutable updates (spread, `structuredClone`, `toSorted`/`toSpliced`) over in-place mutation.
- React (if used): components are pure; derive state instead of syncing it with `useEffect`;
  keep state as local as possible; stable keys from data IDs, not array indices.
<!-- /lang:typescript -->

<!-- lang:cpp -->
### C++
Sources: C++ Core Guidelines (Stroustrup & Sutter), Google C++ Style Guide.

- **Tooling:** `clang-format`, `clang-tidy` (`cppcoreguidelines-*`, `modernize-*`, `bugprone-*`),
  build with `-Wall -Wextra -Wpedantic -Werror`, test with ASan/UBSan/TSan. C++20 or later where the project allows.
- **RAII for every resource** (memory, files, locks, sockets). The destructor releases it. No naked
  `new`/`delete`/`malloc`/`free` (R.10, R.11).
- **Ownership:** `std::unique_ptr` by default (`std::make_unique`); `std::shared_ptr` only for real
  shared ownership (`std::make_shared`); `std::weak_ptr` to break cycles. Raw pointers and references
  are non-owning (R.3).
- **Parameters:** cheap types by value; others by `const T&`; `T&` for out/in-out; `T&&` for sink
  params you move from. Take smart pointers as params only to express lifetime (F.7, R.30).
  Use `std::span` and `std::string_view` for non-owning views (and never let them outlive the data).
- **Rule of zero:** classes that don't manage resources declare no special members. If you need one,
  handle all five.
- `const` everything you can: variables, member functions, references. `constexpr` for
  compile-time values. `[[nodiscard]]` on functions whose result must be used.
- Use `enum class`, `std::optional`, `std::variant` + `std::visit`, `std::expected` (C++23) for
  errors, instead of sentinels, unions, and out-params.
- Mark single-argument constructors `explicit`. Mark overrides `override`/`final`.
- Use the standard library and `<algorithm>`/`<ranges>` over hand-written loops when it's clearer.
- Use `auto` when the type is obvious or noisy, not when it hides important information.
- No C-style casts; use `static_cast` etc., and make each cast rare and justified.
- Exceptions *or* error codes per project convention; never let exceptions cross a C ABI or destructor.
- Headers: include what you use, `#pragma once` (or guards), no `using namespace` in headers.
  Keep implementation details out of headers.
- Concurrency: `std::jthread`, `std::scoped_lock` for multiple mutexes, `std::atomic` only when you
  understand the memory order. Avoid data races; TSan in CI.
<!-- /lang:cpp -->

<!-- lang:c -->
### C
Sources: SEI CERT C, Linux kernel coding style.

- Compile with `-Wall -Wextra -Werror`, run ASan/UBSan and Valgrind.
- Check every return value (`malloc`, `read`, `write`, `close`, `snprintf`).
- One clear owner for each allocation. Single exit cleanup with `goto out;` is an accepted idiom.
- Never `gets`, `strcpy`, `sprintf`. Use bounded versions and check for truncation.
- Use `size_t` for sizes and indices; watch for signed/unsigned mixing and integer overflow.
- `static` for file-local functions and globals. `const` for pointers you don't write through.
- Initialize all variables. Set freed pointers to `NULL` if they stay in scope.
<!-- /lang:c -->

<!-- lang:shell -->
### Shell (Bash)
Sources: Google Shell Style Guide, ShellCheck.

- Use shell only for small glue scripts (roughly < 100 lines, simple control flow). Anything
  bigger, or with real data structures, goes in a real language.
- Start with `#!/usr/bin/env bash` and `set -euo pipefail`. Know where `-e` does not apply
  (inside `if`, `&&`, `||`, and functions called from them).
- **Quote every expansion:** `"$var"`, `"$@"`, `"$(cmd)"`. Use arrays for argument lists.
- `[[ ... ]]` for tests, `$(...)` not backticks, `local` for function variables, `readonly` for constants.
- Use a `main` function and call `main "$@"` at the bottom.
- Clean up temp files with `mktemp` + `trap 'rm -rf "$tmp"' EXIT`.
- Send errors to stderr (`>&2`) and exit non-zero.
- Run `shellcheck` and fix every warning (or disable one with a comment saying why).
- Never `eval` input. Never parse `ls` output. Use `--` before user paths.
<!-- /lang:shell -->

<!-- lang:sql -->
### SQL and data
- Parameterized queries only. Never format values into SQL.
- Name columns explicitly; no `SELECT *` in application code.
- Migrations are forward-only, small, reversible where possible, and safe to run on a live system
  (add column → backfill → switch reads → drop old column).
- Add constraints (`NOT NULL`, `UNIQUE`, foreign keys, `CHECK`) in the database. The DB is the last line of defence.
- Index for the queries you actually run. Check with `EXPLAIN`. Watch for N+1 queries from ORMs.
- Use transactions for multi-statement changes; keep them short. Paginate with keyset (cursor), not
  large `OFFSET`, on big tables.
- Store time in UTC (`timestamptz`), money as integer minor units or `DECIMAL`, never float.
<!-- /lang:sql -->

---

## 3. Definition of done

A change is done when all of these are true:

- [ ] It does what was asked, completely, including every caller, test, fixture and doc it affects.
- [ ] It is the simplest change that does that. Nothing speculative was added.
- [ ] Formatter, linter and type checker pass.
- [ ] Relevant tests pass, and new logic or bug fixes have tests.
- [ ] Errors are handled; inputs at trust boundaries are validated; no secrets are exposed.
- [ ] Names, comments and docs match the code.
- [ ] Any shortcut has a `shortcut:` comment. Anything skipped or unverified is reported.

---

## References

- John Ousterhout — *A Philosophy of Software Design*
- Google Engineering Practices — https://google.github.io/eng-practices/review/reviewer/looking-for.html
- Google Style Guides — https://google.github.io/styleguide/
<!-- lang:go -->
- Effective Go — https://go.dev/doc/effective_go · Go Code Review Comments — https://go.dev/wiki/CodeReviewComments
<!-- /lang:go -->
<!-- lang:rust -->
- Rust API Guidelines — https://rust-lang.github.io/api-guidelines/checklist.html
<!-- /lang:rust -->
<!-- lang:python -->
- PEP 8 — https://peps.python.org/pep-0008/
<!-- /lang:python -->
<!-- lang:typescript -->
- TypeScript Handbook — https://www.typescriptlang.org/docs/handbook/
<!-- /lang:typescript -->
<!-- lang:cpp -->
- C++ Core Guidelines — https://isocpp.github.io/CppCoreGuidelines/
<!-- /lang:cpp -->
<!-- lang:c -->
- SEI CERT C — https://wiki.sei.cmu.edu/confluence/display/c
<!-- /lang:c -->
<!-- lang:shell -->
- ShellCheck — https://www.shellcheck.net/
<!-- /lang:shell -->
