#!/bin/bash
# One-time setup for the extras the rice uses beyond plain Ubuntu packages:
#   - playerctl (media keys + bar)
#   - touchegg 2.x from GitHub (touch gestures; Ubuntu only ships the 2012 version 1.1)
#   - i3lock-color  -> ~/.local/bin/i3lock-color   (themed lock screen)
#   - eww (X11 build) -> ~/.local/bin/eww          (widgets)
# Asks for your password once, for apt. Builds take ~5-10 minutes (mostly eww).
set -euo pipefail

SRC="$HOME/.local/src"
BIN="$HOME/.local/bin"
mkdir -p "$SRC" "$BIN"

echo "==> Installing packages (needs sudo)"
sudo apt-get install -y \
    playerctl \
    libgtk-3-dev libdbusmenu-gtk3-dev \
    autoconf automake gcc make pkg-config libpam0g-dev libcairo2-dev libfontconfig1-dev \
    libxcb-composite0-dev libev-dev libx11-xcb-dev libxcb-xkb-dev libxcb-xinerama0-dev \
    libxcb-randr0-dev libxcb-image0-dev libxcb-util-dev libxcb-xrm-dev libxkbcommon-dev \
    libxkbcommon-x11-dev libjpeg-dev libgif-dev

fetch() {  # fetch <dir> <url>: clone, or update an existing clone
    if [ -d "$SRC/$1/.git" ]; then git -C "$SRC/$1" pull -q --ff-only; else git clone -q --depth 1 "$2" "$SRC/$1"; fi
}

echo "==> Building i3lock-color"
fetch i3lock-color https://github.com/Raymo111/i3lock-color
(
    cd "$SRC/i3lock-color"
    git tag -f local-build >/dev/null   # a tag makes it a non-debug build
    ./build.sh >/dev/null
    install -m 755 build/i3lock "$BIN/i3lock-color"
)
"$BIN/i3lock-color" --version

echo "==> Building eww (X11 only; this is the slow part)"
fetch eww https://github.com/elkowar/eww
(
    cd "$SRC/eww"
    cargo build --release --no-default-features --features x11
    install -m 755 target/release/eww "$BIN/eww"
)
"$BIN/eww" --version

echo "==> Installing touchegg 2.0.18 (gestures)"
curl -sL -o "$SRC/touchegg_2.0.18_amd64.deb" \
    https://github.com/JoseExposito/touchegg/releases/download/2.0.18/touchegg_2.0.18_amd64.deb
sudo apt-get install -y "$SRC/touchegg_2.0.18_amd64.deb"
sudo systemctl enable --now touchegg.service

echo
echo "All done. Tell Claude it finished."
