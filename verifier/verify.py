#!/usr/bin/env python3
"""Black-box verifier for the Flutter state-migration exercise.

Drives tool/harness.dart (JSON lines) in workspace/ or solution/ and
asserts only on the public state contract. It never reads implementation
files, so any correct implementation passes.

Usage: python3 verifier/verify.py [solution|workspace]
Dart binary: $DART or `dart` on PATH.
Exit 0 iff every check passes.
"""
import json, os, subprocess, sys, time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TARGET = sys.argv[1] if len(sys.argv) > 1 else "solution"
DART = os.environ.get("DART", "dart")
RESULTS = []

def check(name, cond):
    RESULTS.append((name, bool(cond)))
    print(("PASS " if cond else "FAIL ") + name)

class Harness:
    def __init__(self):
        self.proc = subprocess.Popen(
            [DART, os.path.join(ROOT, TARGET, "tool", "harness.dart")],
            stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True)
    def cmd(self, **kw):
        self.proc.stdin.write(json.dumps(kw) + "\n"); self.proc.stdin.flush()
        return json.loads(self.proc.stdout.readline())
    def close(self):
        self.proc.stdin.close(); self.proc.wait(timeout=10)

def collect_all_pages(h):
    """Walk every page of the current filter; return (ids, statuses)."""
    first = h.cmd(cmd="setPage", value=1)
    ids = [o["id"] for o in first["visible"]]
    statuses = [o["status"] for o in first["visible"]]
    for p in range(2, first["pageCount"] + 1):
        s = h.cmd(cmd="setPage", value=p)
        ids += [o["id"] for o in s["visible"]]
        statuses += [o["status"] for o in s["visible"]]
    return ids, statuses, first

def main():
    h = Harness()
    try:
        s = h.cmd(cmd="state")
        check("initial: 150 orders, page 1/13, 12 visible",
              s["total"] == 150 and s["page"] == 1 and s["pageCount"] == 13
              and len(s["visible"]) == 12 and not s["empty"])

        ids, _, _ = collect_all_pages(h)
        check("pagination: 13 pages disjoint, union is all 150 ids",
              len(ids) == 150 and len(set(ids)) == 150 and set(ids) == set(range(1, 151)))

        # Filter correctness, counted independently by walking pages.
        h.cmd(cmd="reset")
        s = h.cmd(cmd="setFilter", value="paid")
        paid_total = s["total"]
        ids, statuses, _ = collect_all_pages(h)
        check("filter paid: every visible order is paid, count matches total",
              paid_total > 0 and len(ids) == paid_total
              and all(st == "paid" for st in statuses) and len(set(ids)) == len(ids))

        # Defect 1: changing filter must reset to page 1.
        h.cmd(cmd="reset"); h.cmd(cmd="setPage", value=5)
        s = h.cmd(cmd="setFilter", value="shipped")
        check("filter change resets page to 1", s["page"] == 1 and len(s["visible"]) > 0)

        # Page clamping both ends.
        h.cmd(cmd="reset")
        s = h.cmd(cmd="setPage", value=999)
        check("page clamps to last page", s["page"] == 13 and len(s["visible"]) == 6)
        s = h.cmd(cmd="setPage", value=-3)
        check("page clamps to first page", s["page"] == 1)
        h.cmd(cmd="setPage", value=13); s = h.cmd(cmd="next")
        check("next on last page stays", s["page"] == 13)
        h.cmd(cmd="setPage", value=1); s = h.cmd(cmd="prev")
        check("prev on first page stays", s["page"] == 1)

        # Defect 2: favorites are global, not per page.
        h.cmd(cmd="reset")
        first_id = h.cmd(cmd="state")["visible"][0]["id"]
        h.cmd(cmd="toggle", id=first_id)
        h.cmd(cmd="setPage", value=2)
        second_id = h.cmd(cmd="state")["visible"][0]["id"]
        s = h.cmd(cmd="toggle", id=second_id)
        check("favorites consistent across pages",
              set(s["favoriteIds"]) == {first_id, second_id})
        h.cmd(cmd="setPage", value=1)
        s = h.cmd(cmd="toggle", id=first_id)
        check("unfavorite removes only that id", s["favoriteIds"] == [second_id])
        s = h.cmd(cmd="toggle", id=99999)
        check("favorite of unknown id ignored", s["favoriteIds"] == [second_id])

        # Empty state.
        h.cmd(cmd="reset")
        s = h.cmd(cmd="setFilter", value="no-such-status")
        check("unknown filter: empty state, page 1, no crash",
              s["total"] == 0 and s["empty"] and s["page"] == 1 and s["visible"] == [])

        # Cache v2 round-trip.
        h.cmd(cmd="reset")
        h.cmd(cmd="setFilter", value="paid"); h.cmd(cmd="setPage", value=2)
        fav = h.cmd(cmd="state")["visible"][0]["id"]
        h.cmd(cmd="toggle", id=fav)
        cache = h.cmd(cmd="export")["cache"]
        parsed = json.loads(cache)
        check("export writes cache v2", parsed.get("version") == 2)
        h.cmd(cmd="reset")
        s = h.cmd(cmd="import", value=cache)
        check("v2 round-trip restores filter/page/favorites",
              s.get("importOk") is True and s["filter"] == "paid"
              and s["page"] == 2 and s["favoriteIds"] == [fav])

        # Cache v1 migration.
        h.cmd(cmd="reset")
        v1 = json.dumps({"version": 1, "statusFilter": "shipped", "page": 2, "favs": "3,7,7"})
        s = h.cmd(cmd="import", value=v1)
        check("v1 cache migrates (filter/page/favs deduped)",
              s.get("importOk") is True and s["filter"] == "shipped"
              and s["page"] == 2 and s["favoriteIds"] == [3, 7])
        cache2 = json.loads(h.cmd(cmd="export")["cache"])
        check("after v1 import, export is v2", cache2.get("version") == 2
              and cache2.get("favorites") == [3, 7])

        # Defect 3: corrupt / unknown / wrong-typed cache must not crash.
        for name, raw in [
            ("corrupt json", "{not json"),
            ("unknown version", json.dumps({"version": 99, "filter": "paid"})),
            ("wrong types", json.dumps({"version": 2, "filter": 5, "page": "x", "favorites": "y"})),
            ("not an object", json.dumps([1, 2, 3])),
        ]:
            h.cmd(cmd="setFilter", value="paid")
            s = h.cmd(cmd="import", value=raw)
            check(f"cache {name}: defaults, no crash",
                  "error" not in s and s.get("importOk") is False
                  and s["filter"] == "all" and s["page"] == 1 and s["favoriteIds"] == [])

        # Sanitised favorites + page clamp on import.
        h.cmd(cmd="reset")
        raw = json.dumps({"version": 2, "filter": "all", "page": 999,
                          "favorites": [1, 99999, "x", 2]})
        s = h.cmd(cmd="import", value=raw)
        check("import sanitises favorites and clamps page",
              s.get("importOk") is True and s["favoriteIds"] == [1, 2] and s["page"] == 13)

        # Golden sequence is deterministic across resets.
        def golden():
            h.cmd(cmd="reset")
            out = []
            for kw in [dict(cmd="setFilter", value="delivered"), dict(cmd="next"),
                       dict(cmd="toggle", id=10), dict(cmd="setFilter", value="all"),
                       dict(cmd="setPage", value=3)]:
                s = h.cmd(**kw)
                out.append((s["filter"], s["page"], s["total"],
                            tuple(o["id"] for o in s["visible"]), tuple(s["favoriteIds"])))
            return out
        check("golden operation sequence deterministic", golden() == golden())

        # Latency: 200 mixed ops well under 2s.
        h.cmd(cmd="reset")
        t0 = time.time()
        for i in range(200):
            h.cmd(cmd="setPage", value=(i % 13) + 1)
        check("200 ops < 2s", time.time() - t0 < 2)
    finally:
        h.close()
    failed = [n for n, ok in RESULTS if not ok]
    print(f"\n{len(RESULTS) - len(failed)}/{len(RESULTS)} passed"
          + (f"; FAILED {failed}" if failed else ""))
    sys.exit(1 if failed else 0)

if __name__ == "__main__":
    main()
