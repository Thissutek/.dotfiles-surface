#!/bin/bash
# Undo scripts/install-login-boot.sh: back to Ubuntu's login screen (GDM) and boot splash.
# Works from a text console too (Ctrl+Alt+F3). Reboot afterwards.
set -euo pipefail
echo /usr/sbin/gdm3 | sudo tee /etc/X11/default-display-manager >/dev/null
sudo ln -sf /lib/systemd/system/gdm3.service /etc/systemd/system/display-manager.service   # as Ubuntu set it up
sudo update-alternatives --set default.plymouth /usr/share/plymouth/themes/bgrt/bgrt.plymouth
sudo update-initramfs -u
echo "Restored GDM and the default boot splash. Reboot to finish."
