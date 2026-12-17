#!/usr/bin/env python3
"""Now-playing info for eww as one JSON object per line (deflisten).
Follows any MPRIS player through playerctl; downloads remote album art to a cache."""
import hashlib, json, os, subprocess, urllib.request

CACHE = os.path.expanduser("~/.cache/eww/art")
EMPTY = {"status": "", "title": "", "artist": "", "art": ""}
os.makedirs(CACHE, exist_ok=True)

def art_path(url):
    if url.startswith("file://"):
        return url[len("file://"):]
    if url.startswith(("http://", "https://")):
        path = os.path.join(CACHE, hashlib.sha1(url.encode()).hexdigest() + ".jpg")
        if not os.path.exists(path):
            try:
                with urllib.request.urlopen(url, timeout=5) as r, open(path, "wb") as f:
                    f.write(r.read())
            except OSError:
                return ""
        return path
    return ""

print(json.dumps(EMPTY), flush=True)
fmt = "{{status}}\t{{title}}\t{{artist}}\t{{mpris:artUrl}}"
proc = subprocess.Popen(["playerctl", "--follow", "metadata", "--format", fmt],
                        stdout=subprocess.PIPE, text=True, stderr=subprocess.DEVNULL)
for line in proc.stdout:
    parts = line.rstrip("\n").split("\t")
    if len(parts) < 4 or parts[0] not in ("Playing", "Paused"):
        print(json.dumps(EMPTY), flush=True)
        continue
    status, title, artist, art = parts[:4]
    print(json.dumps({"status": status, "title": title, "artist": artist, "art": art_path(art)}), flush=True)
