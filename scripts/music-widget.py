#!/usr/bin/env python3
"""Music card on the wallpaper (bottom-right): album art, song, and lines moving with the music (cava).
Styles: waves, bars, ring (round album art with the music around it). Switch with scripts/music-widget.sh.
Hidden when no player is open and nothing is playing. The animation stops on workspaces with tiled windows, to save battery."""
import fcntl, json, math, os, re, signal, subprocess, sys, threading
import cairo, gi
# python3-gi-cairo, if it is only unpacked in the home folder rather than installed with apt
gi.__path__.append(os.path.expanduser("~/.local/lib/music-widget/gi"))
gi.require_version("Gdk", "3.0"); gi.require_version("Gtk", "3.0"); gi.require_version("PangoCairo", "1.0")
from gi.repository import Gdk, GdkPixbuf, GLib, Gtk, Pango, PangoCairo

DOT = os.path.expanduser("~/.dotfiles-surface")
STATE = os.path.join(os.environ.get("XDG_STATE_HOME", os.path.expanduser("~/.local/state")), "music-widget-style")
CAVA_CONF = os.environ.get("CAVA_CONF", f"{DOT}/cava/desktop.conf")
BAR = 77            # polybar's height
N = 40
CARD_W, CARD_H, MARGIN = 900, 320, 70     # size, and distance from the screen edge and bar
PAD = 36

lock = open(os.path.join(os.environ.get("XDG_RUNTIME_DIR", "/tmp"), "music-widget.lock"), "w")
try: fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
except OSError: sys.exit(0)


class Widget(Gtk.Window):
    def __init__(self):
        super().__init__(type=Gtk.WindowType.POPUP)
        self.set_title("music-widget")
        self.set_wmclass("music-widget", "music-widget")
        self.set_type_hint(Gdk.WindowTypeHint.DESKTOP)
        self.set_app_paintable(True)
        self.set_accept_focus(False)
        self.set_visual(self.get_screen().get_rgba_visual())
        self.levels, self.target = [0.0] * N, [0.0] * N
        self.phase, self.ticking, self.cava = 0.0, False, None
        self.song, self.art, self.art_path = {}, None, None
        self.procs = []
        self.connect("draw", self.on_draw)
        self.get_screen().connect("size-changed", lambda *_: self.place())
        self.configure()
        self.show_all()
        self.get_window().set_pass_through(True)   # clicks pass through
        self.get_window().lower()
        GLib.unix_signal_add(GLib.PRIORITY_DEFAULT, signal.SIGUSR1, self.configure)
        for s in (signal.SIGTERM, signal.SIGINT):
            GLib.unix_signal_add(GLib.PRIORITY_DEFAULT, s, self.quit)
        threading.Thread(target=self.watch_song, daemon=True).start()
        threading.Thread(target=self.watch_i3, daemon=True).start()

    # ---- settings
    def configure(self, *_):
        try: self.style = open(STATE).read().strip()
        except OSError: self.style = "waves"
        if self.style == "off": self.quit()
        text = open(f"{DOT}/eww/colors.scss").read()
        self.c = {k: tuple(int(v[i:i + 2], 16) / 255 for i in (0, 2, 4))
                  for k, v in re.findall(r"\$([\w-]+): #([0-9a-fA-F]{6})", text)}
        self.ff = '$look: "ff"' in text      # Final Fantasy menu box and font
        self.place()
        return True

    def place(self):
        g = Gdk.Display.get_default().get_monitor(0).get_geometry()
        w, h = CARD_W, CARD_H
        x, y = g.x + g.width - w - MARGIN, g.y + g.height - BAR - h - MARGIN
        self.w, self.h = w, h
        self.move(x, y); self.resize(w, h)
        if self.get_window(): self.get_window().lower()
        self.queue_draw()

    def quit(self, *_):
        self.stop_cava()
        for p in self.procs: p.terminate()
        os._exit(0)

    # ---- audio levels
    def start_cava(self):
        if self.cava: return
        self.cava = subprocess.Popen(["cava", "-p", CAVA_CONF], stdout=subprocess.PIPE,
                                     stderr=subprocess.DEVNULL, text=True)
        threading.Thread(target=self.read_cava, args=(self.cava,), daemon=True).start()

    def stop_cava(self):
        if self.cava:
            self.cava.terminate(); self.cava.wait(); self.cava = None
        self.target = [0.0] * N

    def read_cava(self, proc):
        for line in proc.stdout:
            v = [int(x) / 1000 for x in line.strip().split(";") if x.isdigit()]
            if len(v) == N: GLib.idle_add(self.on_levels, proc, v)

    def on_levels(self, proc, v):
        if proc is not self.cava: return
        self.target = v
        if not self.ticking and max(v) > 0.01:
            self.ticking = True
            GLib.timeout_add(33, self.tick)

    def tick(self):
        self.phase += 0.09
        self.levels = [a + (b - a) * (0.55 if b > a else 0.22) for a, b in zip(self.levels, self.target)]
        if max(self.levels) < 0.004 and max(self.target) < 0.01:
            self.levels = [0.0] * N
            self.ticking = False
        self.queue_draw()
        return self.ticking

    # ---- is the wallpaper visible?
    def watch_i3(self):
        def msg(*a): return subprocess.run(["i3-msg", *a], capture_output=True, text=True).stdout
        def check():
            try:
                names = {w["name"] for w in json.loads(msg("-t", "get_workspaces")) if w["visible"]}
                tree = json.loads(msg("-t", "get_tree"))
            except ValueError: return
            busy, stack = False, [tree]
            while stack:
                n = stack.pop()
                if n["type"] == "workspace":
                    busy |= n["name"] in names and bool(n["nodes"])
                else: stack += n["nodes"]
            GLib.idle_add(self.stop_cava if busy else self.start_cava)
        check()
        while True:     # i3-msg ends when i3 restarts in place; subscribe again
            p = subprocess.Popen(["i3-msg", "-t", "subscribe", "-m", '["workspace","window"]'],
                                 stdout=subprocess.PIPE, text=True)
            self.procs = [q for q in self.procs if q.poll() is None] + [p]
            for line in p.stdout:
                if '"change":"title"' not in line: check()
            threading.Event().wait(1)
            check()

    # ---- song
    def watch_song(self):
        p = subprocess.Popen([f"{DOT}/eww/scripts/music.py"], stdout=subprocess.PIPE, text=True)
        self.procs.append(p)
        for line in p.stdout: GLib.idle_add(self.on_song, json.loads(line))

    def on_song(self, song):
        self.song = song
        if song["art"] != self.art_path:
            self.art_path, self.art = song["art"], None
            try:
                if song["art"]: self.art = GdkPixbuf.Pixbuf.new_from_file_at_scale(song["art"], 300, 300, False)
            except GLib.Error: pass
        self.queue_draw()

    # ---- drawing
    def on_draw(self, _, cr):
        cr.set_operator(cairo.OPERATOR_SOURCE); cr.set_source_rgba(0, 0, 0, 0); cr.paint()
        cr.set_operator(cairo.OPERATOR_OVER)
        if not self.song.get("status") and max(self.levels) <= 0: return True
        cr.set_line_cap(cairo.LINE_CAP_ROUND); cr.set_line_join(cairo.LINE_JOIN_ROUND)
        if self.ff:
            grad = cairo.LinearGradient(0, 0, self.w * 0.6, self.h)
            for at, c in (0, "3f7178"), (0.55, "1f4249"), (1, "12262b"):
                grad.add_color_stop_rgb(at, *(int(c[i:i + 2], 16) / 255 for i in (0, 2, 4)))
            self.rounded(cr, 3, 3, self.w - 6, self.h - 6, 18)
            cr.set_source(grad); cr.fill_preserve()
            cr.set_source_rgb(*self.c["bg-dark"]); cr.set_line_width(6); cr.stroke()
            self.rounded(cr, 7, 7, self.w - 14, self.h - 14, 15)
            cr.set_source_rgb(*self.c["fg"]); cr.set_line_width(4); cr.stroke()
        else:
            self.rounded(cr, 1, 1, self.w - 2, self.h - 2, 30)
            cr.set_source_rgba(*self.c["bg-dark"], 0.82); cr.fill_preserve()
            cr.set_source_rgba(*self.c["accent-alt"], 0.35); cr.set_line_width(2); cr.stroke()
        size = self.h - 2 * PAD
        title = self.song.get("title") or "Playing"
        artist = self.song.get("artist", "")
        x = PAD + size + PAD
        w = self.w - x - PAD
        if self.style == "ring":
            self.ring(cr, PAD + size / 2, self.h / 2)
            self.text(cr, title, 38, x, 100, w, "fg", True)
            self.text(cr, artist, 28, x, 164, w, "fg-dim")
            return True
        self.cover(cr, PAD, PAD, size, 20)
        self.text(cr, title, 34, x, PAD - 4, w, "fg", True)
        self.text(cr, artist, 25, x, PAD + 46, w, "fg-dim")
        top = PAD + 94
        cr.save(); cr.translate(x, top); cr.rectangle(0, 0, w, self.h - top - PAD + 8); cr.clip()
        (self.bars if self.style == "bars" else self.waves)(cr, w, self.h - top - PAD)
        cr.restore()
        return True

    def rounded(self, cr, x, y, w, h, r):
        cr.new_sub_path()
        for cx, cy, q in ((x + w - r, y + r, -1), (x + w - r, y + h - r, 0), (x + r, y + h - r, 1), (x + r, y + r, 2)):
            cr.arc(cx, cy, r, q * math.pi / 2, (q + 1) * math.pi / 2)
        cr.close_path()

    def cover(self, cr, x, y, size, radius):
        cr.save()
        self.rounded(cr, x, y, size, size, radius); cr.clip()
        cr.set_source_rgba(*self.c["fg"], 0.08); cr.paint()
        if self.art:
            cr.translate(x, y); cr.scale(size / 300, size / 300)
            Gdk.cairo_set_source_pixbuf(cr, self.art, 0, 0); cr.paint()
        cr.restore()
        if not self.art:
            px = size * 0.45
            self.text(cr, "󰝚", px, x, y + size / 2 - px * 0.66, size, "accent-alt", align=Pango.Alignment.CENTER)

    def level(self, t):     # smooth level at 0..1 across the bars
        p = max(0, min(N - 1, t * (N - 1))); i = min(int(p), N - 2); f = p - i
        f = f * f * (3 - 2 * f)
        return self.levels[i] * (1 - f) + self.levels[i + 1] * f

    def waves(self, cr, w, h):
        mid, amp, steps = h / 2, h * 0.48, 160
        # each line follows the music, with its own ripple and speed
        for name, ripple, speed, size, width, alpha in (
                ("purple", 9, -0.7, 0.55, 3, 0.5), ("aqua", 13, 1.3, 0.65, 3, 0.6),
                ("yellow", 7, -1.1, 0.8, 3.5, 0.8), ("accent-alt", 11, 1.0, 1.0, 4, 1)):
            for k in range(steps + 1):
                t = k / steps
                # bass in the middle, treble towards both ends
                e = self.level(abs(t - 0.5) * 1.8) * math.sin(math.pi * t) ** 0.6
                cr.line_to(t * w, mid + amp * size * e * math.sin(t * ripple * math.pi + self.phase * speed))
            grad = cairo.LinearGradient(0, 0, w, 0)
            for stop, v in ((0, 0.15), (0.12, 1), (0.88, 1), (1, 0.15)):
                grad.add_color_stop_rgba(stop, *self.c[name], v * alpha)
            cr.set_source(grad); cr.set_line_width(width); cr.stroke()

    def bars(self, cr, w, h):
        gap = w / N
        grad = cairo.LinearGradient(0, h, 0, 0)
        for stop, name in ((0, "accent"), (0.6, "accent-alt"), (1, "red")):
            grad.add_color_stop_rgba(stop, *self.c[name], 1)
        cr.set_source(grad); cr.set_line_width(gap * 0.55)
        for k in range(N):
            v = self.level(abs((k + 0.5) / N - 0.5) * 2)     # bass in the middle
            x = gap * (k + 0.5)
            cr.move_to(x, h - 4); cr.line_to(x, h - 5 - v * (h - 12))
        cr.stroke()

    def ring(self, cr, cx, cy):
        r, reach, count = 84, 46, N * 2
        cr.set_line_width(4.5)
        for k in range(count):
            v = self.levels[k if k < N else count - 1 - k]
            t = math.pi / 2 + 2 * math.pi * (k + 0.5) / count
            mix = k / N if k < N else 2 - k / N
            p, q = self.c["accent-alt"], self.c["yellow"]
            cr.set_source_rgba(*(m * (1 - mix) + n * mix for m, n in zip(p, q)), 0.95)
            r1, r2 = r + 10, r + 11 + v * reach
            cr.move_to(cx + r1 * math.cos(t), cy + r1 * math.sin(t))
            cr.line_to(cx + r2 * math.cos(t), cy + r2 * math.sin(t)); cr.stroke()
        self.cover(cr, cx - r, cy - r, 2 * r, r)

    def text(self, cr, s, px, x, y, w, colour, bold=False, align=Pango.Alignment.LEFT):
        if not s: return
        if self.ff: px = int(px * 1.3)       # the pixel font is small for its size
        font = Pango.FontDescription(f"JetBrainsMono Nerd Font {'Bold' if bold and not self.ff else ''}")
        if self.ff: font.set_family("Jersey 10")     # in a description string the 10 would be read as a size
        font.set_absolute_size(px * Pango.SCALE)
        lay = PangoCairo.create_layout(cr)
        lay.set_font_description(font); lay.set_alignment(align)
        lay.set_width(int(w * Pango.SCALE)); lay.set_ellipsize(Pango.EllipsizeMode.END)
        lay.set_text(s, -1)
        cr.move_to(x, y); cr.set_source_rgba(*self.c[colour], 1)
        PangoCairo.show_layout(cr, lay)


Widget()
Gtk.main()
