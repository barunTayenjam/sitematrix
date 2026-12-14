#!/usr/bin/env python3
"""Multi-sample live verification: fetch each ID 3x and classify cache consistency."""
import concurrent.futures as cf
import csv, json, os, time
import importlib.util

HERE = os.path.dirname(os.path.abspath(__file__))
spec = importlib.util.spec_from_file_location("lv", os.path.join(HERE, "live-verify.py"))
lv = importlib.util.module_from_spec(spec)
spec.loader.exec_module(lv)

IDS = [int(x) for x in """416,431,623,661,690,713,748,770,790,850,1054,1274,1363,1490,1533,1546,1657,1666,1712,1771,1804,1815,1829,1862,1892,1957,1971,1988,2009,2021,2095,2116,2159,2169,2184,2254,2265,2297,2429,2441,2459,2521,2526,2536,2625,2638,2670,2678,2722,3078,3167,3769,4525,30696,30723,30778,30840,30870,30898,30957,30958,30980,31124,31141,31152,31166,31310,31429,31459,31493,31522,31542,31569,31758,31778,31839,31860,31889,31915,32046,32085,32113,32151,32158,32174,32181,32307,32309,32342,32423,32467,32486,32524,33795,33799,33800,33801,33802,33803,33804,33805,33812,33813,33814,33815,34004,36111,36431,36531,36748,36890,36982,37344,37420,37884,38049,38062,38358,47895,48174,48245,54960,54971""".split(",")]
SAMPLES = 3


def check(pid):
    samples = []
    for _ in range(SAMPLES):
        st, url, body, err = lv.fetch("%s/?p=%d" % (lv.ORIGIN, pid))
        bad = sum(
            1 for rx in (lv.ANCHOR_IMG_RE, lv.ANCHOR_FIGURE_RE)
            for m in rx.finditer(body) if lv.href_is_upload(m.group(2))
        )
        linkdest = len(lv.LINKDEST_RE.findall(body))
        samples.append({
            "status": st, "bytes": len(body), "bad_links": bad,
            "linkdest": linkdest, "error": err,
        })
        time.sleep(0.12)
    stale = sum(1 for s in samples if s["bad_links"] or s["linkdest"])
    if stale == 0:
        cls = "CLEAN"
    elif stale == SAMPLES:
        cls = "STALE_ALL"
    else:
        cls = "INTERMITTENT"
    return {
        "id": pid,
        "final_url": lv.fetch("%s/?p=%d" % (lv.ORIGIN, pid))[1],
        "class": cls,
        "stale_samples": stale,
        "samples": samples,
        "bytes_variants": sorted(set(s["bytes"] for s in samples)),
        "max_bad_links": max(s["bad_links"] for s in samples),
    }


def main():
    rows = []
    with cf.ThreadPoolExecutor(max_workers=5) as ex:
        futs = {ex.submit(check, i): i for i in IDS}
        for n, fut in enumerate(cf.as_completed(futs), 1):
            row = fut.result()
            rows.append(row)
            print("[%3d/%d] id=%-6s %-12s stale=%d/%d variants=%s" % (
                n, len(IDS), row["id"], row["class"], row["stale_samples"],
                SAMPLES, row["bytes_variants"]), flush=True)

    rows.sort(key=lambda r: r["id"])
    with open(os.path.join(HERE, "live-verify-multi.json"), "w") as f:
        json.dump(rows, f, indent=2)
    with open(os.path.join(HERE, "live-verify-multi.csv"), "w", newline="") as f:
        w = csv.writer(f)
        w.writerow(["id", "class", "stale_samples", "max_bad_links", "bytes_variants", "final_url"])
        for r in rows:
            w.writerow([r["id"], r["class"], r["stale_samples"], r["max_bad_links"],
                        "|".join(map(str, r["bytes_variants"])), r["final_url"]])

    from collections import Counter
    print("\n=== SUMMARY ===")
    print(dict(Counter(r["class"] for r in rows)))
    for cls in ("STALE_ALL", "INTERMITTENT"):
        print(cls, [r["id"] for r in rows if r["class"] == cls])


if __name__ == "__main__":
    main()
