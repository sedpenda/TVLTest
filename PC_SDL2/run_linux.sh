#!/usr/bin/env bash
set -e
cd "$(dirname "$0")"

if [ ! -f ./tvltest ]; then
    echo "Building tvltest..."
    make
fi

# Ensure exact 2880x240 @ 60.05 Hz (54.000 MHz, 15.734 kHz) modeline exists under X11
if [ -n "$DISPLAY" ] && command -v xrandr >/dev/null 2>&1; then
    if ! xrandr | grep -q "2880x240"; then
        OUT=$(xrandr | awk '/ connected primary/{print $1; exit}')
        [ -z "$OUT" ] && OUT=$(xrandr | awk '/ connected/{print $1; exit}')
        if [ -n "$OUT" ]; then
            xrandr --newmode "2880x240_60" 54.000 2880 2960 3216 3432 240 243 246 262 -hsync -vsync 2>/dev/null || true
            xrandr --addmode "$OUT" "2880x240_60" 2>/dev/null || true
        fi
    fi
fi

./tvltest "$@"
