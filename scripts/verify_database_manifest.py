"""Fail closed if a database suite or its declared plan changes unnoticed."""
from pathlib import Path
import re

root = Path(__file__).resolve().parents[1]
expected = {
    "phase5/phase5.test.sql": 41,
    "phase5b/security.test.sql": 28,
    "phase5b/procurement.test.sql": 15,
    "phase8/identity_registry.test.sql": 16,
    "phase8/canonical_native_lineage.test.sql": 22,
}
tests = root / "supabase" / "tests"
discovered = {
    p.relative_to(tests).as_posix()
    for p in tests.rglob("*")
    if p.is_file() and p.suffix in {".sql", ".pg"}
}
if discovered != expected.keys():
    raise SystemExit(f"Database test manifest mismatch: {sorted(discovered)}")
for name, count in expected.items():
    plans = re.findall(r"(?im)^\s*select\s+plan\((\d+)\)\s*;", (tests / name).read_text(encoding="utf-8-sig"))
    if plans != [str(count)]:
        raise SystemExit(f"Unexpected assertion plan: {name}")
    print(f"{name}: {count} planned assertions")
print(f"Total: {sum(expected.values())} planned assertions; no SQL executed by this check.")
