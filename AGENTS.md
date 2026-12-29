# bcode engineering rules v2.5.5

Build with Blood 0.0.26. Check `bcode --version`, `bcode search --help`, `bcode tree --help`, `bcode tree` and `bcode search main --repo . --json` when changing the CLI. Keep usage hints on stderr and machine output on stdout.

Checkout search and pack read up to 256 pinned files in parallel and process them in path order. Glob uses the same fast fence and checks regular files for hard links. Historical scans resolve one tree and use its own ignore rules. Search borrows one line at a time and counts past the display limit. If regex work exceeds the budget, discard all matches and report an error (CLI exit 2, MCP `isError: true`).

`tree` maps the checkout: folders with file counts, files with line counts, and a token estimate (text bytes / 4). It honors `.gitignore` and the fence. Ignored folders and heavy ones such as `node_modules` fold into one line. Links, secret names and `.git` stay hidden, also with `--all`. Limits keep the shallow levels first, and a cut list ends with `truncated: true` and a hint.

`search` accepts the common ripgrep flags: `-i`, `-l`, `-F`, `-n`, `-g`, `-C N`, `-B N` and `-A N`. Literal is the default, so `-F` changes nothing and conflicts with `--regex`. `-n` is accepted because line numbers are always shown. The older `search PATTERN -n N` still sets the match limit. Context is 0 to 20 lines, and `-A` or `-B` wins over `-C`. A match that does not fit with its context is shown without it and `truncated` is set. `search -l`, also `--files-only` (MCP `files_only`), returns one path per matching file. Search JSON reports `count` shown, `total` found and `truncated`. Skipping oversized files or invalid UTF-8 sets `total_is_partial` to true and adds `skipped_files`. Detected NUL binaries and fenced names do not count. Long lines show a UTF-8 window around the first hit.

Use `search -e '-> u64'` or `search -- --json` for patterns that start with a dash. `search -il -C2 -m 3 word src/ --glob='*.ts'` restricts the glob to one path. `-m` sets the global match limit. Empty text searches leave stdout empty and report the file count or unmatched glob on stderr. Usage errors give one usage line.

Repeat `-g` or `--glob` on search, tree, glob or pack. `/src/**`, `./src/**` and `src/` select the root folder. `!vendor` excludes that name at any depth and all files under it. A file must match any one include and no `!` exclusion. With only exclusions, start with all eligible files. The positional glob counts too. MCP `code_search`, `code_tree` and `code_glob` accept `glob` as a string or a nonempty array of strings.

Read and outline accept `./` and absolute paths inside the root. Both check links and report missing files. A text read past EOF reports the line count. Outline skips symbols ending before `--start N` (MCP `start_line`). Continue a cut page at `next_start_line`. Starting on a declaration skips its enclosing class. Unsupported extensions get a note. Shell outlines handle path globs and parameter expansion.

MCP treats optional null fields as absent. `code_tree` accepts calls without `arguments`. The `git_inspect` schema and usage error list all nine actions. Oversized Git JSON uses `format: "text"` and a bounded text rendering in `content`, with `truncated: true` and applicable status and withholding fields.

Multiple search paths, other repeated flags, `base` beside `ref`, and ambiguous Git revision inputs are usage errors. In MCP these return `bad_args: ` and a message that names the argument and lists the allowed ones. Working file reads can return fixed, path-free refusals. Other failures return only their code. Use `args` with two revisions for Git comparisons. `outline` adds bounded declaration signatures. Pack weighs a matching declaration or filename word by how rare the task word is, so a helper named after a common word cannot outrank the named module. Test files rank lower.

Keep `read` and `code_read` byte-exact across pages. Include line endings in the budget. Only complete lines count in `slices`. Resume at `end_line + 1`. If the first line exceeds the budget, return a UTF-8 prefix with `truncated: true` and empty `slices`. Retry that line with a larger budget.

Keep working `read` refusals at exit 2. Check the requested name and every link hop against the fence and deny globs. Keep fenced and uncertain targets opaque in CLI, JSON and MCP. Never open a link to diagnose it. Use `--repo` or an authorized MCP `root` for the real file. Only explicit `--config` can grant outside roots.

1. Run `blood guide` first. Read `blood guide std`, `blood guide packages`, `blood guide ffi` and `blood guide list`, and run `blood show <symbol>` and `blood map --hotspots` before editing Blood code.
2. Use Blood 0.0.26 throughout. Keep 0% Python, including tests and build drivers. Keep all Git operations in process. Grant only the capabilities needed. Put the Host provider only in `src/main.blood` and test blocks. Limit functions to 450 lines.
3. Keep `package.blood` and `package.lock` portable and free of personal paths or local policies. See [README.md](README.md) for the exact pins.
4. Route working files through the pinned reader and historical files through the fenced Git library. A `.git` file is followed only for a linked worktree that its repository confirms. `read` accepts files up to 32 MiB, scans and outlines up to 2 MiB. Keep CLI and MCP checks in the shared execution path. Test refusal and successful reads.
5. Update the docs with each behavior or workflow change. Search for stale references before committing. Run `make verify` and require zero lint findings, all tests, 38/38 torture checks and zero scan hazards. Any hang watchdog must allow at least 5000 ms.
