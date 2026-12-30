# bcode v2.6.0

## Quick start for agents

Start with `bcode tree` for a map and `bcode search main --repo . --json` for code. Use `bcode --version` to check the installed build, and `bcode tree --help` or `bcode search --help` for syntax. In managed repositories follow the local runner and approval rules. In other repositories, run the CLI directly. A missing command exits 2.

Exit 0 means success, 1 means a failed torture check, 2 means invalid input or a repository error, and 3 means I/O failure. With `BCODE_OFF=1`, ordinary reads return a disabled result and torture checks exit 78.

Search and pack look at up to 256 files in parallel, in the checkout and in a commit, and collect the results in path order. The walk lists the folders of one level in parallel and starts in the requested paths. Glob checks regular files for hard links itself. Search and pack leave that to the pinned reader. Historical scans resolve one tree and use its own ignore rules. Search counts past the display limit. If regex work exceeds the budget, all matches are discarded and an error is reported (CLI exit 2, MCP `isError: true`).

Read several things in one call. A line flag, `--symbol` or `--section` belongs to the path before it:

```sh
bcode read src/app.ts --symbol App.render README.md --section Build docs/api.md --end 40
bcode dependency zod --symbol ZodString
bcode glob --stats
bcode git worktrees --json
```

`tree` maps the checkout: folders with file counts, files with line counts, and a token estimate (text bytes / 4). It honors `.gitignore` and the fence. Ignored folders and heavy ones such as `node_modules` fold into one line. Links, secret names and `.git` stay hidden, also with `--all`. Limits keep the shallow levels first, and a cut list ends with `truncated: true` and a hint.

`search` accepts the common ripgrep flags: `-i`, `-l`, `-F`, `-n`, `-g`, `-C N`, `-B N` and `-A N`. Literal is the default, so `-F` changes nothing and conflicts with `--regex`. `-n` is accepted because line numbers are always shown. The older `search PATTERN -n N` still sets the match limit. Context is 0 to 20 lines, and `-A` or `-B` wins over `-C`. A match that does not fit with its context is shown without it and `truncated` is set. `search -l`, also `--files-only` (MCP `files_only`), returns one path per matching file. Search JSON reports `count` shown, `total` found and `truncated`. Skipping oversized files or invalid UTF-8 sets `total_is_partial` to true and adds `skipped_files`. Detected NUL binaries and fenced names do not count. Long lines show a UTF-8 window around the first hit.

Use `search -e '-> u64'` or `search -- --json` for patterns that start with a dash. `search -il -C2 -m 3 word src/ lib/a.ts --glob='*.ts'` stays in two paths. `--path PATH` does the same and also works on pack and glob. MCP `code_search`, `code_pack` and `code_glob` take `paths`, an array. A file has to lie in one of the paths and to match the globs. `src` never covers `srcx`. The repository root (for example, `.` or `./`) selects the whole checkout. Every path still gets checked. A missing, outside or fenced path fails the request (CLI exit 2, MCP `isError: true`). A path that `.gitignore` hides is searched when you name it. `-m` sets the global match limit. Empty text searches leave stdout empty and report the file count or unmatched glob on stderr. Usage errors give one usage line.

A cut search or glob has more pages. JSON reports `returned` (the same as `count`), `total`, `truncated` and `next_cursor`. Repeat the request with `--cursor TOKEN` (MCP `cursor`) until `next_cursor` is null. See [Pages](#pages).

Repeat `-g` or `--glob` on search, tree, glob or pack. `/src/**`, `./src/**` and `src/` select the root folder. `!vendor` excludes that name at any depth and all files under it. A file must match any one include and no `!` exclusion. With only exclusions, start with all eligible files. The positional glob counts too. MCP `code_search`, `code_tree` and `code_glob` accept `glob` as a string or a nonempty array of strings.

Read and outline accept `./` and absolute paths inside the root. Both check links and report missing files. A text read past EOF reports the line count. Outline skips symbols ending before `--start N` (MCP `start_line`). Continue a cut page at `next_start_line`. Starting on a declaration skips its enclosing class. Unsupported extensions get a note. Shell outlines handle path globs and parameter expansion.

MCP treats optional null fields as absent. `code_tree` accepts calls without `arguments`. The `git_inspect` schema and usage error list all ten actions. Oversized Git JSON uses `format: "text"` and a bounded text rendering in `content`, with `truncated: true` and applicable status and withholding fields.

Repeated flags other than globs and paths, `base` beside `ref`, and ambiguous Git revision inputs are usage errors. In MCP these return `bad_args: ` and a message that names the argument and lists the allowed ones. Working file reads can return fixed, path-free refusals. Other failures return only their code. Use `args` with two revisions for Git comparisons. `outline` adds bounded declaration signatures. Pack weighs a matching declaration or filename word by how rare the task word is, so a helper named after a common word cannot outrank the named module. Test files rank lower.

Map a checkout, read files, search a checkout or commit, outline symbols and assemble a small context pack. The CLI and JSON-RPC server share the same implementation. The runtime and tests use Blood 0.0.28 throughout, with 0% Python and no Git subprocesses.

## Local telemetry

The CLI uses [btelemetry 0.2.0](https://github.com/vilmerfrost/btelemetry/tree/ad4e056526c23d89d77528fbc64b3ecd3861dc85).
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

Install Blood 0.0.28 and a C11 compiler. `package.blood` and `package.lock` pin [`bgit`](https://github.com/vilmerfrost/bgit) (`e165916aecd2bc7e023e61f48f5f597961b68db8`) and its transitive [`bsafe`](https://github.com/vilmerfrost/bsafe) (`839f35092bdcdc82355c5e0a6dfef49075e0d879`) dependency directly from GitHub. `bsafe` gets the `.Fs` capability only. `bgit` gets `.Fs` and `.Scheduler`, for its parallel status:

```sh
blood build --release -o ./bcode
./bcode --help
```

## CLI

```sh
./bcode tree --repo .
./bcode tree --repo . src --depth 2 --glob '*.blood' --json
./bcode read --repo . src/main.blood --start 1 --end 12 --json
./bcode read --repo . src/main.blood --slices 1..3,15..18 --ref HEAD
./bcode read --repo . src/util.blood --symbol dir README.md --section 'Policy and cache' --json
./bcode search --repo . 'fn main' --glob '*.blood' --max-matches 10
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

`read` and MCP `code_read` preserve line endings and stop at the last complete line that fits the byte budget. For a truncated range, resume with `--start` or `start_line` set to the last `slices` entry’s `end_line` plus one. Concatenate the JSON `content` strings directly. Text mode puts a truncation notice on its own line. A complete final line keeps its original ending, even when it has no newline.

If the first requested line alone exceeds the budget, the result contains the longest UTF-8 prefix that fits. JSON reports `truncated: true` and `slices: []` because no line is complete. Retry the same line with a larger budget. A budget smaller than the first character yields an empty prefix.

`read PATH --symbol NAME` reads one declaration, found with the outline of the file. The full name wins, then `Parent.name`, then the last part of a dotted name such as `add` for `Rows.add`. Names keep their case. When several declarations share the name, `slices` lists all of them, up to 16, and `matches` counts them. `read PATH --section HEADING` reads a Markdown section from its `#` heading to the next heading of the same or a higher level. Give the title in any case, the title with its `#` marks to fix the level, or the GitHub anchor, where `build-1` is the second `Build`. Headings underlined with `===` or `---` are not found. A name that is not there exits 2 and lists similar ones.

Several paths make a batch, up to 64 targets and 64 MiB. JSON has `files` in the order of the request, each in the form of a single read, then `count`, `errors`, `tokens` and `truncated`. A target that fails has `error` and `message` in its place, the others are still read, and the CLI exits 2. Small targets get their full text, and large ones share the rest of the budget evenly. Text output starts each target with `==> path:1..20 <==`. A single path keeps the older answer.

`dependency PACKAGE --symbol NAME` finds a declaration in an installed package and prints it. It looks for the package in `package.lock` (the Blood package store, by content hash), `node_modules` and the `site-packages` of `.venv` or `venv`. Python names may be the ones to install or to import. JSON `matches` have `ecosystem`, `version`, `origin`, `path` in the package, lines, `signature` and `content`. Files of tests and examples come last. The package folder is the root of its own policy: the fence and the pinned reader apply, links that leave the package are not followed, and nested `node_modules` are other packages. Files with a second hard link are refused here too. Some installers create them, and `skipped_files` counts them. Only declarations are found. A CommonJS `exports.name = ...` is an assignment.

`glob --stats` (MCP `stats`) counts files and bytes and lists the ten most frequent extensions in place of the paths. `other` sums up the rest. Without a pattern the CLI counts every visible file.

### Pages

`search` and `glob` return one page. `--max-tokens` limits both, and `--max-matches` limits search. When rows are left, JSON has a `next_cursor` and text output ends with `Next page: --cursor TOKEN`. Send the same request again with `--cursor TOKEN`, or `cursor` in MCP. The last page has `next_cursor: null`. `truncated` can be true there too, when a long line was shortened, so follow `next_cursor` and not `truncated`.

The pages together hold each row once, in path and line order. `total` counts all rows on every page, and `returned` those on this page. To know the total, search reads every file again for each page, so a large page costs less than many small ones.

A cursor is opaque. It names the last row, so files that come or go between two pages neither repeat nor hide other files. Edits inside a file that is half shown can shift its lines. A cursor belongs to one root, pattern, set of globs and paths, `--regex`, `-i`, `-l` and commit. The limit, budget, context and output format may change. With `--ref`, a branch that moved ends the pages with an error. Name the commit to avoid that.

A damaged cursor, or one from another request, exits 2 (MCP `isError: true`) with a fixed message that repeats nothing from the cursor. The cursor holds checksums and no signature. The fence does not depend on it: the path in a cursor is only compared with names that passed the fence, and is never opened. A budget too small for one row is an error as well. `--stats` has no pages.

`tree [PATH]` lists 4 levels and 200 entries by default. Change them with `--depth N` and `--max-entries N`. The heading gives files, folders and estimated tokens for everything below `PATH`, also past the listed levels. Binary files, and files over 2 MiB, show a size in place of lines. Folders that stand folded are not walked and not counted. `--all` walks them and lists ignored files. JSON has `entries` with `path`, `kind`, and `files` or `lines` and `bytes`, then `count`, `total`, `files`, `dirs`, `collapsed`, `estimated_tokens` and `truncated`. `lines` is null for a file whose lines were not counted.

With context, text output follows ripgrep: `path:12:text` is a match, `path-11-text` is a line near it and `--` marks a gap. JSON rows gain `context_before` and `context_after`, arrays of `line` and `text`. Case folding follows Unicode. With `-i`, a pattern has at most 512 bytes.

Search returns matching lines, up to 100 by default. Globs without a slash match basenames at any depth. Search, glob and pack honor nested `.gitignore` rules including negation. Historical scans use the commit's own ignore files. The native regex matcher uses DFA or PikeVM execution and a bounded compiler. Patterns are limited to 512 bytes. The scan budget is 4,294,967,296 units. A flat DFA costs one unit per line byte plus one per line. Other paths, including PikeVM, multiply that cost by the pattern length in bytes plus one. The compiler can also refuse excessive expressions.

When every match of a pattern must hold some literal text, as `shard` in `fn [a-z_]+shard\(`, search looks for that text first and runs the regex only on lines with it. Other lines cost nothing from the budget. An alternation at the top level, an inline flag or an escape that proves no text turns this off. With `-i` the text is split at `k`, `s` and characters outside ASCII, because `K` (Kelvin) and `ſ` fold to ASCII letters. The matches are the same with and without it.

Outlines cover Blood, Python, TypeScript, JavaScript, Vue, Shell, C headers and source, SQL and Bicep. Python outlines include classes, functions and async functions under conditional branches, exception handlers and context managers. They skip function-local declarations. A Blood declaration reaches to its last line, also when `needs`, `fails` or the body stand on lines of their own, and a raw string counts as one declaration. These are lexical outlines. Complex macros and unusual multiline declarations can be missed.

Pack ranks substring frequencies with BM25 length normalization and boosts paths changed in the last four commits or the working tree. An exact phrase, a matching declaration or a whole filename word raises the file score. Rare task words and compound identifiers count more. Test files are scaled down. Matching symbol names take priority when selecting a slice. Other matches use nearby lines. Without Git history, text ranking still works.

`--max-tokens` lowers the policy ceiling. Pack also accepts `--budget`. A token is charged for each UTF-8 byte of content, a conservative upper bound for byte-based tokenizers. For result lists, the charge includes serialized rows and separators. JSON metadata and the MCP envelope are outside the budget. A clipped Git response contains a text prefix. Use `--json` for explicit truncation flags.

| Git action | Arguments |
| --- | --- |
| `status` | Optional paths after `--` |
| `log` | `[-n N] [REV or BASE..TIP] [-- PATH ...]` |
| `refs` | Optional prefix such as `refs/heads` |
| `show` | Commit or `REV:PATH` |
| `diff`, `diff-stat`, `changed-files` | Checkout, `--cached`, one revision, two revisions, `A..B` or `A...B`, then optional paths after `--` |
| `merge-base` | Two revisions |
| `merge-tree` | Optional base followed by two revisions. Merges stay in memory. |
| `worktrees` | None. Each checkout with path, HEAD, branch or detached, and bare, main, current, locked and prunable. |

Git operations need a checkout with its own `.git` directory or a linked worktree. The `.git` file of a worktree is followed only when the repository it names also names that worktree, and that repository may lie outside the allowed roots. Submodules, bare repositories and unconfirmed Git pointers are refused. `worktrees` lists the absolute paths of all checkouts that share the repository, also outside the root, and opens none of them. Fenced paths, for example a tracked `secrets.toml`, are omitted from status and change lists and do not stop the request. JSON responses for `status`, `show` and `diff` report a top-level integer `withheld_count`, even when clipped. Status computes `clean` before filtering. A fenced change can therefore give `clean: false` with zero visible entries. The fence protects file paths. It cannot remove sensitive content from an otherwise allowed file or a commit message.

## Policy and cache

Set `--config FILE` or place an optional `bcode.toml` in the repository root. The CLI loads it on each invocation. Restart MCP to load changes. This example uses the supported flat TOML subset with one setting per line, double-quoted string arrays, positive integers, booleans and comments.

```toml
allowed_roots = ["."]
extra_deny_globs = ["*.private", "restricted/**"]
max_tokens = 8192
cache = false
```

Roots are exact canonical repository directories. Relative entries resolve against the startup repository, which must itself be allowed. Without an explicit list, MCP stays in its startup root. An automatically loaded `bcode.toml` cannot grant access outside that root. Entries that resolve outside it are ignored, including symlinks. Only `--config FILE` can authorize external roots. Use it with a trusted file. Invalid policy fails closed. The default ceiling is 8192 and the maximum is 1000000. `budget` is an alias for `max_tokens`.

Working files pass through `bsafe.pinned.read_file_safe`. Historical reads use `bgit.Repo.show_file` or `bgit.Repo.file_in` with the same bsafe policy. Absolute paths outside the root, lexical parent traversal, files with a second hard link, Git metadata, `.blood`, the policy filename and bsafe secret names are refused. Additional deny globs only tighten these rules. `dependency` also reads in the Blood package store (`BLOOD_PKG_CACHE`, or `~/.cache/blood/v1/pkgs`), and only in the folder that `package.lock` names by hash.

A symbolic link is read when the file it leads to lies in the root and passes the fence and the deny globs. Every name on the way is checked before it is followed. The pinned reader then opens the real file and never the link, so a link that changes meanwhile cannot redirect the read. `read` JSON adds the real file as `resolved_path`, and `outline` prints it as `path`. Search paths follow the same rule and print the real names. Scans, tree and glob list no links.

For working files, read and outline in the CLI and MCP distinguish a missing file, an outside path or parent traversal, and a symlink that leads out of the root to a verified public target. A fenced name, a denied link target or an uncertain link gives the same generic refusal regardless of whether a secret exists. No message names the target. CLI refusals exit 2 with the message on stderr. With `--json`, stdout carries `"error":"refused"` and a `message` for these cases.

For a file outside the root, use its real directory as `--repo` and read its relative name. In MCP, select the authorized directory with `root`. Adding a directory to `allowed_roots` never enables reading through a link that leaves the root.

With `cache = true`, parsed symbol tables are shared under `bcode-v2` in the XDG cache directory or temporary directory. Entries use a language and content digest, mode 0600 and atomic publication in a 0700 directory. They are not flushed to the disk, because a parse gives them again. Each entry starts with a digest of its content, so one that a power loss damaged counts as a miss. A cache miss or unavailable storage falls back to in-memory parsing. The source is always checked first. Delete the cache directory to reclaim space.

## MCP

```sh
./bcode mcp --repo .
```

Send one JSON-RPC 2.0 object per line on stdin, up to 1 MiB. Responses go to stdout. Discovery exposes `code_read`, `code_search`, `code_glob`, `code_outline`, `code_pack`, `git_inspect`, `code_tree` and `code_dependency`. Search takes `ignore_case`, `context`, `before_context` and `after_context`. Search and glob take `cursor`. Tree takes `path`, `depth`, `max_entries`, `glob` and `all`, all optional. Supply an optional `root` and use snake_case options. Read takes `symbol`, `section`, or `slices`: a range string or an array of objects with `start_line` and `end_line`. An object can also hold its own `path`, `symbol` or `section`. That makes a batch, and an object without a `path` uses the one of the call. Dependency takes `package` and `symbol`. Git accepts `action`, `args` and `paths`. Tool results contain JSON in a text content block. A batch with failed targets is no tool error: check `errors`.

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

`make verify` also checks that the disabled executable exits 78. Require zero lint findings, all tests, 51/51 torture checks and zero hazards. The native checks cover parent swaps, traversal, case variants, Git pointers, corrupt input, live moves, deep trees, secret suffixes, policy parity, escaping object stores, hostile regexes, a late match after 9 MiB, explicit exhaustion, repeated globs, twelve parallel readers, deleted historical files, MCP discovery and refusal, fenced changes, root grants, argument validation, clipped slices, byte-for-byte read continuation, oversized UTF-8 lines, disabled checks, conditional Python declarations, tree folding and limits, search context at every budget, case folding, usage errors that name the flag, linked worktrees, reads past the scan limit, and deep tree parity, secret fencing, ordered scan windows, historical ignore rules, shell expansions, directory globs, partial totals, outline continuation, Git text fallback and MCP defaults, links inside the root beside links to other places and to eleven kinds of secrets, a link that flips to a secret during reads, scoped paths, batch reads at small budgets, dependency lookups with links out of the package, locked and lost worktrees, the same matches with and without the literal prefilter, 1500 files page by page in CLI and MCP, pages within one file, cursors with any one character changed, and pages of a commit. The discovery response must fit in 2940 bytes including the newline (2931 bytes of JSON plus one newline, 2932 bytes total). Fixtures construct Git objects and the index in process.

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
