#!/usr/bin/env python3
"""Re-run the multi-sample live check on IDs that were not CLEAN previously."""
import concurrent.futures as cf
import importlib.util
import json
import os
from collections import Counter

HERE = os.path.dirname(os.path.abspath(__file__))

def load(name, file):
    spec = importlib.util.spec_from_file_location(name, os.path.join(HERE, file))
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m

lv = load("lv", "live-verify.py")
m = load("multi", "live-verify-multi.py")

prev = json.load(open(os.path.join(HERE, "live-verify-multi.json")))
ids = [r["id"] for r in prev if r["class"] != "CLEAN"]

print("Re-checking %d IDs: %s" % (len(ids), ids))
rows = []
with cf.ThreadPoolExecutor(max_workers=5) as ex:
    futs = {ex.submit(m.check, i): i for i in ids}
    for fut in cf.as_completed(futs):
        rows.append(fut.result())

rows.sort(key=lambda r: r["id"])
old = {r["id"]: r["class"] for r in prev}
print("\n%-8s %-13s %-13s %s" % ("ID", "BEFORE", "NOW", "stale/3"))
for r in rows:
    print("%-8s %-13s %-13s %d" % (r["id"], old[r["id"]], r["class"], r["stale_samples"]))
    if r["final_url"] != next(x["final_url"] for x in prev if x["id"] == r["id"]):
        print("   URL changed:", r["final_url"])

with open(os.path.join(HERE, "live-verify-recheck.json"), "w") as f:
    json.dump(rows, f, indent=2)
with open(os.path.join(HERE, "live-verify-recheck.csv"), "w", newline="") as f:
    import csv
    w = csv.writer(f)
    w.writerow(["id", "class", "stale_samples", "max_bad_links", "bytes_variants", "final_url"])
    for r in rows:
        w.writerow([r["id"], r["class"], r["stale_samples"], r["max_bad_links"],
                    "|".join(map(str, r["bytes_variants"])), r["final_url"]])

print("\n=== SUMMARY ===")
print(dict(Counter(r["class"] for r in rows)))
for cls in ("STALE_ALL", "INTERMITTENT"):
    print(cls, [r["id"] for r in rows if r["class"] == cls])
