#!/usr/bin/env python3
"""dunst's notification history as a JSON list for the control centre."""
import html, json, re, subprocess, time


def age(stamp):         # dunst stamps are microseconds since boot
    s = max(0, time.clock_gettime(time.CLOCK_BOOTTIME) - stamp / 1e6)
    return "now" if s < 60 else f"{int(s // 60)}m" if s < 3600 else f"{int(s // 3600)}h" if s < 86400 else f"{int(s // 86400)}d"


def clean(text):
    return " ".join(html.unescape(re.sub(r"</?[a-zA-Z][^>]*>", "", text)).split())


try:
    raw = json.loads(subprocess.run(["dunstctl", "history"], capture_output=True, text=True, timeout=2).stdout)["data"][0]
except (ValueError, KeyError, IndexError, OSError, subprocess.TimeoutExpired):
    raw = []
get = lambda n, key: n.get(key, {}).get("data", "")
print(json.dumps([{"id": int(get(n, "id")), "title": clean(get(n, "summary")) or get(n, "appname"), "body": clean(get(n, "body")),
                   "age": age(get(n, "timestamp"))} for n in raw[:20]]))
