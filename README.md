# bcode v2.5.5

## Quick start for agents

Start with `bcode tree` for a map and `bcode search main --repo . --json` for code. Use `bcode --version` to check the installed build, and `bcode tree --help` or `bcode search --help` for syntax. In managed repositories follow the local runner and approval rules. In other repositories, run the CLI directly. A missing command exits 2.

Exit 0 means success, 1 means a failed torture check, 2 means invalid input or a repository error, and 3 means I/O failure. With `BCODE_OFF=1`, ordinary reads return a disabled result and torture checks exit 78.

Checkout search and pack read up to 256 pinned files in parallel and process them in path order. Glob uses the same fast fence and checks regular files for hard links. Historical scans resolve one tree and use its own ignore rules. Search borrows one line at a time and counts past the display limit. If regex work exceeds the budget, discard all matches and report an error (CLI exit 2, MCP `isError: true`).

`tree` maps the checkout: folders with file counts, files with line counts, and a token estimate (text bytes / 4). It honors `.gitignore` and the fence. Ignored folders and heavy ones such as `node_modules` fold into one line. Links, secret names and `.git` stay hidden, also with `--all`. Limits keep the shallow levels first, and a cut list ends with `truncated: true` and a hint.

`search` accepts the common ripgrep flags: `-i`, `-l`, `-F`, `-n`, `-g`, `-C N`, `-B N` and `-A N`. Literal is the default, so `-F` changes nothing and conflicts with `--regex`. `-n` is accepted because line numbers are always shown. The older `search PATTERN -n N` still sets the match limit. Context is 0 to 20 lines, and `-A` or `-B` wins over `-C`. A match that does not fit with its context is shown without it and `truncated` is set. `search -l`, also `--files-only` (MCP `files_only`), returns one path per matching file. Search JSON reports `count` shown, `total` found and `truncated`. Skipping oversized files or invalid UTF-8 sets `total_is_partial` to true and adds `skipped_files`. Detected NUL binaries and fenced names do not count. Long lines show a UTF-8 window around the first hit.

Use `search -e '-> u64'` or `search -- --json` for patterns that start with a dash. `search -il -C2 -m 3 word src/ --glob='*.ts'` restricts the glob to one path. `-m` sets the global match limit. Empty text searches leave stdout empty and report the file count or unmatched glob on stderr. Usage errors give one usage line.

Repeat `-g` or `--glob` on search, tree, glob or pack. `/src/**`, `./src/**` and `src/` select the root folder. `!vendor` excludes that name at any depth and all files under it. A file must match any one include and no `!` exclusion. With only exclusions, start with all eligible files. The positional glob counts too. MCP `code_search`, `code_tree` and `code_glob` accept `glob` as a string or a nonempty array of strings.

Read and outline accept `./` and absolute paths inside the root. Both check links and report missing files. A text read past EOF reports the line count. Outline skips symbols ending before `--start N` (MCP `start_line`). Continue a cut page at `next_start_line`. Starting on a declaration skips its enclosing class. Unsupported extensions get a note. Shell outlines handle path globs and parameter expansion.

MCP treats optional null fields as absent. `code_tree` accepts calls without `arguments`. The `git_inspect` schema and usage error list all nine actions. Oversized Git JSON uses `format: "text"` and a bounded text rendering in `content`, with `truncated: true` and applicable status and withholding fields.

Multiple search paths, other repeated flags, `base` beside `ref`, and ambiguous Git revision inputs are usage errors. In MCP these return `bad_args: ` and a message that names the argument and lists the allowed ones. Working file reads can return fixed, path-free refusals. Other failures return only their code. Use `args` with two revisions for Git comparisons. `outline` adds bounded declaration signatures. Pack weighs a matching declaration or filename word by how rare the task word is, so a helper named after a common word cannot outrank the named module. Test files rank lower.

Map a checkout, read files, search a checkout or commit, outline symbols and assemble a small context pack. The CLI and JSON-RPC server share the same implementation. The runtime and tests use Blood 0.0.26 throughout, with 0% Python and no Git subprocesses.

## Local telemetry

The CLI uses [btelemetry 0.1.0](https://github.com/vilmerfrost/btelemetry/tree/eadbecc12be38da4d1345de07addf2e2ac8194b0).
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

Install Blood 0.0.26 and a C11 compiler. `package.blood` and `package.lock` pin [`bgit`](https://github.com/vilmerfrost/bgit) (`d68aa356c6dd15878ef615f0445c8527837a307b`) and its transitive [`bsafe`](https://github.com/vilmerfrost/bsafe) (`bd21c96f58007b7b8d8dda26775241bd849f531b`) dependency directly from GitHub, with only `.Fs` capability granted:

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
./bcode search --repo . 'fn main' --glob '*.blood' --max-matches 10
./bcode search --repo . -i -C 2 'todo' -g '*.vue' -g '*.ts' -g '!*.spec.ts'
./bcode search --repo . 'fn [a-z_]+' --regex --ref HEAD --json
./bcode glob --repo . 'src/**/*.blood'
./bcode outline --repo . src/main.blood --ref HEAD --start 100 --json
./bcode pack --repo . --task 'pinned file reader' --budget 1200 --json
./bcode git --repo . status --json
./bcode git --repo . show HEAD:src/main.blood
./bcode git --repo . diff HEAD -- src/main.blood
```

The repository defaults to the current directory. Paths are relative to its root unless read or outline receives an in-root absolute path. Reads use inclusive, one-based lines and accept up to 64 comma-separated ranges. `read` accepts files up to 32 MiB, so a slice of a long log or list works. The output stays within the token ceiling. Search, pack and outline take files up to 2 MiB. Invalid UTF-8 and NUL bytes are refused for text operations. A scan skips files that it cannot read or that are too large.

`read` and MCP `code_read` preserve line endings and stop at the last complete line that fits the byte budget. For a truncated range, resume with `--start` or `start_line` set to the last `slices` entry’s `end_line` plus one. Concatenate the JSON `content` strings directly. Text mode puts a truncation notice on its own line. A complete final line keeps its original ending, even when it has no newline.

If the first requested line alone exceeds the budget, the result contains the longest UTF-8 prefix that fits. JSON reports `truncated: true` and `slices: []` because no line is complete. Retry the same line with a larger budget. A budget smaller than the first character yields an empty prefix.

`tree [PATH]` lists 4 levels and 200 entries by default. Change them with `--depth N` and `--max-entries N`. The heading gives files, folders and estimated tokens for everything below `PATH`, also past the listed levels. Binary files, and files over 2 MiB, show a size in place of lines. Folders that stand folded are not walked and not counted. `--all` walks them and lists ignored files. JSON has `entries` with `path`, `kind`, and `files` or `lines` and `bytes`, then `count`, `total`, `files`, `dirs`, `collapsed`, `estimated_tokens` and `truncated`. `lines` is null for a file whose lines were not counted.

With context, text output follows ripgrep: `path:12:text` is a match, `path-11-text` is a line near it and `--` marks a gap. JSON rows gain `context_before` and `context_after`, arrays of `line` and `text`. Case folding follows Unicode. With `-i`, a pattern has at most 512 bytes.

Search returns matching lines, up to 100 by default. Globs without a slash match basenames at any depth. Search, glob and pack honor nested `.gitignore` rules including negation. Historical scans use the commit's own ignore files. The native regex matcher uses DFA or PikeVM execution and a bounded compiler. Patterns are limited to 512 bytes. The scan budget is 4,294,967,296 units. A flat DFA costs one unit per line byte plus one per line. Other paths, including PikeVM, multiply that cost by the pattern length in bytes plus one. The compiler can also refuse excessive expressions.

Outlines cover Blood, Python, TypeScript, JavaScript, Vue, Shell, C headers and source, SQL and Bicep. Python outlines include classes, functions and async functions under conditional branches, exception handlers and context managers. They skip function-local declarations. These are lexical outlines. Complex macros and unusual multiline declarations can be missed.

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

Git operations need a checkout with its own `.git` directory or a linked worktree. The `.git` file of a worktree is followed only when the repository it names also names that worktree, and that repository may lie outside the allowed roots. Submodules, bare repositories and unconfirmed Git pointers are refused. Fenced paths, for example a tracked `secrets.toml`, are omitted from status and change lists and do not stop the request. JSON responses for `status`, `show` and `diff` report a top-level integer `withheld_count`, even when clipped. Status computes `clean` before filtering. A fenced change can therefore give `clean: false` with zero visible entries. The fence protects file paths. It cannot remove sensitive content from an otherwise allowed file or a commit message.

## Policy and cache

Set `--config FILE` or place an optional `bcode.toml` in the repository root. The CLI loads it on each invocation. Restart MCP to load changes. This example uses the supported flat TOML subset with one setting per line, double-quoted string arrays, positive integers, booleans and comments.

```toml
allowed_roots = ["."]
extra_deny_globs = ["*.private", "restricted/**"]
max_tokens = 8192
cache = false
```

Roots are exact canonical repository directories. Relative entries resolve against the startup repository, which must itself be allowed. Without an explicit list, MCP stays in its startup root. An automatically loaded `bcode.toml` cannot grant access outside that root. Entries that resolve outside it are ignored, including symlinks. Only `--config FILE` can authorize external roots. Use it with a trusted file. Invalid policy fails closed. The default ceiling is 8192 and the maximum is 1000000. `budget` is an alias for `max_tokens`.

Working files pass through `bsafe.pinned.read_file_safe`. Historical reads use `bgit.Repo.show_file` or `bgit.Repo.file_in` with the same bsafe policy. Absolute paths outside the root, lexical parent traversal, linked files, Git metadata, `.blood`, the policy filename and bsafe secret names are refused. Additional deny globs only tighten these rules.

For working files, read and outline in the CLI and MCP distinguish a missing file, an outside path or parent traversal, and a symlink with a verified public target. A fenced name, a denied link target or an uncertain link gives the same generic refusal regardless of whether a secret exists. No message names the target. CLI refusals exit 2 with the message on stderr. With `--json`, stdout carries `"error":"refused"` and a `message` for these cases.

Use the real file's directory as `--repo` and read its relative name. In MCP, select the authorized directory with `root`. Adding a directory to `allowed_roots` never enables reading through a link.

With `cache = true`, parsed symbol tables are shared under `bcode-v2` in the XDG cache directory or temporary directory. Entries use a language and content digest, mode 0600 and atomic publication in a 0700 directory. A cache miss or unavailable storage falls back to in-memory parsing. The source is always checked first. Delete the cache directory to reclaim space.

## MCP

```sh
./bcode mcp --repo .
```

Send one JSON-RPC 2.0 object per line on stdin, up to 1 MiB. Responses go to stdout. Discovery exposes `code_read`, `code_search`, `code_glob`, `code_outline`, `code_pack`, `git_inspect` and `code_tree`. Search takes `ignore_case`, `context`, `before_context` and `after_context`. Tree takes `path`, `depth`, `max_entries`, `glob` and `all`, all optional. Supply an optional `root` and use snake_case options. Read accepts either a range string or an array of objects with `start_line` and `end_line`. Git accepts `action`, `args` and `paths`. Tool results contain JSON in a text content block.

```json
{"jsonrpc":"2.0","id":1,"method":"tools/call","params":{"name":"code_read","arguments":{"path":"src/main.blood","end_line":3}}}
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

`make verify` also checks that the disabled executable exits 78. Require zero lint findings, all tests, 38/38 torture checks and zero hazards. The native checks cover parent swaps, traversal, case variants, Git pointers, corrupt input, live moves, deep trees, secret suffixes, policy parity, escaping object stores, hostile regexes, a late match after 9 MiB, explicit exhaustion, repeated globs, twelve parallel readers, deleted historical files, MCP discovery and refusal, fenced changes, root grants, argument validation, clipped slices, byte-for-byte read continuation, oversized UTF-8 lines, disabled checks, conditional Python declarations, tree folding and limits, search context at every budget, case folding, usage errors that name the flag, linked worktrees, reads past the scan limit, and deep tree parity, secret fencing, ordered scan windows, historical ignore rules, shell expansions, directory globs, partial totals, outline continuation, Git text fallback and MCP defaults. The discovery response must fit in 2400 bytes including the newline (2389 bytes of JSON plus one newline, 2390 bytes total). Fixtures construct Git objects and the index in process.

[MIT license](LICENSE)

## Release measurements

Search 32 JavaScript files for a literal on line 12,001 of each file, with JSON output. Both builds used Blood 0.0.26. Each cell gives the median of seven runs from 2.0.0 to 2.5.0. Wall time includes process launch and the timing utility. Peak RSS comes from `/usr/bin/time -l` on macOS and GNU time on Linux.

| Host | Wall time (ms) | Peak RSS (KiB) |
| --- | ---: | ---: |
| macOS arm64 | 20.601 → 14.446 | 5840 → 4208 |
| Linux x86_64 | 25.861 → 15.820 | 6272 → 4864 |

Blood allocation profiling reported 394.5K allocations before and 10.4K after. Timings depend on host load.
