#!/bin/bash
# Third batch: svkbd (on-screen keyboard) -> ~/.local/bin. No sudo needed if the dev packages are there.
# Packages this batch relies on (python3-gi-cairo is for the desktop music widget):
#   sudo apt install python3-gi-cairo libx11-dev libxft-dev libxtst-dev libxinerama-dev
set -euo pipefail
V=svkbd-0.4.1
SUM=fbc261fc3e1d8142e1457b42d6d65083a00ae0f3a1f5ccf2472acc8b46ae0f5a
SRC="$HOME/.local/src"; mkdir -p "$SRC" "$HOME/.local/bin"
cd "$SRC"
curl -fsSLO "https://dl.suckless.org/tools/$V.tar.gz"
echo "$SUM  $V.tar.gz" | sha256sum -c -
rm -rf "$V"; tar xzf "$V.tar.gz"
make -C "$V" LAYOUT=mobile-intl >/dev/null
install -m 755 "$V/svkbd-mobile-intl" "$HOME/.local/bin/"
echo "Installed svkbd. Super+Shift+b shows it."
