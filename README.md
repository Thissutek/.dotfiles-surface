# .dotfiles-surface

Personal dotfiles and system configuration for my Surface Pro running Linux. This setup includes everything I use for development, terminal customization (ricing), and workflow automation.

## Structure

This repo is meant to be the **source of truth** for all configs I use on this machine. I use symlinks to keep system files pointing here.

```
~/.config/nvim → .dotfiles-surface/nvim
~/.tmux.conf → .dotfiles-surface/tmux/.tmux.conf
~/.config/polybar → .dotfiles-surface/polybar
~/.config/rofi → .dotfiles-surface/rofi
~/.config/i3 → .dotfiles-surface/i3
~/.config/dunst → .dotfiles-surface/dunst
~/.config/picom → .dotfiles-surface/picom
~/.config/starship.toml → .dotfiles-surface/starship.toml
~/.config/kitty → .dotfiles-surface/kitty
~/.Xresources → .dotfiles-surface/X/.Xresources
~/.config/fastfetch → .dotfiles-surface/fastfetch
~/.config/eww → .dotfiles-surface/eww
~/.config/touchegg → .dotfiles-surface/touchegg
~/.config/wallust → .dotfiles-surface/wallust
~/.config/gromit-mpx.cfg → .dotfiles-surface/gromit-mpx/gromit-mpx.cfg
~/.config/xdg-desktop-portal → .dotfiles-surface/xdg-desktop-portal
~/.config/gtk-3.0/settings.ini, ~/.config/gtk-4.0/{settings.ini,gtk.css} → .dotfiles-surface/gtk/ (made by themes/apply.sh)
```

## Whats Included
Neovim (NvChad) with custom plugins and the gruvbox theme
Tmux with TPM, a hand-written gruvbox status bar and sane keybinds
Polybar as floating pills; workspaces show icons for their open apps (scripts/workspaces.py)
i3wm configured for keyboard-driven workflow
Rofi for menus, and an app launcher with a wallpaper banner and icon grid (Super+d, scripts/launcher.sh)
Dunst notifications and picom compositor (rounded corners, shadows), themed by themes/apply.sh
Starship prompt (two lines, follows the theme)
Kitty terminal with padding, transparency and blur
GTK apps dark and recoloured from the theme, Gruvbox Plus icons, Bibata Amber cursor
fastfetch on new kitty windows, with a crop of the wallpaper as its logo
Lock screen (Super+Shift+x): i3lock-color with a theme-coloured ring and clock over the blurred wallpaper
eww control centre (Super+c or click the clock), slides in from the right: toggles, sliders, music, notification history, calendar
Tablet: auto-rotate (Super+o locks it), touchegg gestures (3 fingers: workspaces / launcher)
Media: media keys via playerctl (song and visualiser are on the music card)
Window animations (picom v13): windows scale in/out, tiles glide, notifications fly in
Theme picker (Super+Shift+t): hand-made themes, or a theme generated from any wallpaper (wallust)
Drop-down kitty (Super+`), auto-brightness from the light sensor
Wallpapers recoloured into Gruvbox (scripts/gruvboxify.sh → ~/Pictures/gruvbox), rotating every 30 min; Super+] for the next one
Draw on screen with the pen (Super+i toggle, Super+Shift+i clear, Super+u undo)
Volume / brightness pop-ups (scripts/osd.sh), low battery and charger notifications (scripts/battery-watch.sh)
On-screen keyboard (Super+Shift+b or the bar button), docked so windows make room
Desktop cards (eww): clock, weather (`eww/scripts/weather.py set "City"`)
Music card on the wallpaper (bottom-right; album art, song, animation): Super+m for waves / bars / ring / off; stops when windows cover it
Shortcut cheat sheet (Super+/), built from the i3 config
Screenshots (Print / Super+Shift+s), emoji (Super+.), clipboard history (Super+Shift+v), calculator (Super+=)
Login screen (LightDM) and boot splash (Plymouth) in Gruvbox: scripts/install-login-boot.sh, undo with scripts/restore-login-boot.sh


## Themes
All colours come from one file per palette in `themes/` (`gruvbox.sh`, `catppuccin-mocha.sh`).
`final-fantasy.sh` is Gruvbox as a Final Fantasy menu (`LOOK="ff"`): its own eww bar and control centre, rofi menus
(`rofi/ff.rasi`), dunst boxes pixel wallpapers (`scripts/pixelate.sh ~/Pictures/gruvbox ~/Pictures/gruvbox-pixel`),
a "Continue" lock screen (`i3/lock.sh`) and a character sheet in new terminals (`scripts/greeting.py`).
Pick one with Super+Shift+t, or:
`themes/apply.sh <name>` writes the colour files for i3, polybar, rofi, dunst, starship,
kitty, gnome-terminal, tmux, btop and the on-screen keyboard, sets the matching wallpaper and reloads everything.
The generated files (`i3/colors.conf`, `polybar/colors.ini`, `rofi/colors.rasi`,
`dunst/dunstrc.d/colors.conf`, `kitty/colors.conf`) are overwritten on each apply. To add a palette, copy a theme file.

```bash
~/.dotfiles-surface/themes/apply.sh gruvbox
~/.dotfiles-surface/themes/apply.sh catppuccin-mocha
~/.dotfiles-surface/themes/apply.sh final-fantasy
```

## Notes
Symlinks keep the system clean and everything version controlled.

Scripts for tmux sessions (like start-next-app.sh) live in scripts/.

Workspace overview (every theme): Super+Tab or three fingers down, `scripts/overview.py`.

Separate dotfiles repos are maintained for other devices to keep setups clean.


## Setup

1. Clone the repo:

```bash
git clone https://github.com/your-username/.dotfiles-surface.git ~/.dotfiles-surface


ln -s ~/.dotfiles-surface/nvim ~/.config/nvim
ln -s ~/.dotfiles-surface/tmux/.tmux.conf ~/.tmux.conf
ln -s ~/.dotfiles-surface/polybar ~/.config/polybar
ln -s ~/.dotfiles-surface/rofi ~/.config/rofi
ln -s ~/.dotfiles-surface/i3 ~/.config/i3
ln -s ~/.dotfiles-surface/dunst ~/.config/dunst
ln -s ~/.dotfiles-surface/picom ~/.config/picom
ln -s ~/.dotfiles-surface/starship.toml ~/.config/starship.toml
ln -s ~/.dotfiles-surface/kitty ~/.config/kitty
ln -s ~/.dotfiles-surface/X/.Xresources ~/.Xresources
ln -s ~/.dotfiles-surface/fastfetch ~/.config/fastfetch
brew install fastfetch
ln -s ~/.dotfiles-surface/eww ~/.config/eww
ln -s ~/.dotfiles-surface/fonts/Jersey10-Regular.ttf ~/.local/share/fonts/   # final-fantasy theme
ln -s ~/.dotfiles-surface/touchegg ~/.config/touchegg
~/.dotfiles-surface/scripts/install-extras.sh   # playerctl, touchegg 2, i3lock-color, eww
~/.dotfiles-surface/scripts/install-extras-2.sh # gromit-mpx, cava, maim, qalc, picom v13, wallust, greenclip
~/.dotfiles-surface/scripts/install-extras-3.sh # on-screen keyboard (music widget needs python3-gi-cairo)
ln -s ~/.dotfiles-surface/wallust ~/.config/wallust
ln -s ~/.dotfiles-surface/gromit-mpx/gromit-mpx.cfg ~/.config/gromit-mpx.cfg
~/.dotfiles-surface/scripts/install-login-boot.sh  # optional: login screen + boot splash (system-level)
ln -s ~/.dotfiles-surface/xdg-desktop-portal ~/.config/xdg-desktop-portal
# icons + cursor (not in this repo): Gruvbox-Plus-Dark and Bibata-Modern-Amber in ~/.local/share/icons
~/.dotfiles-surface/themes/apply.sh gruvbox   # writes and links the GTK files

sudo apt install picom dunst kitty   # compositor, notifications, terminal
```
