#!/usr/bin/env python3
"""Workspace overview ("World Map"): every workspace as a small preview. Super+Tab or three fingers down.
Click, tap, arrows + Enter or a number goes there; Esc closes; the last tile is a new workspace.
  overview.py          run in the background (i3 starts it)
  overview.py toggle   show or hide it (starts it if needed)
Hidden workspaces can't be photographed under X11, so each preview is how that workspace looked when last used.
Previews stay in memory. Nothing is captured while the screen is locked or nothing changes."""
import fcntl, math, os, re, signal, subprocess, sys, threading, time

LOCK = os.path.join(os.environ.get("XDG_RUNTIME_DIR", "/tmp"), "overview.lock")
show_now = "toggle" in sys.argv
lock = open(LOCK, "a+")
try:
    fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
except OSError:
    lock.seek(0)
    if show_now: os.kill(int(lock.read()), signal.SIGUSR1)
    sys.exit(0)
lock.truncate(0); lock.write(str(os.getpid())); lock.flush()

import cairo, gi
gi.__path__.append(os.path.expanduser("~/.local/lib/music-widget/gi"))     # see music-widget.py
gi.require_version("Gdk", "3.0"); gi.require_version("Gtk", "3.0"); gi.require_version("PangoCairo", "1.0")
from gi.repository import Gdk, GdkPixbuf, GLib, Gtk, Pango, PangoCairo
from workspaces import find, icon, msg

DOT = os.path.expanduser("~/.dotfiles-surface")
PREVIEW = 900                   # width previews are kept at
EVERY = 15                      # at most one capture per this many seconds while a workspace is in use
GAP, LABEL, PAD = 44, 70, 14    # between tiles, height of a tile's name, frame around the preview


def rgb(text): return tuple(int(text[i:i + 2], 16) / 255 for i in (0, 2, 4))


def windows(node):
    if node.get("window"): yield node
    for child in node.get("nodes", []) + node.get("floating_nodes", []): yield from windows(child)


def workspaces(node):
    if node.get("type") == "workspace": yield node
    for child in node.get("nodes", []): yield from workspaces(child)


class Overview(Gtk.Window):
    def __init__(self):
        super().__init__(type=Gtk.WindowType.POPUP)
        self.set_title("overview"); self.set_wmclass("overview", "overview")
        self.set_app_paintable(True)
        self.set_visual(self.get_screen().get_rgba_visual())
        self.add_events(Gdk.EventMask.BUTTON_PRESS_MASK | Gdk.EventMask.POINTER_MOTION_MASK | Gdk.EventMask.KEY_PRESS_MASK)
        self.connect("draw", self.on_draw)
        self.connect("key-press-event", self.on_key)
        self.connect("button-press-event", self.on_click)
        self.connect("motion-notify-event", self.on_motion)
        self.previews, self.tiles, self.selected = {}, [], 0
        self.pending, self.captured = 0, 0.0
        self.hand = GdkPixbuf.Pixbuf.new_from_file(f"{DOT}/eww/assets/hand.png")
        GLib.unix_signal_add(GLib.PRIORITY_DEFAULT, signal.SIGUSR1, self.toggle)
        threading.Thread(target=self.watch, daemon=True).start()
        self.soon(1000)

    # ---- previews
    def watch(self):
        while True:
            p = subprocess.Popen(["i3-msg", "-t", "subscribe", "-m", '["workspace","window"]'],
                                 stdout=subprocess.PIPE, text=True)
            for line in p.stdout:
                # a fresh look soon after a switch, otherwise now and then while things change
                GLib.idle_add(self.soon, 700 if line.startswith('{"change":"focus","current"') else None)
            time.sleep(1)       # i3 restarted

    def soon(self, delay=None):
        if delay is None:
            if self.pending: return
            delay = max(1500, int((self.captured + EVERY - time.monotonic()) * 1000))
        if self.pending: GLib.source_remove(self.pending)
        self.pending = GLib.timeout_add(delay, self.capture)

    def capture(self):
        self.pending = 0
        if self.get_visible() or subprocess.run(["pgrep", "-x", "i3lock|i3lock-color|rofi"], stdout=subprocess.DEVNULL).returncode == 0:
            return False
        root = Gdk.get_default_root_window()
        for ws in msg("get_workspaces"):
            r = ws["rect"]
            if not ws["visible"] or not r["width"]: continue
            shot = Gdk.pixbuf_get_from_window(root, r["x"], r["y"], r["width"], r["height"])
            if shot:
                self.previews[ws["name"]] = shot.scale_simple(PREVIEW, PREVIEW * r["height"] // r["width"], GdkPixbuf.InterpType.BILINEAR)
        self.captured = time.monotonic()
        return False

    # ---- show and hide
    def toggle(self, *_):
        if self.get_visible(): self.close()
        else: self.open()
        return True

    def open(self):
        self.capture()
        text = open(f"{DOT}/eww/colors.scss").read()
        self.c = {k: rgb(v) for k, v in re.findall(r"\$([\w-]+): #([0-9a-fA-F]{6})", text)}
        self.ff = '$look: "ff"' in text
        spaces, tree = msg("get_workspaces"), msg("get_tree")
        icons, nodes = find(tree, {}), {n["id"]: n for n in workspaces(tree)}
        self.previews = {k: v for k, v in self.previews.items() if k in {w["name"] for w in spaces}}
        self.tiles = [dict(name=w["name"], go=f'workspace "{w["name"]}"', icons=" ".join(icons.get(w["id"], [])),
                           rect=w["rect"], windows=list(windows(nodes[w["id"]]))) for w in spaces]
        free = next((n for n in range(1, 11) if n not in {w["num"] for w in spaces}), None)
        if free: self.tiles.append(dict(name=str(free), go=f"workspace number {free}", new=True, icons="", windows=[]))
        self.selected = next((i for i, w in enumerate(spaces) if w["focused"]), 0)
        here = next(o["rect"] for o in msg("get_outputs") if o["name"] == spaces[self.selected]["output"])
        self.place(here)
        self.move(here["x"], here["y"]); self.resize(here["width"], here["height"])
        self.show_all()
        self.grab_tries = 0
        GLib.timeout_add(20, self.grab)

    def grab(self):     # the shortcut's own key grab lasts until the keys are let go, so keep trying
        if not self.get_visible(): return False
        seat = self.get_display().get_default_seat()
        if seat.grab(self.get_window(), Gdk.SeatCapabilities.ALL, True, None, None, None) == Gdk.GrabStatus.SUCCESS: return False
        self.grab_tries += 1
        if self.grab_tries > 100: self.close(); return False     # never stay up without a way to close it
        return True

    def close(self):
        self.get_display().get_default_seat().ungrab()
        self.hide()
        self.tiles = []

    def go(self, i):
        if not 0 <= i < len(self.tiles): return
        command = self.tiles[i]["go"]
        self.close()
        subprocess.run(["i3-msg", "-q", command])

    def place(self, screen):
        """Pick the number of columns that gives the biggest tiles, and centre the grid."""
        W, H, n = screen["width"], screen["height"], len(self.tiles)
        top, ratio, best = 190, screen["height"] / screen["width"], (0, 1)
        for cols in range(1, n + 1):
            rows = math.ceil(n / cols)
            w = min((W - GAP * (cols + 1)) / cols, ((H - top - GAP * (rows + 1)) / rows - LABEL - PAD) / ratio + 2 * PAD, W * 0.42)
            best = max(best, (w, cols))
        w, self.cols = best
        h = (w - 2 * PAD) * ratio + LABEL + PAD
        rows = math.ceil(n / self.cols)
        y0 = top + (H - top - rows * h - (rows - 1) * GAP) / 2 - GAP / 2
        for i, t in enumerate(self.tiles):
            row, col = divmod(i, self.cols)
            count = min(self.cols, n - row * self.cols)
            x0 = (W - count * w - (count - 1) * GAP) / 2
            t["box"] = (round(x0 + col * (w + GAP)), round(y0 + row * (h + GAP)), round(w), round(h))

    # ---- input
    def at(self, e):
        return next((i for i, t in enumerate(self.tiles) if t["box"][0] <= e.x <= t["box"][0] + t["box"][2]
                     and t["box"][1] <= e.y <= t["box"][1] + t["box"][3]), None)

    def on_click(self, _, e):
        i = self.at(e)
        self.close() if i is None else self.go(i)

    def on_motion(self, _, e):
        i = self.at(e)
        if i is not None and i != self.selected: self.select(i)

    def select(self, i):
        self.selected = max(0, min(len(self.tiles) - 1, i)); self.queue_draw()

    def on_key(self, _, e):
        key = Gdk.keyval_name(e.keyval)
        step = {"Left": -1, "Right": 1, "Up": -self.cols, "Down": self.cols, "Tab": 1, "ISO_Left_Tab": -1}.get(key)
        if key == "Escape": self.close()
        elif key in ("Return", "KP_Enter", "space"): self.go(self.selected)
        elif key in ("Tab", "ISO_Left_Tab"): self.select((self.selected + step) % len(self.tiles))
        elif step: self.select(self.selected + step)
        elif key in list("1234567890"):
            number = "10" if key == "0" else key
            self.go(next((i for i, t in enumerate(self.tiles) if t["name"].split(":")[0] == number), -1))
        return True

    # ---- drawing
    def on_draw(self, _, cr):
        cr.set_operator(cairo.OPERATOR_SOURCE); cr.set_source_rgba(*self.c["bg-dark"], 0.78); cr.paint()
        cr.set_operator(cairo.OPERATOR_OVER)
        W = self.get_allocated_width()
        w = 420
        self.panel(cr, (W - w) / 2, 56, w, 92, False)
        self.text(cr, "World Map" if self.ff else "Workspaces", 46, (W - w) / 2, 56, w, 92, "yellow" if self.ff else "accent-alt", centre=True)
        for i, t in enumerate(self.tiles): self.tile(cr, t, i == self.selected)
        return True

    def tile(self, cr, t, on):
        x, y, w, h = t["box"]
        self.panel(cr, x, y, w, h, on)
        left, colour = x + 24, ("yellow" if self.ff else "accent-alt") if on else "fg"
        if self.ff:
            if on:
                Gdk.cairo_set_source_pixbuf(cr, self.hand, left - 4, y + (LABEL - 36) / 2 + 2); cr.paint()
            left += 72
        used = self.text(cr, "New" if t.get("new") else t["name"], 40, left, y + 2, 120, LABEL, colour)
        self.text(cr, t["icons"], 34, left + used + 22, y + 2, w - (left - x) - used - 40, LABEL, colour if on else "fg-dim", icons=True)
        px, py, pw, ph = x + PAD, y + LABEL, w - 2 * PAD, h - LABEL - PAD
        cr.save()
        self.rounded(cr, px, py, pw, ph, 8); cr.clip()
        cr.set_source_rgb(*self.c["bg-dark"]); cr.paint()
        shot = self.previews.get(t["name"])
        if t.get("new"):
            self.text(cr, "+", 120, px, py, pw, ph, colour, centre=True)
        elif shot:
            cr.translate(px, py); cr.scale(pw / shot.get_width(), ph / shot.get_height())
            Gdk.cairo_set_source_pixbuf(cr, shot, 0, 0); cr.paint()
        else:           # not visited since the overview started: draw its windows as boxes
            r = t["rect"]
            for n in t["windows"]:
                q, s = n["rect"], pw / r["width"]
                bx, by, bw, bh = px + (q["x"] - r["x"]) * s, py + (q["y"] - r["y"]) * s, q["width"] * s, q["height"] * s
                self.rounded(cr, bx + 4, by + 4, bw - 8, bh - 8, 6)
                cr.set_source_rgb(*self.c["surface0"]); cr.fill()
                self.text(cr, icon((n.get("window_properties") or {}).get("class", "")), 70, bx, by, bw, bh, "fg-dim", centre=True, icons=True)
        cr.restore()

    def panel(self, cr, x, y, w, h, on):
        if not self.ff:
            self.rounded(cr, x, y, w, h, 18); cr.set_source_rgb(*self.c["bg"]); cr.fill_preserve()
            cr.set_source_rgb(*self.c["accent" if on else "surface1"]); cr.set_line_width(4); cr.stroke()
            return
        grad = cairo.LinearGradient(x, y, x + w * 0.6, y + h)
        for stop, c in (0, "3f7178"), (0.55, "1f4249"), (1, "12262b"): grad.add_color_stop_rgb(stop, *rgb(c))
        self.rounded(cr, x - 3, y - 3, w + 6, h + 6, 19); cr.set_source_rgb(*self.c["bg-dark"]); cr.fill()
        self.rounded(cr, x + 2, y + 2, w - 4, h - 4, 15); cr.set_source(grad); cr.fill_preserve()
        cr.set_source_rgb(*self.c["yellow" if on else "fg"]); cr.set_line_width(4); cr.stroke()

    def rounded(self, cr, x, y, w, h, r):
        cr.new_sub_path()
        for cx, cy, q in ((x + w - r, y + r, -1), (x + w - r, y + h - r, 0), (x + r, y + h - r, 1), (x + r, y + r, 2)):
            cr.arc(cx, cy, r, q * math.pi / 2, (q + 1) * math.pi / 2)
        cr.close_path()

    def text(self, cr, s, px, x, y, w, h, colour, centre=False, icons=False):
        """Draw s vertically centred in the box; returns its width."""
        pixel = self.ff and not icons
        font = Pango.FontDescription("JetBrainsMono Nerd Font")
        if pixel: font.set_family("Jersey 10")
        font.set_absolute_size(px * (1.25 if pixel else 0.85) * Pango.SCALE)
        lay = PangoCairo.create_layout(cr)
        lay.set_font_description(font); lay.set_ellipsize(Pango.EllipsizeMode.END)
        lay.set_width(int(max(w, 10) * Pango.SCALE))
        if centre: lay.set_alignment(Pango.Alignment.CENTER)
        lay.set_text(s, -1)
        tw, th = lay.get_pixel_size()
        y += (h - th) / 2
        for dx, c in ((3, "bg-dark"), (0, colour)) if pixel else ((0, colour),):
            cr.move_to(x + dx, y + dx); cr.set_source_rgb(*self.c[c]); PangoCairo.show_layout(cr, lay)
        return tw


overview = Overview()
if show_now: GLib.timeout_add(300, lambda: overview.open())
Gtk.main()
