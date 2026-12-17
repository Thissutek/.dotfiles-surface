#!/bin/bash
# Lock screen in the current theme's background colour (written by themes/apply.sh).
exec i3lock -c "$(cat ~/.config/i3/lockcolor 2>/dev/null || echo 282828)" "$@"
