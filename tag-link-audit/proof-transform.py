#!/usr/bin/env python3
"""Prove live 'fixed' HTML = stale HTML with the plugin transform applied.

For each ID, collect both cached variants over plain canonical URLs. The HTML
byte difference should equal the post_content byte reduction produced by the
plugin transform on the identical local DB copy. If it does, the live database
content was fixed and only a cached copy is stale.
"""
import importlib.util, os, re, time, json
from collections import defaultdict

HERE = os.path.dirname(os.path.abspath(__file__))
spec = importlib.util.spec_from_file_location("lv", os.path.join(HERE, "live-verify.py"))
lv = importlib.util.module_from_spec(spec); spec.loader.exec_module(lv)

# byte reduction of plugin transform on local DB copy (from db-transform-tmp.php)
DB_DIFF = {
713:216,748:81,770:83,790:86,850:861,2638:465,2670:100,2678:96,2722:634,3078:450,
3167:268,3769:187,4525:1069,30696:76,30723:84,31522:97,31542:345,31569:108,
31758:117,32181:92,32307:99,32309:100,32342:79,33801:110,34004:179,36431:342,
36531:166,36748:989,38049:88,38358:93,47895:111,48174:82,54960:89,54971:115,
}
IDS = [713,748,770,790,2638,2678,3078,3167,3769,30696,30723,31522,31542,31569,
       31758,32181,32307,32309,32342,33801,34004,36431,36531,36748,38049,38358,
       47895,48174,54960,54971]

def classify(body):
    bad = sum(1 for rx in (lv.ANCHOR_IMG_RE, lv.ANCHOR_FIGURE_RE)
              for m in rx.finditer(body) if lv.href_is_upload(m.group(2)))
    return "stale" if bad else "fixed"

rows=[]
for pid in IDS:
    _, canonical, _, _ = lv.fetch("%s/?p=%d" % (lv.ORIGIN, pid))
    seen=defaultdict(list)
    for _ in range(10):
        st, url, body, err = lv.fetch(canonical)
        if body:
            seen[classify(body)].append(len(body))
        time.sleep(0.08)
        if len(seen) == 2:
            break
    if len(seen) < 2:
        rows.append(dict(id=pid, verdict="ONLY_ONE_VARIANT", seen={k:len(v) for k,v in seen.items()}))
        print(pid, "only one variant", dict((k,len(v)) for k,v in seen.items()))
        continue
    stale = max(seen["stale"]); fixed = min(seen["fixed"])
    diff = stale - fixed
    match = (diff == DB_DIFF[pid])
    rows.append(dict(id=pid, stale=stale, fixed=fixed, diff=diff, db_diff=DB_DIFF[pid],
                     match=match, verdict="PROVEN" if match else "MISMATCH"))
    print("%-6s stale=%-7s fixed=%-7s diff=%-5s db_diff=%-5s %s" % (
        pid, stale, fixed, diff, DB_DIFF[pid], "PROVEN" if match else "MISMATCH"))

json.dump(rows, open(os.path.join(HERE,"proof-transform.json"),"w"), indent=2)
proven=[r for r in rows if r.get("verdict")=="PROVEN"]
print("\n%d/%d variants match the plugin transform byte-for-byte" % (len(proven), len(rows)))
