#!/usr/bin/env python3
"""Terminal greeting as a Final Fantasy character sheet (.bashrc runs it instead of fastfetch when LOOK="ff").
HP = battery, MP = free memory, Limit = processor load. The portrait uses kitty's graphics, so kitty only."""
import base64, json, os, shutil, subprocess

DOT = os.path.expanduser("~/.dotfiles-surface")
TOP, MID, END = (0x3f, 0x71, 0x78), (0x1f, 0x42, 0x49), (0x12, 0x26, 0x2b)
FG, DIM, YELLOW, AQUA = "ebdbb2", "a89984", "fabd2f", "8ec07c"
GREEN, BLUE, ORANGE, RED, DARK = "b8bb26", "83a598", "fe8019", "fb4934", "1d2021"
PORTRAIT = (18, 8)      # cells


def ink(c, text): return f"\x1b[38;2;{int(c[:2], 16)};{int(c[2:4], 16)};{int(c[4:], 16)}m{text}"


def read(path, default="0"):
    try: return open(path).read().strip()
    except OSError: return default


def gauge(part, colour, cells=16):
    part = max(0.0, min(1.0, part)); full = round(part * cells)
    return [(colour, "━" * full), (DARK, "━" * (cells - full))]


def row(name, value, *rest): return [(AQUA, f"{name:<9}"), (FG, f"{value:<12}"), *rest]


hero = json.loads(subprocess.run([f"{DOT}/eww/scripts/status.sh"], capture_output=True, text=True).stdout or "{}")
mem = {k: int(v.split()[0]) / 1048576 for k, v in (l.split(":") for l in open("/proc/meminfo"))}
hp, load = int(read("/sys/class/power_supply/BAT1/capacity", "100")), os.getloadavg()[0] / os.cpu_count()
lines = [
    [(FG, f"{hero.get('name', ''):<12}"), (AQUA, "LV "), (FG, hero.get("lv", "1")), (DIM, "   Ubuntu Knight")],
    [],
    row("HP", f"{hp}/100", *gauge(hp / 100, RED if hp <= 15 else GREEN)),
    row("MP", f"{mem['MemAvailable']:.1f}/{mem['MemTotal']:.1f}", *gauge(mem["MemAvailable"] / mem["MemTotal"], BLUE)),
    row("Limit", f"{load * 100:.0f}%", *gauge(load, ORANGE)),
    [],
    [(AQUA, "Weapon   "), (FG, "Neovim      "), (AQUA, "Time  "), (FG, hero.get("time", ""))],
    [(AQUA, "Armor    "), (FG, "tmux        "), (AQUA, "Gil   "), (FG, hero.get("gil", "") + " GB")],
    [(AQUA, "Relic    "), (FG, "Claude Code "), (AQUA, "World "), (FG, "Linux " + os.uname().release.split("-")[0])],
]

columns = shutil.get_terminal_size().columns
left = PORTRAIT[0] + 5 if columns >= 72 else 3
width = left + 43
if columns < width + 2: raise SystemExit
out = [" " + ink(FG, "╭" + "─" * (width - 2) + "╮")]
for i, line in enumerate([[]] + lines + [[]]):
    t = i / (len(lines) + 1)
    a, b, t = (TOP, MID, t / 0.55) if t < 0.55 else (MID, END, (t - 0.55) / 0.45)
    back = "\x1b[48;2;" + ";".join(str(round(p + (q - p) * t)) for p, q in zip(a, b)) + "m"
    used = left - 1 + sum(len(s) for _, s in line)
    body = " " * (left - 1) + "".join(ink(c, s) for c, s in line) + " " * max(0, width - 2 - used)
    out.append(" " + ink(FG, "│") + back + body + "\x1b[49m" + ink(FG, "│"))
out.append(" " + ink(FG, "╰" + "─" * (width - 2) + "╯") + "\x1b[0m")
print("\n" + "\n".join(out))
logo = f"{DOT}/fastfetch/logo.png"
if left > 3 and os.path.exists(logo):       # back up into the box, draw the picture there, and return
    up = len(out) - 2
    print(f"\x1b[{up}A\x1b[5G\x1b_Ga=T,f=100,t=f,q=2,C=1,c={PORTRAIT[0]},r={PORTRAIT[1]};{base64.b64encode(logo.encode()).decode()}\x1b\\\x1b[{up}B\r", end="")
