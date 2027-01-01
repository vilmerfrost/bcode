# bcode v2.8.0

## Quick start for agents

Start with `bcode tree` for a map and `bcode search main --repo . --glob 'src/*.blood' --json` for code. Use `bcode --version` to check the installed build, `bcode <COMMAND> --help` for per-command syntax (`tree`, `search`, `deps-search`, `callers`, `read`, `outline`, `glob`, `pack`, `dependency`, `git`, `check`, `mcp`, `torture-check`), and `bcode mcp --probe --json` (or `bcode probe-mcp --json`) to verify MCP health in one call. In managed repositories follow the local runner and approval rules. In other repositories, run the CLI directly. A missing command exits 2.

Exit 0 means success, 1 means a failed check/probe or torture check, 2 means invalid input or a repository error, and 3 means I/O failure. With `BCODE_OFF=1`, ordinary reads return a disabled result and torture checks exit 78.

Search and pack look at up to 256 files in parallel, in the checkout and in a commit, and collect the results in path order. The walk lists the folders of one level in parallel and starts in the requested paths. Glob checks regular files for hard links itself. Search and pack leave that to the pinned reader. Historical scans resolve one tree and use its own ignore rules. Search counts past the display limit. If regex work exceeds the budget, all matches are discarded and an error is reported (CLI exit 2, MCP `isError: true`).

Read several things in one call. A line flag (`--start`/`--end`, `--lines START..END`, `--slices`), `--symbol`, `--section` (repeatable) or `--around-line` belongs to the path before it:

```sh
bcode read src/main.blood --lines 1..40 --json
bcode read src/app.ts --symbol App.render README.md --section Build --section Usage docs/api.md --around-line 40 --context 10 --json
bcode search -e old_api -e legacy_name --glob 'src/*.blood' --changed-only --base main --group-by-file --symbols --json
bcode callers load_live_index --context 2 --json
bcode pack --route 'POST /api/orders' --symbol create_order --must-include src/schema.ts --reserve-tests-pct 20 --reserve-docs-pct 10 --json
bcode deps-search CursorToken --json
bcode outline src/main.blood src/scan.blood --kind function,method --min-lines 50 --json
bcode dependency bsafe --symbol ScopeCoverage --json
bcode glob --stats
bcode git worktrees --branch main --locked --json
bcode git summary --json
bcode check --scope dirty --json
bcode mcp --probe --json
```

`tree` maps the checkout: folders with file counts, files with line counts, and a token estimate (text bytes / 4). It honors `.gitignore` and the fence. Ignored folders and heavy ones such as `node_modules` fold into one line. Links, secret names and `.git` stay hidden, also with `--all`. Limits keep the shallow levels first, and a cut list ends with `truncated: true` and a hint.

`search` accepts the common ripgrep flags: `-i`, `-l`, `-F`, `-n`, `-g`, `-C N`, `-B N` and `-A N`. Literal is the default, so `-F` changes nothing and conflicts with `--regex`. `-n` is accepted because line numbers are always shown. The older `search PATTERN -n N` still sets the match limit. Context is 0 to 20 lines, and `-A` or `-B` wins over `-C`. A match that does not fit with its context is shown without it and `truncated` is set. `search -l`, also `--files-only` (MCP `files_only`), returns one path per matching file. Search JSON reports `count` shown, `total` found and `truncated`. Skipping oversized files or invalid UTF-8 sets `total_is_partial` to true and adds `skipped_files`. Detected NUL binaries and fenced names do not count. Long lines show a UTF-8 window around the first hit.

Use `search -e '-> u64'` or `search -- --json` for patterns that start with a dash. `search -il -C2 -m 3 word src/ lib/a.ts --glob='*.ts'` stays in two paths. `--path PATH` does the same and also works on pack and glob. MCP `code_search`, `code_pack` and `code_glob` take `paths`, an array. A file has to lie in one of the paths and to match the globs. `src` never covers `srcx`. The repository root (for example, `.` or `./`) selects the whole checkout. Every path still gets checked. A missing, outside or fenced path fails the request (CLI exit 2, MCP `isError: true`). A path that `.gitignore` hides is searched when you name it. `-m` sets the global match limit. Empty text searches leave stdout empty and report the file count or unmatched glob on stderr. Usage errors give one usage line.

If `bcode search 'foo|bar'` finds no literal matches, it suggests `bcode search --regex 'foo|bar'` on stderr. The command still exits 0. CLI JSON and MCP `code_search` include the same advice in `hint`. Use `"mode": "regex"` in MCP. The hint appears only on a literal miss with unescaped regex syntax such as `|`, `.*`, `.+`, `\b`, `\d`, `\s`, `\w`, `^`, `$` or `[a-z]`. The short flag `-r` exits 2 and points to `--regex`.

A cut result has more pages across `search`, `deps-search`, `callers`, `glob`, `read`, `outline`, `pack`, `tree`, `dependency`, `git` and `check`. JSON reports `returned`, `total`, `truncated` and an opaque `bsafe.handle` `bcur_v1_...` `next_cursor` (zero plaintext filesystem paths inside encoded cursors). Repeat the request with `--cursor TOKEN` (MCP `cursor`) until `next_cursor` is null. Use `--total first` on search to carry the snapshot total in the cursor and skip pre-cursor files on page 2+, `--no-total` to omit totals, or `--all-pages` (bounded at 32 MiB). See [Pages](#pages).

Repeat `-g` or `--glob` on search, deps-search, callers, tree, glob or pack. Globs containing `/` (`src/*.blood`, `tests/unit/*.py`, `/src/**`, `./src/**`, `src/`, `src/**`) match against repo-relative paths; bare globs without `/` (`*.blood`, `test_*.py`) match basenames at any depth; standalone `**` matches all files at root and any depth. `!vendor/**` and `!vendor` exclude matching directories and all files under them. A file must match any one include and no `!` exclusion. With only exclusions, start with all eligible files. The positional glob counts too. MCP `code_search`, `code_callers`, `code_deps_search`, `code_tree` and `code_glob` accept `glob` as a string or a nonempty array of strings.

Read and outline accept `./` and absolute paths inside the root. Both check links and report missing files. A text read past EOF reports the line count. Outline skips symbols ending before `--start N` (MCP `start_line`). Continue a cut page at `next_start_line`. Starting on a declaration skips its enclosing class. Unsupported extensions get a note. Shell outlines handle path globs and parameter expansion.

MCP treats optional null fields as absent. `code_tree`, `code_check` and `code_glob` accept calls without `arguments`. The `git_inspect` schema and usage error list all thirteen actions. Oversized Git JSON uses `format: "text"` and a bounded text rendering in `content`, with `truncated: true` and applicable status and withholding fields.

Repeated single-value flags (flags other than repeatable ones such as `-g`/`--glob`, `--path`, `-e`/`--pattern`, `--kind`, `--route`, `--must-include`/`--include`, `--dep`, `pack --symbol`, and `read --section`, as documented in command help), `base` beside `ref`, and ambiguous Git revision inputs are usage errors. In MCP these return `bad_args: ` and a message that names the argument and lists the allowed ones. Working file reads can return fixed, path-free refusals. Other failures return only their code. Use `args` with two revisions for Git comparisons. `outline` adds bounded declaration signatures. Pack weighs a matching declaration or filename word by how rare the task word is, so a helper named after a common word cannot outrank the named module. Test files rank lower.

Map a checkout, read files, search a checkout or commit, outline symbols and assemble a small context pack. The CLI and JSON-RPC server share the same implementation. The runtime and tests use Blood 0.0.28 throughout, with 0% Python and no Git subprocesses.

## Local telemetry

The CLI uses [btelemetry 0.4.0](https://github.com/vilmerfrost/btelemetry/tree/f826017df245b5faca62a52fab8d761d337dd74c).
Source builds need a C11 compiler for its peak RSS shim. The dependency has
`.Clock`, `.Env`, `.Fs` and FFI access. Each CLI command logs a timestamp,
the tool and a known command name, the project basename, elapsed time, peak RSS,
stdout bytes, estimated tokens and exit code. It omits arguments, full paths and
output content.

MCP/RPC mode (`bcode mcp` or `bcode rpc`) records one line per tool call. Each line uses a fixed label such as `rpc-read` and counts the complete framed reply. Timing excludes idle time between requests. Handshakes, notifications and server shutdown add no lines.

Run `bloodtools stats --tool bcode` to read the local log. It defaults to
`$XDG_CACHE_HOME/bloodtools/telemetry.jsonl` or `~/.cache/bloodtools/telemetry.jsonl`.
Set `BLOODTOOLS_TELEMETRY_FILE` to a dedicated file in a trusted directory.
Project names can be sensitive. Set `BLOODTOOLS_TELEMETRY=0` or
`BLOODTOOLS_NO_TELEMETRY=1` to skip recording.

## Build

Install Blood 0.0.28 and a C11 compiler. `package.blood` and `package.lock` pin [`bgit`](https://github.com/vilmerfrost/bgit) (`f2ec8e823add7746139e73e57fb7e87f18685ae9`, v2.8.0), [`bsafe`](https://github.com/vilmerfrost/bsafe) (`6f9a64ded402a763f7dcd93f07e10cb48268d949`, v0.4.0) and [`btelemetry`](https://github.com/vilmerfrost/btelemetry) (`f826017df245b5faca62a52fab8d761d337dd74c`, v0.4.0) directly from GitHub. `bsafe` gets the `.Fs` capability only. `bgit` gets `.Fs` and `.Scheduler`, for its parallel status:

```sh
blood build --release -o ./bcode
./bcode --help
```

## CLI

```sh
./bcode tree --repo .
./bcode tree --repo . src --depth 2 --glob '*.blood' --json
./bcode read --repo . src/main.blood --lines 1..12 --json
./bcode read --repo . src/main.blood --start 1 --end 12 --json
./bcode read --repo . src/main.blood --slices 1..3,15..18 --ref HEAD
./bcode read --repo . src/util.blood --symbol dir README.md --section 'Policy and cache' --json
./bcode search --repo . 'fn main' --glob 'src/*.blood' --max-matches 10
./bcode deps-search --repo . CursorToken --json
./bcode callers --repo . load_live_index --context 2 --json
./bcode search --repo . 'fn ' src/read.blood src/walk.blood -l
./bcode search --repo . -i -C 2 'todo' -g '*.vue' -g '*.ts' -g '!*.spec.ts'
./bcode search --repo . 'fn [a-z_]+' --regex --ref HEAD --json
./bcode glob --repo . 'src/**/*.blood'
./bcode glob --repo . '*' --path src --stats --json
./bcode glob --repo . '*' --json --cursor "$NEXT_CURSOR"
./bcode dependency --repo . bsafe --symbol CompiledFence.new
./bcode git --repo . worktrees
./bcode outline --repo . src/main.blood --ref HEAD --start 100 --json
./bcode pack --repo . --task 'pinned file reader' --budget 1200 --json
./bcode git --repo . status --json
./bcode git --repo . show HEAD:src/main.blood
./bcode git --repo . diff HEAD -- src/main.blood
```

The repository defaults to the current directory. Paths are relative to its root unless read or outline receives an in-root absolute path. Reads use inclusive, one-based lines and accept up to 64 comma-separated ranges. `read` accepts files up to 32 MiB, so a slice of a long log or list works. The output stays within the token ceiling. Search, pack and outline take files up to 2 MiB. Invalid UTF-8 and NUL bytes are refused for text operations. A scan skips files that it cannot read or that are too large.

`read` and MCP `code_read` preserve line endings, stop at the last complete line that fits the byte budget, and always include full-file `sha256` (lowercase 64-char hex) and `bytes` independent of the displayed slice so agents can pass `expected_sha256` straight into `bedit`. For a truncated range, resume with `--cursor TOKEN` (MCP `cursor`) or `--start`/`start_line` set to the last `slices` entry’s `end_line` plus one. Concatenate the JSON `content` strings directly. Text mode puts a truncation notice on its own line. A complete final line keeps its original ending, even when it has no newline.

If the first requested line alone exceeds the budget so no complete line fits, the command exits 2 with `page_empty` (MCP `isError: true`), reporting the exact bytes needed and a working `--max-tokens` value (or honestly reporting the active budget ceiling when the line exceeds `4 MiB` or a `bcode.toml` cap).

`read PATH --symbol NAME` reads one declaration, found with the outline of the file. The full name wins, then `Parent.name`, then the last part of a dotted name such as `add` for `Rows.add`. Names keep their case. When several declarations share the name, `slices` lists all of them, up to 16, and `matches` counts them. `read PATH --section HEADING` reads a Markdown section from its `#` heading to the next heading of the same or a higher level. Give the title in any case, the title with its `#` marks to fix the level, or the GitHub anchor, where `build-1` is the second `Build`. Headings underlined with `===` or `---` are not found. A name that is not there exits 2 and lists similar ones.

Several paths make a batch, up to 64 targets and 64 MiB. JSON has `files` in the order of the request, each in the form of a single read, then `count`, `errors`, `tokens` and `truncated`. A target that fails has `error` and `message` in its place, the others are still read, and the CLI exits 2. Small targets get their full text, and large ones share the rest of the budget evenly. Text output starts each target with `==> path:1..20 <==`. A single path keeps the older answer.

`dependency PACKAGE --symbol NAME` finds a declaration in an installed package and prints it. It looks for the package in `package.lock` (the Blood package store, by content hash), `node_modules` and the `site-packages` of `.venv` or `venv`. Python names may be the ones to install or to import. JSON `matches` have `ecosystem`, `version`, `origin`, `path` in the package, lines, `signature` and `content`. Files of tests and examples come last. The package folder is the root of its own policy: the fence and the pinned reader apply, links that leave the package are not followed, and nested `node_modules` are other packages. Files with a second hard link are refused here too. Some installers create them, and `skipped_files` counts them. Only declarations are found. A CommonJS `exports.name = ...` is an assignment.

`glob --stats` (MCP `stats`) counts files and bytes and lists the ten most frequent extensions in place of the paths. `other` sums up the rest. Without a pattern the CLI counts every visible file.

### Pages

`search`, `deps-search`, `callers`, `glob`, `read`, `outline`, `pack`, `tree`, `dependency`, `git` and `check` all return opaque `bsafe.handle` (`bcur_v1_...`) read-revalidated session cursors. `--max-tokens` limits output bytes across all paginated commands (`pack` also aliases `--budget`). Row/entry counts are limited per command: `search`, `deps-search` and `callers` accept `--limit`/`-m`/`--max-matches`, `git` and `dependency` accept `--limit`/`-n`, and `tree` accepts `--max-entries` (and `--depth`); `glob`, `pack`, `read`, `outline` and `check` do not accept `--limit` or `--max-matches` and paginate by `--max-tokens` (`pack --budget`). When rows are left, JSON has `returned`, `total`, `truncated` and `next_cursor`, and text output ends with `Next page: --cursor TOKEN`. Send the same request again with `--cursor TOKEN`, or `cursor` in MCP. The last page has `next_cursor: null`. `truncated` can be true there too when a long line was shortened (`clipped_lines > 0`), so follow `next_cursor` and not `truncated`.

The pages together hold each row once, in deterministic order, with zero silent drops on oversized lines (including `-l`/`files_only`). Search JSON reports `mode` (`literal`|`regex`), `files_searched`, `omitted_rows`, `clipped_lines` and `coverage` (`bsafe.coverage.ScopeCoverage`). Use `--total first` to compute the full total once on page 1 and skip pre-cursor files on page 2+, `--no-total` to omit totals, or `--all-pages` to collect pages up to the 32 MiB safety ceiling.

Every cursor uses the `bsafe.handle` `bcur_v1_...` wire format with zero plaintext filesystem paths (even after base64 decoding). It binds the root, operation, query, globs, paths, filters, flags and revision via `scope_hash`, and revalidates live content/state via `tree_fingerprint` on `search`, `read`, `outline`, `pack`, `callers` and `git worktrees`. Cross-scope reuse (`ScopeMismatch`), underlying edits (`StaleTree`), unsupported versions (`UnsupportedVersion`) or damaged tokens (`Malformed`) exit 2 in CLI `--json` with `"error":"bad_args"` and structured `"code"` (`cursor_scope_mismatch`, `cursor_stale_tree`, `cursor_unsupported_version`, `cursor_malformed`) plus `"message"`, and zero path leaks. A budget too small for one row or line exits 2 in CLI `--json` with `"code":"page_empty"`. In MCP, cursor and `page_empty` errors return `isError: true` with a path-free `"bad_args: <message>"` text payload. `--stats` has no pages.

`tree [PATH]` lists 4 levels and 200 entries by default. Change them with `--depth N` and `--max-entries N`. The heading gives files, folders and estimated tokens for everything below `PATH`, also past the listed levels. Binary files, and files over 2 MiB, show a size in place of lines. Folders that stand folded are not walked and not counted. `--all` walks them and lists ignored files. JSON has `entries` with `path`, `kind`, and `files` or `lines` and `bytes`, then `count`, `total`, `files`, `dirs`, `collapsed`, `estimated_tokens` and `truncated`. `lines` is null for a file whose lines were not counted.

With context, text output follows ripgrep: `path:12:text` is a match, `path-11-text` is a line near it and `--` marks a gap. JSON rows gain `context_before` and `context_after`, arrays of `line` and `text`. Case folding follows Unicode. With `-i`, a pattern has at most 512 bytes.

Search returns matching lines, up to 100 by default. Globs without a slash match basenames at any depth. Search, glob and pack honor nested `.gitignore` rules including negation. Historical scans use the commit's own ignore files. The native regex matcher uses DFA or PikeVM execution and a bounded compiler. Patterns are limited to 512 bytes. The scan budget is 4,294,967,296 units. A flat DFA costs one unit per line byte plus one per line. Other paths, including PikeVM, multiply that cost by the pattern length in bytes plus one. The compiler can also refuse excessive expressions.

When every match of a pattern must hold some literal text, as `shard` in `fn [a-z_]+shard\(`, search looks for that text first and runs the regex only on lines with it. Other lines cost nothing from the budget. An alternation at the top level, an inline flag or an escape that proves no text turns this off. With `-i` the text is split at `k`, `s` and characters outside ASCII, because `K` (Kelvin) and `ſ` fold to ASCII letters. The matches are the same with and without it.

Outlines cover Blood (including full `needs { ... }` / `fails { ... }` signatures and named `test "..."` blocks), Python (including extensionless `#!/usr/bin/env python3` scripts and nested class methods), TypeScript, JavaScript (including Vitest/Jest `describe`/`it`/`test` titles), Vue, Shell, C headers and source, SQL, Bicep and Markdown (real heading/section trees with normalized GitHub anchors, line ranges, parents and byte sizes, ignoring fenced code blocks). Pass multiple paths to `outline` (MCP `paths`) with `--kind` and `--min-lines` for batched function-length inventories.

Pack ranks substring frequencies with BM25 length normalization, boosts recent Git activity, and supports explicit `F33` seeding via `--route ROUTE` (seeding route handlers, callers and schema/DTO files), `--symbol NAME` (seeding definitions, callers and importers via `bsafe.index`), `--must-include FILE` / `--include FILE` (mandatory files emitted FIRST before budget truncation), and `--reserve-tests-pct N` / `--reserve-docs-pct N` (reserving test and documentation budget so high-volume source files never crowd them out). JSON emits `seeded_by`, `mandatory_included`, `test_budget_used`, `doc_budget_used` and `next_cursor`.

`callers SYMBOL` (MCP `code_callers`) uses the shared `bsafe.index` (`V06`) snapshot + live content-hash-verified dirty overlay (always checking live file SHA-256 hashes so dirty edits are never missed) and returns callers with surrounding `context` snippet lines, enclosing `caller`, `path`, `line`, `edge_kind`, matching `definitions` and opaque `bcur_v1_...` cursor pagination. When `total >= 3`, it also emits shell-safe `bedit rename-symbol` and `bedit propagate-param` dry-run refactor commands in JSON `follow_ups` and the text `Refactor (N callers):` footer.

`deps-search PATTERN` (and `search PATTERN --deps`, MCP `code_deps_search`) searches inside declared dependencies from `package.blood` (local `.Path` and cached `package.lock` Blood packages), `package.json`, `pyproject.toml` and `requirements*.txt` with per-match `dep_name` + `source` attribution under isolated per-package `bsafe.fence` policies.

`--max-tokens` sets the output budget (default `8192`; callers may lower it or raise it up to `4194304` unless `bcode.toml` explicitly pins a stricter ceiling). Pack also accepts `--budget`. A token is charged for each UTF-8 byte of content, a conservative upper bound for byte-based tokenizers. For result lists, the charge includes serialized rows and separators. JSON metadata and the MCP envelope are outside the budget. A clipped Git response contains a text prefix. Use `--json` for explicit truncation flags.

| Git action | Arguments |
| --- | --- |
| `status` | Optional `--cursor`, `-n N`, and paths after `--` |
| `summary` | Unified branch, HEAD, upstream, staged/unstaged/untracked/withheld counts, worktree count, last commit |
| `log` | `[-n N] [--cursor TOKEN] [REV or BASE..TIP] [-- PATH ...]` |
| `refs` | Optional prefix such as `refs/heads`, `[-n N] [--cursor TOKEN]` |
| `show` | Commit or `REV:PATH` |
| `show-stat` | Commit metadata + fenced diff-stat (with real graph rendering in text mode) |
| `diff`, `diff-stat`, `diff-check`, `changed-files` | Checkout, `--staged`/`--cached`, one revision, two revisions, `A..B` or `A...B`, optional `--cursor`, then optional paths after `--` |
| `merge-base` | Two revisions |
| `merge-tree` | Optional base followed by two revisions. Merges stay in memory. |
| `worktrees` | `[--branch PAT] [--path-filter PAT] [--locked] [--prunable] [-n N] [--cursor TOKEN]`. Snapshot-checked pagination; never truncates mid-row. |

Git operations need a checkout with its own `.git` directory or a linked worktree. The `.git` file of a worktree is followed only when the repository it names also names that worktree, and that repository may lie outside the allowed roots. Submodules, bare repositories and unconfirmed Git pointers are refused. `worktrees` lists the absolute paths of all checkouts that share the repository, also outside the root, and opens none of them. Fenced paths, for example a tracked `secrets.toml`, are omitted from status and change lists and do not stop the request. JSON responses for `status`, `show` and `diff` report a top-level integer `withheld_count`, even when clipped. Status computes `clean` before filtering. A fenced change can therefore give `clean: false` with zero visible entries. The fence protects file paths. It cannot remove sensitive content from an otherwise allowed file or a commit message.

## Policy and cache

Set `--config FILE` or place an optional `bcode.toml` in the repository root. The CLI loads it on each invocation. Restart MCP to load changes. This example uses the supported flat TOML subset with one setting per line, double-quoted string arrays, positive integers, booleans and comments.

```toml
allowed_roots = ["."]
extra_deny_globs = ["*.private", "restricted/**"]
max_tokens = 8192
cache = false
```

Roots are exact canonical repository directories. Relative entries resolve against the startup repository, which must itself be allowed. Without an explicit list, MCP stays in its startup root. An automatically loaded `bcode.toml` cannot grant access outside that root. Entries that resolve outside it are ignored, including symlinks. Only `--config FILE` can authorize external roots. Use it with a trusted file. Invalid policy fails closed. The default budget is 8192, and callers may explicitly raise `--max-tokens` up to 4194304 (4 MiB) unless `bcode.toml` sets `max_tokens` (which pins a hard ceiling up to 4194304). `budget` is an alias for `max_tokens`.

Working files pass through `bsafe.pinned.read_file_safe`. Historical reads use `bgit.Repo.show_file` or `bgit.Repo.file_in` with the same bsafe policy. Absolute paths outside the root, lexical parent traversal, files with a second hard link, Git metadata, `.blood`, the policy filename and bsafe secret names are refused. Additional deny globs only tighten these rules. `dependency` also reads in the Blood package store (`BLOOD_PKG_CACHE`, or `~/.cache/blood/v1/pkgs`), and only in the folder that `package.lock` names by hash.

A symbolic link is read when the file it leads to lies in the root and passes the fence and the deny globs. Every name on the way is checked before it is followed. The pinned reader then opens the real file and never the link, so a link that changes meanwhile cannot redirect the read. `read` JSON adds the real file as `resolved_path`, and `outline` prints it as `path`. Search paths follow the same rule and print the real names. Scans, tree and glob list no links.

For working files, read and outline in the CLI and MCP distinguish a missing file, an outside path or parent traversal, and a symlink that leads out of the root to a verified public target. A fenced name, a denied link target or an uncertain link gives the same generic refusal regardless of whether a secret exists. No message names the target. CLI refusals exit 2 with the message on stderr. With `--json`, stdout carries `"error":"refused"` and a `message` for these cases, and CLI argument errors (`bad_args`) likewise include an actionable `"message"` field on stdout.

For a file outside the root, use its real directory as `--repo` and read its relative name. In MCP, select the authorized directory with `root`. Adding a directory to `allowed_roots` never enables reading through a link that leaves the root.

With `cache = true`, parsed symbol tables are shared under `bcode-v2` in the XDG cache directory or temporary directory. Entries use a `v10` key with the language and content digest, mode 0600 and atomic publication in a 0700 directory. They are not flushed to the disk, because a parse gives them again. Each entry starts with a digest of its content, so one that a power loss damaged counts as a miss. A cache miss or unavailable storage falls back to in-memory parsing. The source is always checked first. Reusable `bsafe.index` call/symbol snapshots and overlays are stored separately under `bcode-idx-v10` in the same cache root. Delete the cache directories to reclaim space.

## MCP

```sh
./bcode mcp --repo .
./bcode mcp --probe --repo . --json
./bcode call code_glob '{"pattern":"*.blood"}' --repo .
```

Send one JSON-RPC 2.0 object per line on stdin, up to 1 MiB. Responses go to stdout. `initialize` advertises `serverInfo.schemaVersion` (`2.8.0`). Discovery exposes 11 tools: `code_read`, `code_search`, `code_glob`, `code_outline`, `code_pack`, `git_inspect`, `code_tree`, `code_dependency`, `code_check`, `code_callers` and `code_deps_search`.

- `code_read`: `path`, `ref`, `start_line`, `end_line`, `lines` (`START..END` alias), `symbol`, `section`, `sections`, `around_line`, `context`, `slices`, `cursor`, `root`, `max_tokens` (returns full-file `sha256`, `bytes`, `returned`, `total`, `next_cursor` per file/slice).
- `code_search`: `pattern`, `patterns`, `path`, `paths`, `glob`, `exclude_glob`, `regex`, `mode` (`literal`|`regex`; `ast` is explicitly rejected), `ref`, `max_matches`, `files_only`, `ignore_case`, `case_sensitive`, `lang`, `context`, `context_lines`, `before_context`, `after_context`, `group_by_file`, `include_symbols`, `changed_only`, `base`, `deps`, `dep`, `no_total`, `all_pages`, `cursor`, `root`, `max_tokens`.
- `code_pack`: `task`, `route`, `symbol`, `symbols`, `must_include`, `reserve_tests_pct`, `reserve_docs_pct`, `glob`, `paths`, `ref`, `budget`, `cursor`, `root`, `max_tokens`.
- `code_callers`: `symbol`, `path`, `paths`, `glob`, `exclude_glob`, `context`, `context_lines`, `limit`, `ref`, `cursor`, `root`, `max_tokens`.
- `code_deps_search`: `pattern`, `patterns`, `dep`, `glob`, `exclude_glob`, `lang`, `regex`, `ignore_case`, `max_matches`, `limit`, `all_pages`, `cursor`, `root`, `max_tokens`.
- `code_outline`: `path`, `paths`, `ref`, `start_line`, `kind`, `min_lines`, `cursor`, `root`, `max_tokens`.
- `code_check`: `scope` (`all`|`changed`|`committed`|`staged`|`dirty`; `changed`/`committed`/`staged` require a Git repository), `base`, `paths`, `cursor`, `root`, `max_tokens`. Runs built-in `blood-static`, `python-tokens` (`.py` and `.pyi` token/bracket/string/indent check, including `TabError` for mixed tabs/spaces and bare CR line counting, not full Python grammar; rejects unknown or non-ASCII-compatible PEP 263 encodings such as `utf-16*`/`utf-32*`/`ucs-2`/`ucs-4` and non-`utf-8`/`utf_8`/`utf-8-sig` coding cookies paired with a UTF-8 BOM as `invalid_encoding` even on pure-ASCII files), `json-syntax`, and `git-diff-check`; oversized (`>2 MiB`) or unreadable files are reported in `coverage.omitted` + `partial_reason` and never counted as `scanned`.
- `git_inspect`: 13 actions including `summary`, `show-stat`, `diff-check` and filtered/snapshot-paginated `worktrees` (`branch`, `path_filter`, `locked`, `prunable`, `cursor`).

Requests run through a fair bounded scheduler (`queue.blood`) with reserved short-read slots (`code_read`, `code_outline`), in-flight duplicate-read coalescing, and structured `retry_after_ms` diagnostics on overload. Every argument is strictly validated against the schema with zero silent option drops.

```json
{"jsonrpc":"2.0","id":1,"method":"tools/call","params":{"name":"code_read","arguments":{"path":"src/main.blood","end_line":3}}}
{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"code_read","arguments":{"slices":[{"path":"src/util.blood","symbol":"dir"},{"path":"README.md","section":"Build"}]}}}
```

Tool arguments must match the advertised schema. Unknown or duplicate keys, wrong JSON types and malformed slice objects return a `bad_args: ` tool error that names the problem. Integer arguments must be positive. The context counts may be 0.

With `BCODE_OFF=1`, `torture-check` exits 78 and reports that the checks did not run. Other CLI commands exit successfully without reading the repository and give `{"disabled":true}` in JSON mode. MCP advertises zero tools and returns a disabled tool error for direct calls. No alternate interpreter starts.

## Verify

```sh
blood check
blood lint
blood test
blood build --release -o ./bcode
./bcode torture-check --all
bsynth scan --repo . --json
```

`make verify` also checks that the disabled executable exits 78. Require zero lint findings, all unit tests, 74/74 torture checks, `0` `blint check --repo . --pack blood` findings, `0` `blint check --repo . --pack docs` findings and zero `bsynth` hazards. The torture suite covers security, fencing, symlink races, regex ceilings, 1,500-file cursor walks, `files_only` zero-drop on oversized lines, universal `V14` `bcur_v1_...` cursor pagination with zero path leaks and `ScopeMismatch`/`StaleTree` rejection, `--total first`/`--no-total`/`--all-pages`, multi-literal single-pass search with grouped context and `--changed-only`, unified Blood/Python-shebang/Vitest symbol resolution and batched outlines, Markdown section indexes and multi-section/`--around-line`/`--lines` reads, repo-relative `--glob` (`L08`), `F33` seeded `pack` (`--route`, `--symbol`, `--must-include`, `--reserve-tests-pct`, `--reserve-docs-pct`), declared-dependency `deps-search`, `V06` live-hash-fresh `callers`, exact extensionless/dotted paths, full-file SHA-256 receipts, `mcp --probe`, snapshot-checked `git worktrees` with stale-page errors, `summary`/`show-stat`/`diff-check`, native `code_check`, strict MCP unknown-option and `mode: "ast"` rejection, `F25` concurrent short-read fairness, duplicate-read coalescing and `retry_after_ms` overload diagnostics, and cold/warm latency + MCP schema parity. The discovery response must fit within `DISCOVERY_LIMIT` (`6500` bytes including newline). Fixtures construct Git objects and the index in process.

[MIT license](LICENSE)

## Release measurements

Version 2.5.5 on Blood 0.0.26 against 2.6.0 on Blood 0.0.28, macOS arm64 with 10 cores, process start included (about 2.4 ms). Medians of 21 runs on `btest` (106 files, 4 MB) and 11 runs on `bpython` (4,173 files, 71 MB), with JSON output.

| Request | btest (ms) | bpython (ms) |
| --- | ---: | ---: |
| Literal without a match | 5.11 → 4.81 | 104.6 → 92.8 |
| Literal with many matches | 7.73 → 5.30 | 113.3 → 99.5 |
| Literal, `-i` | 5.87 → 4.98 | 110.5 → 94.8 |
| Regex that holds a literal | 8.03 → 4.91 | 148.9 → 93.4 |
| The same with `-i` | 8.51 → 5.00 | 158.5 → 101.4 |
| Regex without a literal | 8.90 → 7.73 | 154.1 → 115.8 |
| Search in one folder | 2.82 → 2.67 | 20.4 → 10.2 |
| Glob `**/*` | 2.97 → 2.92 | 16.0 → 13.0 |
| Glob with classes and alternatives | 2.82 → 2.63 | 13.7 → 7.3 |
| Pack | 22.07 → 9.31 | 192.3 → 111.8 |

What is left of a full search is mostly the kernel time of the pinned reader, which looks up each folder on the way to a file.

Version 2.0.0 against 2.5.0: search 32 JavaScript files for a literal on line 12,001 of each file, with JSON output. Both builds used Blood 0.0.26. Each cell gives the median of seven runs from 2.0.0 to 2.5.0. Wall time includes process launch and the timing utility. Peak RSS comes from `/usr/bin/time -l` on macOS and GNU time on Linux.

| Host | Wall time (ms) | Peak RSS (KiB) |
| --- | ---: | ---: |
| macOS arm64 | 20.601 → 14.446 | 5840 → 4208 |
| Linux x86_64 | 25.861 → 15.820 | 6272 → 4864 |

Blood allocation profiling reported 394.5K allocations before and 10.4K after. Timings depend on host load.
