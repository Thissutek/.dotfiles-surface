#!/bin/bash
# Gruvbox login screen (LightDM + GTK greeter) and boot splash (Plymouth).
# System-level: needs sudo; takes effect at the next boot. Undo: scripts/restore-login-boot.sh
# If the login screen ever fails: press Ctrl+Alt+F3, log in, run the restore script, reboot.
set -euo pipefail
DOT="$HOME/.dotfiles-surface"
LOGIN_BG="$HOME/.cache/i3lock/gruvbox-2880x1920.png"

[ -f "$LOGIN_BG" ] || "$DOT/i3/lock.sh" --prepare
[ -f "$LOGIN_BG" ] || { echo "No blurred wallpaper at $LOGIN_BG; apply the gruvbox theme first."; exit 1; }

echo "==> Copying theme, icons, cursor and background where the login screen can read them"
sudo mkdir -p /usr/share/backgrounds/surface-rice
sudo cp "$LOGIN_BG" /usr/share/backgrounds/surface-rice/login.png
sudo cp -r "$HOME/.themes/Gruvbox-Yellow-Dark-Medium" /usr/share/themes/
sudo cp -r "$HOME/.local/share/icons/Gruvbox-Plus-Dark" "$HOME/.local/share/icons/Bibata-Modern-Amber" /usr/share/icons/
sudo gtk-update-icon-cache -q -f /usr/share/icons/Gruvbox-Plus-Dark || true

echo "==> Installing LightDM and making it the login screen (GDM stays installed)"
echo "lightdm shared/default-x-display-manager select lightdm" | sudo debconf-set-selections
sudo DEBIAN_FRONTEND=noninteractive apt-get install -y lightdm lightdm-gtk-greeter
sudo install -m 644 "$DOT/lightdm/lightdm-gtk-greeter.conf" /etc/lightdm/lightdm-gtk-greeter.conf
sudo mkdir -p /etc/lightdm/lightdm.conf.d
sudo install -m 644 "$DOT/lightdm/50-surface-rice.conf" /etc/lightdm/lightdm.conf.d/50-surface-rice.conf
echo /usr/sbin/lightdm | sudo tee /etc/X11/default-display-manager >/dev/null
sudo ln -sf /usr/lib/systemd/system/lightdm.service /etc/systemd/system/display-manager.service
echo "    login screen: $(readlink /etc/systemd/system/display-manager.service)"

echo "==> Installing the Gruvbox boot splash"
sudo rm -rf /usr/share/plymouth/themes/gruvbox
sudo cp -r "$DOT/plymouth/gruvbox" /usr/share/plymouth/themes/gruvbox
sudo update-alternatives --install /usr/share/plymouth/themes/default.plymouth default.plymouth \
    /usr/share/plymouth/themes/gruvbox/gruvbox.plymouth 200
sudo update-alternatives --set default.plymouth /usr/share/plymouth/themes/gruvbox/gruvbox.plymouth
echo "==> Rebuilding the boot image (a minute or two)"
sudo update-initramfs -u

echo
echo "All done. Reboot to see the new boot splash and login screen."
echo "Tell Claude it finished."
