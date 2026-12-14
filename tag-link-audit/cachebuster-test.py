#!/usr/bin/env python3
"""Test cache-busting strategies against the live site and report cache headers."""
import importlib.util, os, time, urllib.request, urllib.error

HERE = os.path.dirname(os.path.abspath(__file__))
spec = importlib.util.spec_from_file_location("lv", os.path.join(HERE, "live-verify.py"))
lv = importlib.util.module_from_spec(spec); spec.loader.exec_module(lv)

def get(url, headers=None, n=0):
    h = {"User-Agent": "Mozilla/5.0 (compatible; CacheBusterTest/1.0)"}
    if headers: h.update(headers)
    req = urllib.request.Request(url, headers=h)
    try:
        with urllib.request.urlopen(req, timeout=45) as r:
            body = r.read().decode("utf-8", "replace")
            hdrs = {k.lower(): v for k, v in r.headers.items()}
            return r.status, r.geturl(), body, hdrs, ""
    except Exception as e:
        return 0, url, "", {}, str(e)[:120]

def bad(body):
    return sum(1 for rx in (lv.ANCHOR_IMG_RE, lv.ANCHOR_FIGURE_RE)
               for m in rx.finditer(body) if lv.href_is_upload(m.group(2)))

def show(pid, label, url, headers=None, n=0):
    st, final, body, hdrs, err = get(url, headers)
    print("  %-22s bad=%-3s bytes=%-7s cf=%-6s age=%-6s xcache=%-10s cache-control=%-28s err=%s" % (
        label, bad(body) if body else "-", len(body),
        hdrs.get("cf-cache-status", "-"), hdrs.get("age", "-"),
        hdrs.get("x-cache", "-") or hdrs.get("x-litespeed-cache", "-"),
        (hdrs.get("cache-control", "-")[:28]), err))
    return bad(body) if body else None

for pid in (713, 30696, 54960, 54971):
    _, canonical, _, _, _ = get("%s/?p=%d" % (lv.ORIGIN, pid))
    print("\n=== ID %d  %s ===" % (pid, canonical))
    for k in range(3):
        show(pid, "plain #%d" % k, canonical)
    for k in range(3):
        show(pid, "?_cb #%d" % k, canonical + "?_cb=%d%d" % (int(time.time()*1000), k))
    for k in range(3):
        show(pid, "no-cache hdr #%d" % k, canonical,
             {"Cache-Control": "no-cache, no-store, max-age=0", "Pragma": "no-cache",
              "If-Modified-Since": "Wed, 01 Jan 2020 00:00:00 GMT"})
    for k in range(3):
        show(pid, "unique UA #%d" % k, canonical,
             {"User-Agent": "CacheBusterTest-%d-%d" % (int(time.time()*1000), k)})
