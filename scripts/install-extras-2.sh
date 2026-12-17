#!/bin/bash
# Second batch of extras (app level; nothing here touches login or boot):
#   - gromit-mpx (draw on screen), cava (visualiser), maim+slop (screenshots), qalc (calculator)
#   - picom v13 with animations -> ~/.local/bin/picom
#   - wallust (themes from wallpapers) -> ~/.cargo/bin/wallust
#   - greenclip (clipboard history) -> ~/.local/bin/greenclip
# Asks for your password once, for apt. Takes a few minutes.
set -euo pipefail

SRC="$HOME/.local/src"
BIN="$HOME/.local/bin"
mkdir -p "$SRC" "$BIN"

echo "==> Installing packages (needs sudo)"
sudo apt-get install -y \
    gromit-mpx cava maim slop qalc \
    meson ninja-build cmake libconfig-dev uthash-dev \
    libxcb-damage0-dev libxcb-glx0-dev libxcb-present-dev libxcb-render-util0-dev \
    libxcb-composite0-dev libxcb-image0-dev libxcb-randr0-dev libxcb-shape0-dev \
    libxcb-xfixes0-dev libxcb-util-dev libx11-xcb-dev libxext-dev libev-dev \
    libdbus-1-dev libegl-dev libgl-dev libepoxy-dev libpcre2-dev libpixman-1-dev

echo "==> Building picom v13 (animations)"
if [ -d "$SRC/picom/.git" ]; then git -C "$SRC/picom" fetch -q --depth 1 origin tag v13; else
    git clone -q --depth 1 --branch v13 https://github.com/yshui/picom "$SRC/picom"; fi
(
    cd "$SRC/picom"
    git checkout -q v13
    rm -rf build
    meson setup --buildtype=release --prefix="$HOME/.local" build >/dev/null
    ninja -C build >/dev/null
    ninja -C build install >/dev/null
)
"$BIN/picom" --version

echo "==> Installing wallust"
rustup update stable   # wallust needs a recent Rust (1.88+)
cargo install --locked wallust
"$HOME/.cargo/bin/wallust" --version

echo "==> Installing greenclip"
curl -sL -o "$BIN/greenclip" https://github.com/erebe/greenclip/releases/download/v4.2/greenclip
chmod +x "$BIN/greenclip"
"$BIN/greenclip" --help 2>&1 | head -1 || true

echo
echo "All done. Tell Claude it finished."
