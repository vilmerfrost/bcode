# bcode engineering rules v2.5.0

Build with Blood 0.0.26. Check `bcode --version`, `bcode search --help` and `bcode search main --repo . --json` when changing the CLI. Keep usage hints on stderr and machine output on stdout.

Search borrows one line at a time and continues counting after the display limit. Line numbers, CRLF handling and regex fuel stay the same.

`search --files-only` (MCP `files_only`) returns one path per matching file. Search JSON always reports `count` shown, `total` found and `truncated`. Only the regex work limit makes `total_is_partial` true. Long lines show a UTF-8 window around the first hit. A display limit never ends the scan. Use one `--glob` to narrow the files. Search path lists, repeated flags, `base` beside `ref`, and ambiguous Git revision inputs are usage errors. In MCP these return `bad_args: ` and a message that names the argument and lists the allowed ones. Other failures return only their code. Use `args` with two revisions for Git comparisons. `outline` adds bounded declaration signatures. Pack weighs a matching declaration or filename word by how rare the task word is, so a helper named after a common word cannot outrank the named module. Test files rank lower.

1. Run `blood guide` first. Read `blood guide std`, `blood guide packages`, `blood guide ffi` and `blood guide list`, and run `blood show <symbol>` and `blood map --hotspots` before editing Blood code.
2. Use Blood 0.0.26 throughout. Keep 0% Python, including tests and build drivers. Keep all Git operations in process. Grant only the capabilities needed. Put the Host provider only in `src/main.blood` and test blocks. Limit functions to 450 lines.
3. Keep `package.blood` and `package.lock` portable and free of personal paths or local policies. See [README.md](README.md) for the exact pins.
4. Route working files through the pinned reader and historical files through the fenced Git library. Keep CLI and MCP checks in the shared execution path. Test refusal and successful reads.
5. Update the docs with each behavior or workflow change. Search for stale references before committing. Run `make verify` and require zero lint findings, all tests, 20/20 torture checks and zero scan hazards. Any hang watchdog must allow at least 5000 ms.
