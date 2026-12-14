#!/usr/bin/env python3
"""Test ?time()=<unique> cache buster on the real permalinks of the 34 not-clean IDs."""
import concurrent.futures as cf
import importlib.util, json, os, time
from collections import Counter

HERE = os.path.dirname(os.path.abspath(__file__))
spec = importlib.util.spec_from_file_location("lv", os.path.join(HERE, "live-verify.py"))
lv = importlib.util.module_from_spec(spec); spec.loader.exec_module(lv)

prev = json.load(open(os.path.join(HERE, "live-verify-multi.json")))
urls = {r["id"]: r["final_url"] for r in prev}
ids = [r["id"] for r in prev if r["class"] != "CLEAN"]
N = 6

def bad(body):
    return sum(1 for rx in (lv.ANCHOR_IMG_RE, lv.ANCHOR_FIGURE_RE)
               for m in rx.finditer(body) if lv.href_is_upload(m.group(2)))

def sample(pid, use_buster):
    url = urls[pid]
    out=[]
    for k in range(N):
        u = url + ("?time()=%d%d" % (int(time.time()*1000), k) if use_buster else "")
        st, final, body, err = lv.fetch(u)
        out.append({
            "url": u, "final": final, "status": st,
            "bad": bad(body) if body else -1,
            "bytes": len(body),
            "param_kept": ("time()=" in final) if use_buster else None,
            "err": err,
        })
        time.sleep(0.06)
    return out

def run(pid):
    return {"id": pid, "plain": sample(pid, False), "buster": sample(pid, True)}

rows=[]
with cf.ThreadPoolExecutor(max_workers=5) as ex:
    futs={ex.submit(run,i):i for i in ids}
    for fut in cf.as_completed(futs):
        rows.append(fut.result())
rows.sort(key=lambda r:r["id"])

print("%-7s %-14s %-14s %-12s" % ("ID","plain stale","time() stale","param kept"))
for r in rows:
    ps=sum(1 for s in r["plain"] if s["bad"]>0)
    bs=sum(1 for s in r["buster"] if s["bad"]>0)
    kept=all(s["param_kept"] for s in r["buster"])
    print("%-7s %-14s %-14s %-12s" % (r["id"], "%d/%d"%(ps,N), "%d/%d"%(bs,N), kept))

json.dump(rows, open(os.path.join(HERE,"time-buster-test.json"),"w"), indent=2)
tp=sum(sum(1 for s in r["plain"] if s["bad"]>0) for r in rows)
tb=sum(sum(1 for s in r["buster"] if s["bad"]>0) for r in rows)
print("\nTOTAL stale samples: plain=%d/%d  time()=%d/%d" % (tp,len(rows)*N,tb,len(rows)*N))
print("IDs clean on all time() samples:", [r["id"] for r in rows if all(s["bad"]==0 for s in r["buster"])])
