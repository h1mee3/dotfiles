#!/bin/bash

# Cycle through windows. If the active window is fullscreen, 
# it toggles fullscreen off, cycles focus, and then toggles 
# fullscreen back on for the next window.
#
# Usage: ./cycle_windows.sh [prev]

DIRECTION=$1
IS_FULLSCREEN=$(hyprctl activewindow -j | jq -r '.fullscreen')

if [ "$IS_FULLSCREEN" -ne 0 ]; then
    hyprctl dispatch 'hl.dsp.window.fullscreen(0)'
    if [ "$DIRECTION" = "prev" ]; then
        hyprctl dispatch 'hl.dsp.window.cycle_next("prev")'
    else
        hyprctl dispatch 'hl.dsp.window.cycle_next()'
    fi
    hyprctl dispatch 'hl.dsp.window.fullscreen(0)'
else
    if [ "$DIRECTION" = "prev" ]; then
        hyprctl dispatch 'hl.dsp.window.cycle_next("prev")'
    else
        hyprctl dispatch 'hl.dsp.window.cycle_next()'
    fi
fi
