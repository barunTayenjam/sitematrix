#!/usr/bin/env python3
"""Cache bust with the real current time as the query KEY: ?<ms>=<unique string>."""
import importlib.util, json, os, time, string, random

HERE = os.path.dirname(os.path.abspath(__file__))
spec = importlib.util.spec_from_file_location("lv", os.path.join(HERE, "live-verify.py"))
lv = importlib.util.module_from_spec(spec); spec.loader.exec_module(lv)
urls = {r["id"]: r["final_url"] for r in json.load(open(os.path.join(HERE, "live-verify-multi.json")))}

def bad(body):
    return sum(1 for rx in (lv.ANCHOR_IMG_RE, lv.ANCHOR_FIGURE_RE)
               for m in rx.finditer(body) if lv.href_is_upload(m.group(2)))

def uniq():
    return ''.join(random.choice(string.ascii_lowercase + string.digits) for _ in range(8))

for pid in (713, 30696, 54960, 54971, 31542, 36748, 850):
    base = urls[pid]
    print("\n=== %d  %s" % (pid, base))
    st, final, body, _ = lv.fetch(base)
    print("  plain            bad=%s bytes=%s" % (bad(body) if body else "-", len(body)))
    for kind in ("ms", "sec"):
        vals=[]
        for _ in range(4):
            key = int(time.time()*1000) + random.randint(0,999) if kind=="ms" else int(time.time()) + random.randint(0,9)
            u = "%s?%d=%s" % (base, key, uniq())
            st, f2, b2, err = lv.fetch(u)
            vals.append((bad(b2) if b2 else -1, len(b2), "?" in f2 and f2.split("?")[-1].split("=")[0].isdigit()))
        print("  key=%-4s %s" % (kind, " ".join("bad=%s/%s" % (v[0],v[1]) for v in vals)))
        if not all(v[2] for v in vals): print("     key not kept in final URL:", [v[2] for v in vals])
