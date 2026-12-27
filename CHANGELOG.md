# Changelog

All notable changes to tvtropes-mcp are documented here.

## [0.2.1] - 2026-12-26

### Added
- `GET /api/v1/request-log`: method, path and status of recent requests, used by the installer test.
- **`vector_status` tool (17th)** — LanceDB vector count plus rebuild job
  states; read-only half of the RAG reindex flow for agents
- **`POST /api/vector/rebuild` is now a job queue** — returns `job_id`
  immediately, runs in background; poll `GET /api/vector/rebuild/status`
  (RAG_OPERATIONS_STANDARD §2.1, was a blocking hours-long request)
- **`GET /api/capabilities`** — standard fleet capability shape
- **`GET /api/llm/providers`, `/api/llm/models`, `/api/llm/onboarding`** —
  LLM registry views over `/api/llm/discover` for Settings/Ollama pages
- **Docs quartet + onboarding**: `docs/CONFIGURATION.md`,
  `docs/DEVELOPMENT.md`, `docs/TOOLS.md`, `docs/TROUBLESHOOTING.md`,
  `docs/ONBOARDING.md`; `.cursorrules` + `.windsurfrules` session context
- **XSS hardening in `content_extractor`** — strips `on*` handlers,
  `javascript:` URLs, frames/objects (PagesPage renders via
  `dangerouslySetInnerHTML`); covered by `tests/test_content_extractor.py`

### Changed
- Every page shows whether the server is reachable. The window used to show the address of the development server.
- The desktop app no longer crawls tvtropes.org by itself. Press Start on the Home page. The development server and the
  service still start crawling on their own.
- **CORS locked down** — explicit origins + LAN/Tailscale regex instead of
  `allow_origins=["*"]`
- **`POST /api/shutdown` orderly exit** — responds 200 then `os._exit(0)`
  ~500 ms later (was `get_event_loop().stop()`)
- **Tool count 17 everywhere** — manifest, glama, README, AGENTS, llms*,
  MCP_TOOLS, TOOLS, SKILL, Dashboard, `/api/tools`, e2e assertion
- **Biome gate actually runs** — fixed schema-invalid `biome.json`
  (`recommended: true`, `tailwindDirectives`), added repo-root
  `scripts/pre-commit-biome.ps1` hook with absolute-path tool resolution;
  fixed all resulting lint findings (a11y labels/buttons, exhaustive-deps,
  stable keys, import order, formatter normalization to LF)
- **`.gitattributes` forces LF** — stops CRLF reintroduction from
  `core.autocrlf` checkouts

### Fixed
- In a small window, pages could open scrolled down, and Chat and Log moved the whole page.
- The desktop app did not start on a PC without the Microsoft Visual C++ runtime. The runtime is now built in.
- The desktop app's window had no backend address, so no page could load data. The live status on the Home page had the
  same fault.
- The desktop app kept its database, settings and page cache in the temporary folder. They are now in
  `%LOCALAPPDATA%\ai.fleet.tvtropes-mcp`.
- The desktop app uses its own port 11344 instead of 10964. It used to attach to a development server on that port, or
  end whatever program held it.
- The packaged backend lacked the numpy and pyarrow libraries that semantic search needs.
- The desktop app could open a console window while starting.
- The log bar at the bottom covered the last links in the sidebar.
- "Restart Backend" reported success in the desktop app without restarting anything. It now says to reopen the app.
- The Claude Desktop bundle lacked the `scraper` package and could not start.
- The version was given as 0.1.0 or 0.2.0 depending on the file.
- The bootstrap test crawled the real website for many minutes. It now runs offline.
- Closing the desktop app left its backend server running, and the next start used that old server, also after
  an update (fleet BUG-136). The app now stops the whole backend on exit, and at startup removes a server that an
  earlier run left behind. A working dev server or service on the port is not touched.
- **3 e2e failures** — app no longer auto-starts the crawler on import in
  tests (`TVTROPES_MCP_AUTOSTART=0` gate in `tests/conftest.py`); tools
  assertion updated to the real registered count
- **18 mypy errors** blocking every commit — `ctx: Context | None`,
  `Metric` instead of removed `Row(label=, value=)`, `str()` coerces for
  BeautifulSoup attrs, semaphore assert, no function-attribute rate limit,
  `isinstance TextContent` guard, required `db_path` in query wrappers
- **`native/resources/.env.example` was referenced but missing** — copied
  from root `.env.example` so the Tauri bundle resolves

## [Unreleased] — 2026-08-24

### Added
- **Obscura Stealth Rendering Fallback**: `TvtropesCrawler` now automatically invokes the Obscura Rust engine (`obscura fetch --stealth`) with V8 JS execution and Chrome 145 TLS fingerprinting when Cloudflare challenges or 403/429 status codes are encountered.
- `web_search` tool (13th) — search the web via OpenSERP for trope context outside the mirror (google/bing/duckduckgo/yandex/baidu/ecosia)
- OpenSERP config (`TVTROPES_MCP_OPENSERP_URL`, default `http://127.0.0.1:7000`)

### Changed
- Consolidated sprawling `from tvtropes_mcp.db import` block to single-line imports

### Fixed
- **`fleet-start.config.ps1` `Backend.Kind` was `'uvicorn'`, backend is NSSM**, and the file itself had never been committed to git at all (existed on disk, not gitignored, just an oversight -- confirmed via `git log` on the path). This backend runs as a persistent NSSM Windows service (service name `tvtropes-mcp`, matches `Name`), but the uncommitted config routed launches through the generic port-conflict path instead of `Start-FleetNssmWebapp`. Without `Kind='nssm'`, a perfectly healthy NSSM-held port got reported as blocked and the launcher exited 1 -- an instacrash on plain double-click even though the service was fine. Same bug found and fixed across `discord-mcp`, `email-mcp`, `pywinauto-mcp` the same day.

## 0.2.0 — 2026-05-18

### Added
- **Scraper pipeline**: full BFS crawler with curl_cffi Chrome 131 impersonation,
  session warmup, Cloudflare block detection, gzip HTML cache, politeness delays
- **Ollama extraction**: async extraction pass via httpx, Qwen 2.5 structured
  JSON parsing, concurrent semaphore limit
- **LanceDB vector store**: pyarrow-schema table, nomic-embed-text embeddings,
  semantic_search MCP tool, merge_insert incremental updates
- **11 MCP tools** (later 12): trope_search (FTS5), trope_get, work_tropes,
  trope_examples, related_tropes, namespace_list, random_trope, scraper_status,
  trope_lookup_by_title, calibre_search, calibre_status, semantic_search
- **Calibre integration**: auto-discover metadata.db, book search by title/author,
  trope cross-reference via Literature/ namespace
- **React dashboard**: TropeSearch, WorkBrowser, TropeGraph, Chat, Log,
  Ollama config, Pages browser, Settings, Help — 10 pages
- **Cross-MCP bridge**: GET /api/lookup/title?hint=movie, GET /api/bridge
  fleet metadata, ?lookup= deep-link URL handling
- **Session warmup**: homepage fetch before first crawl to establish cookies
  and browsing context — eliminates Cloudflare blocks
- **Settings persistence**: data/settings.json with POST /api/settings,
  overrides env vars
- **CI**: GitHub Actions (ruff, pytest, biome, pre-commit), justfile,
  .pre-commit-config.yaml
- **63 unit + 28 e2e tests**, conftest fixtures with seeded DB

### Fixed
- Missing User-Agent header was causing all Cloudflare blocks — Chrome always
  sends UA, its absence is an instant bot signal
- Crawl visited.add() before fetch succeeded counted 404s as visited pages
- FTS5 virtual table UPSERT (DELETE + INSERT instead)
- LanceDB table creation (pyarrow schema, not tuple list)

### Changed
- curl_cffi impersonation: chrome120 → chrome131
- pyproject.toml: hatchling → setuptools (fleet standard)
- Main README: full cultural context, ethical scraping, legal analysis
- ARCHITECTURE.md: updated system diagram, data flow, schema

## 0.1.0 — 2026-05-04

### Added
- Project scaffold with docs/SCRAPER_PLAN.md (364 lines), ARCHITECTURE.md
- pyproject.toml with dependencies (curl_cffi, fastmcp, apscheduler, bs4)
- FastMCP 3.2 server stub with 8 tool placeholders
- FastAPI REST app with health/status/tools endpoints
- Vite+React+Tailwind dashboard scaffold
- Fleet-standard start.ps1/start.bat, uv.lock, .env.example, AGENTS.md
- Ports 10964/10965 registered in fleet WEBAPP_PORTS.md

### Status
- Scaffold only — implementation deferred pending robofang work
