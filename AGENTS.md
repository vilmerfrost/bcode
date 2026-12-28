# bcode v2 engineering rules

1. Run `blood guide` first. Read `blood guide std`, `blood guide packages`, `blood guide ffi` and `blood guide list`, and run `blood show <symbol>` and `blood map --hotspots` before editing Blood code.
2. Use Blood 0.0.25 throughout. Keep 0% Python, including tests and build drivers. Keep all Git operations in process. Grant only the capabilities needed. Put the Host provider only in `src/main.blood` and test blocks. Limit functions to 450 lines.
3. Keep `package.blood` and `package.lock` portable and free of personal paths or local policies. See [README.md](README.md) for the exact pins.
4. Route working files through the pinned reader and historical files through the fenced Git library. Keep CLI and MCP checks in the shared execution path. Test refusal and successful reads.
5. Update the docs with each behavior or workflow change. Search for stale references before committing. Run `make verify` and require zero lint findings, all tests, 20/20 torture checks and zero scan hazards. Any hang watchdog must allow at least 5000 ms.
