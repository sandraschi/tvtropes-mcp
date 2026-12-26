"""What the installed desktop app relies on."""

from __future__ import annotations

import importlib
import sys
from pathlib import Path

import pytest
from fastapi.testclient import TestClient


def test_request_log_keeps_path_and_status_only(client: TestClient) -> None:
    before = client.get("/api/v1/request-log").json()["count"]
    client.get("/api/status?token=secret")
    client.get("/api/health")
    log = client.get("/api/v1/request-log").json()
    assert log["count"] == before + 1
    assert log["requests"][-1] == {"method": "GET", "path": "/api/status", "status": 200}


def test_installed_app_writes_to_local_appdata(tmp_path: Path, monkeypatch: pytest.MonkeyPatch) -> None:
    import scraper.db
    import tvtropes_mcp.config

    monkeypatch.setenv("LOCALAPPDATA", str(tmp_path))
    try:
        with monkeypatch.context() as frozen:
            frozen.setattr(sys, "frozen", True, raising=False)
            config = importlib.reload(tvtropes_mcp.config)
            db = importlib.reload(scraper.db)
            root = tmp_path / "ai.fleet.tvtropes-mcp"
            assert config.Settings().resolved_data_dir() == root / "data"
            assert Path(db.load_config().cache_dir) == root / "scraper" / "cache"
    finally:
        importlib.reload(tvtropes_mcp.config)
        importlib.reload(scraper.db)
