#!/usr/bin/env python3
"""Test real-current-time cache busters on real permalinks.

Styles tested (each request gets a fresh Date.now()-style value):
  ?t=<ms>   ?_=<ms>   ?v=<ms>   ?cb=<ms>   ?<ms>=1
"""
import importlib.util, json, os, time

HERE = os.path.dirname(os.path.abspath(__file__))
spec = importlib.util.spec_from_file_location("lv", os.path.join(HERE, "live-verify.py"))
lv = importlib.util.module_from_spec(spec); spec.loader.exec_module(lv)

urls = {r["id"]: r["final_url"] for r in json.load(open(os.path.join(HERE, "live-verify-multi.json")))}
STYLES = ["t", "_", "v", "cb", "RAW"]

def bad(body):
    return sum(1 for rx in (lv.ANCHOR_IMG_RE, lv.ANCHOR_FIGURE_RE)
               for m in rx.finditer(body) if lv.href_is_upload(m.group(2)))

def make_url(base, style):
    ms = int(time.time() * 1000) + style_counter[0]
    style_counter[0] += 1
    if style == "RAW":
        return "%s?%d=1" % (base, ms)
    return "%s?%s=%d" % (base, style, ms)

style_counter = [0]
for pid in (713, 30696, 54960, 54971, 31542, 36748):
    base = urls[pid]
    print("\n=== %d  %s" % (pid, base))
    st, _, body, _ = lv.fetch(base)
    print("  plain            bad=%s bytes=%s" % (bad(body) if body else "-", len(body)))
    for style in STYLES:
        vals=[]
        for _ in range(4):
            u = make_url(base, style)
            st, final, body, err = lv.fetch(u)
            vals.append((bad(body) if body else -1, len(body), ("?%s=" % style in final) if style != "RAW" else "?" in final))
        print("  %-8s %-22s" % (style, " ".join("bad=%s/%s" % (v[0], v[1]) for v in vals)))
        if not all(v[2] for v in vals):
            print("     param NOT kept:", [v[2] for v in vals])
