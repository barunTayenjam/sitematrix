#!/usr/bin/env python3
"""Inspect where residual image-resource links appear on flagged live pages."""
import re, sys, urllib.request, urllib.error

ORIGIN = "https://www.grazitti.com"
UA = "Mozilla/5.0 (compatible; GrazittiLiveVerify/1.0)"
RES_EXT = r"jpe?g|png|gif|webp|svg|bmp|ico|avif|tiff?"
UPLOAD_RE = re.compile(r"/wp-content/uploads/.+\.(?:" + RES_EXT + r")(?:\?[^\"']*)?$", re.I)
ANCHOR_RE = re.compile(r"<a\s[^>]*\bhref\s*=\s*([\"'])([^\"']+)\1[^>]*>((?:(?!</a>).)*?(?:<img\s|<figure\b)(?:(?!</a>).)*?)</a>", re.I | re.S)
LINKDEST_RE = re.compile(r'.{120}"linkDestination"\s*:\s*"(?:media|file)".{120}', re.I | re.S)

def fetch(pid):
    req = urllib.request.Request("%s/?p=%d" % (ORIGIN, pid), headers={"User-Agent": UA})
    with urllib.request.urlopen(req, timeout=45) as r:
        return r.read().decode("utf-8", "replace"), r.geturl()

def ancestor_info(body, pos):
    prefix = body[:pos]
    # crude: find nearest opening tags with class attributes before position
    tags = re.findall(r'<(\w+)\b[^>]*\bclass\s*=\s*([\"\'])([^\"\']*)\2[^>]*>', prefix, re.I)
    return tags[-6:]

for pid in [int(x) for x in sys.argv[1:]]:
    body, url = fetch(pid)
    print("\n" + "=" * 90)
    print("ID", pid, url, "bytes", len(body))
    print("-- ANCHOR-IMG/FIGURE matches --")
    for m in ANCHOR_RE.finditer(body):
        if not UPLOAD_RE.search(m.group(2)):
            continue
        print("  href:", m.group(2)[:140])
        print("  html:", re.sub(r"\s+", " ", m.group(0))[:300])
        print("  ancestors:", ancestor_info(body, m.start()))
    print("-- linkDestination media|file matches --")
    for m in LINKDEST_RE.finditer(body):
        print("  ...", re.sub(r"\s+", " ", m.group(0))[:300])
