#!/bin/bash
# Polybar: show a lock label while auto-rotate is paused.
[ -f "${XDG_RUNTIME_DIR:-/tmp}/rotation-locked" ] && echo $'\U000F0478 rotation locked' || echo ""
