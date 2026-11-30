#!/usr/bin/env bash
TARGET="${1:-https://google.com}"
BROWSER="$(which brave 2>/dev/null || which brave-browser 2>/dev/null || which xdg-open)"
nohup "$BROWSER" "$TARGET" >/dev/null 2>&1 &
