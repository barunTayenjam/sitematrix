#!/usr/bin/env python3
"""Verify the 'Formatted as Page link' fix on live grazitti.com for the 123 IDs.

Mirrors the plugin's detection logic:
  - an <a href="/wp-content/uploads/...<image-ext>"> wrapping an <img>/<figure>
  - Gutenberg "linkDestination":"media|file"
Also captures basic layout signals (status, final URL, image counts, empty content).
"""
import concurrent.futures as cf
import csv
import json
import os
import re
import sys
import time
import urllib.error
import urllib.request

ORIGIN = "https://www.grazitti.com"
UA = "Mozilla/5.0 (compatible; GrazittiLiveVerify/1.0)"
RES_EXT = r"jpe?g|png|gif|webp|svg|bmp|ico|avif|tiff?"
UPLOAD_RE = re.compile(r"/wp-content/uploads/.+\.(?:" + RES_EXT + r")(?:\?[^\"']*)?$", re.I)
ANCHOR_IMG_RE = re.compile(
    r"<a\s[^>]*\bhref\s*=\s*([\"'])([^\"']+)\1[^>]*>((?:(?!</a>).)*?<img\s(?:(?!</a>).)*?)</a>",
    re.I | re.S,
)
ANCHOR_FIGURE_RE = re.compile(
    r"<a\s[^>]*\bhref\s*=\s*([\"'])([^\"']+)\1[^>]*>((?:(?!</a>).)*?<figure\b(?:(?!</a>).)*?)</a>",
    re.I | re.S,
)
LINKDEST_RE = re.compile(r'"linkDestination"\s*:\s*"(media|file)"', re.I)
IMG_RE = re.compile(r"<img\b[^>]*>", re.I)
SRC_RE = re.compile(r"\bsrc\s*=\s*([\"'])([^\"']*)\1", re.I)
H1_RE = re.compile(r"<h1\b", re.I)


def fetch(url):
    req = urllib.request.Request(url, headers={"User-Agent": UA, "Accept": "text/html,application/xhtml+xml"})
    try:
        with urllib.request.urlopen(req, timeout=45) as r:
            body = r.read().decode("utf-8", "replace")
            return r.status, r.geturl(), body, ""
    except urllib.error.HTTPError as e:
        return e.code, e.geturl(), "", "HTTPError %s" % e.code
    except Exception as e:
        return 0, url, "", "%s: %s" % (type(e).__name__, e)


def href_is_upload(href):
    href = (href or "").strip()
    path = href
    m = re.match(r"^https?://[^/]+(/.*)?", href, re.I)
    if m:
        path = m.group(1) or "/"
    return bool(UPLOAD_RE.search(path))


def audit_one(post_id):
    status, final, body, err = fetch("%s/?p=%d" % (ORIGIN, post_id))
    row = {
        "id": post_id,
        "status": status,
        "final_url": final,
        "error": err,
        "bytes": len(body),
    }
    if not body:
        row["verdict"] = "FETCH_FAIL"
        return row

    linked_uploads = []
    for rx in (ANCHOR_IMG_RE, ANCHOR_FIGURE_RE):
        for m in rx.finditer(body):
            if href_is_upload(m.group(2)):
                linked_uploads.append(m.group(2))
    linkdest = LINKDEST_RE.findall(body)
    imgs = IMG_RE.findall(body)
    empty_src = 0
    for tag in imgs:
        sm = SRC_RE.search(tag)
        if not sm or not sm.group(2).strip():
            empty_src += 1

    row.update({
        "issue_anchor_links": len(linked_uploads),
        "issue_linkdest": len(linkdest),
        "issue_total": len(linked_uploads) + len(linkdest),
        "sample_bad_hrefs": linked_uploads[:3],
        "img_count": len(imgs),
        "img_empty_src": empty_src,
        "h1_count": len(H1_RE.findall(body)),
        "verdict": "NOT_FIXED" if (linked_uploads or linkdest) else "FIXED",
    })
    return row


def main():
    ids = [int(x) for x in """416,431,623,661,690,713,748,770,790,850,1054,1274,1363,1490,1533,1546,1657,1666,1712,1771,1804,1815,1829,1862,1892,1957,1971,1988,2009,2021,2095,2116,2159,2169,2184,2254,2265,2297,2429,2441,2459,2521,2526,2536,2625,2638,2670,2678,2722,3078,3167,3769,4525,30696,30723,30778,30840,30870,30898,30957,30958,30980,31124,31141,31152,31166,31310,31429,31459,31493,31522,31542,31569,31758,31778,31839,31860,31889,31915,32046,32085,32113,32151,32158,32174,32181,32307,32309,32342,32423,32467,32486,32524,33795,33799,33800,33801,33802,33803,33804,33805,33812,33813,33814,33815,34004,36111,36431,36531,36748,36890,36982,37344,37420,37884,38049,38062,38358,47895,48174,48245,54960,54971""".split(",")]
    out_dir = os.path.dirname(os.path.abspath(__file__))
    results = []
    with cf.ThreadPoolExecutor(max_workers=5) as ex:
        futs = {ex.submit(audit_one, i): i for i in ids}
        for n, fut in enumerate(cf.as_completed(futs), 1):
            row = fut.result()
            results.append(row)
            print("[%3d/%d] id=%s %-10s status=%s bad=%s imgs=%s %s" % (
                n, len(ids), row["id"], row.get("verdict"), row.get("status"),
                row.get("issue_total", "-"), row.get("img_count", "-"), row.get("error", "")), flush=True)
            time.sleep(0.05)

    results.sort(key=lambda r: r["id"])
    with open(os.path.join(out_dir, "live-verify.json"), "w") as f:
        json.dump(results, f, indent=2)
    keys = ["id", "status", "final_url", "verdict", "issue_anchor_links", "issue_linkdest",
            "img_count", "img_empty_src", "h1_count", "bytes", "sample_bad_hrefs", "error"]
    with open(os.path.join(out_dir, "live-verify.csv"), "w", newline="") as f:
        w = csv.DictWriter(f, fieldnames=keys, extrasaction="ignore")
        w.writeheader()
        for r in results:
            w.writerow(r)

    from collections import Counter
    print("\n=== SUMMARY ===")
    print("verdicts:", dict(Counter(r.get("verdict") for r in results)))
    print("statuses:", dict(Counter(r.get("status") for r in results)))
    print("pages with issue:", [r["id"] for r in results if r.get("issue_total", 0)])
    print("fetch failures:", [r["id"] for r in results if r.get("verdict") == "FETCH_FAIL"])
    print("no images:", [r["id"] for r in results if r.get("img_count") == 0])


if __name__ == "__main__":
    main()
