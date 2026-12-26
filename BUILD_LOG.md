# Build log

## 0.2.1 - 2026-12-26

The first installer would not start on a clean Windows: the window needed VCRUNTIME140.dll (fleet BUG-139).
Fixed with `native/.cargo/config.toml`; `build.ps1` checks the exe.

Windows installer and Claude Desktop bundle.

| Problem | Fix |
|---------|-----|
| `uv run pyinstaller` used a PyInstaller outside the project | The project's own `.venv\Scripts\pyinstaller.exe` (new dev dependency) |
| No test of the frozen exe | Free port, temporary data folder, crawler off, waits for 200 from `/api/health` and `/api/status` |
| The spec dropped every DLL with `scipy` or `pyarrow` in its path, which removed numpy's OpenBLAS and pyarrow | Only whole top-level packages are dropped, pyarrow stays |
| Window without a backend address, CSP off | `VITE_API_BASE` built in, CSP set |
| Data in the temporary folder of the onefile exe (BUG-046) | `%LOCALAPPDATA%\ai.fleet.tvtropes-mcp` |
| Installed app shared port 10964 with the dev server and killed the port's owner | Own port 11344; it reports a taken port |
| `mcpb/manifest.json` used `${PWD}`, bundle lacked `scraper/` | `${__dirname}`; `scripts/mcpb-pack.ps1` adds the package |
| The exe stopped at start: no metadata for `email-validator`, because the spec removed the package metadata | Metadata is no longer removed |
