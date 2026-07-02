import json
from pathlib import Path

REPORT_PATH = Path("/app/report.json")


def _load_report():
    with open(REPORT_PATH) as f:
        return json.load(f)


def test_report_exists():
    """Criterion 1: the agent produced /app/report.json."""
    assert REPORT_PATH.exists(), "no /app/report.json found"


def test_report_schema():
    """Criterion 2: report.json is valid JSON with exactly the keys
    total_requests (int), unique_ips (int), top_path (str) -- no more, no less."""
    report = _load_report()
    assert set(report.keys()) == {"total_requests", "unique_ips", "top_path"}, (
        f"unexpected keys: {sorted(report.keys())}"
    )
    assert isinstance(report["total_requests"], int)
    assert isinstance(report["unique_ips"], int)
    assert isinstance(report["top_path"], str)


def test_total_requests():
    """Criterion 3: total_requests equals the number of non-blank lines
    in access.log (6)."""
    report = _load_report()
    assert report["total_requests"] == 6


def test_unique_ips():
    """Criterion 4: unique_ips equals the number of distinct client IPs
    that appear in access.log (3: 192.168.0.1, 192.168.0.2, 10.0.0.5)."""
    report = _load_report()
    assert report["unique_ips"] == 3


def test_top_path():
    """Criterion 5: top_path is the most-requested path. /index.html is
    requested 3 times, more than any other path, so it must be reported."""
    report = _load_report()
    assert report["top_path"] == "/index.html"
