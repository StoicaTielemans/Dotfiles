#!/usr/bin/env bash
# Amethyst keeps shortcuts and layouts in its app preferences (the YAML is only a one-time import),
# so this script writes them. Run it after a fresh install: ~/.config/amethyst/apply-prefs.sh
set -euo pipefail

DOMAIN="com.amethyst.Amethyst"
OPTION=2048
CONTROL=4096
SHIFT=512

# macOS virtual key codes
KEY_B=11
KEY_R=15
KEY_J=38
KEY_K=40
KEY_V=9
KEY_1=18
KEY_2=19
KEY_3=20
KEY_4=21

set_shortcut() {
  local command="$1" modifiers="$2" key_code="$3"
  defaults write "$DOMAIN" "KeyboardShortcuts_${command}" -string \
    "{\"carbonModifiers\":${modifiers},\"carbonKeyCode\":${key_code}}"
}

osascript -e 'tell application "Amethyst" to quit' 2>/dev/null || true
sleep 1

# Only two layouts (tall = master-stack), so cycle-layout toggles tiled <-> fullscreen
defaults write "$DOMAIN" layouts -array tall fullscreen
defaults write "$DOMAIN" enables-layout-hud-on-space-change -bool false
defaults write "$DOMAIN" window-margins -bool false   # no gaps between windows
defaults write "$DOMAIN" window-margin-size -int 0
defaults write "$DOMAIN" smart-window-margins -bool false

set_shortcut cycle-layout "$OPTION" "$KEY_B"         # option+b : tiled <-> fullscreen
set_shortcut focus-screen-3 $((OPTION + CONTROL)) "$KEY_R"  # option+ctrl+r : freed option+r for re-tile
set_shortcut reevaluate-windows "$OPTION" "$KEY_R"       # option+r : force re-tile the current space
set_shortcut toggle-float "$OPTION" "$KEY_V"         # option+v : float / unfloat
set_shortcut throw-space-1 $((OPTION + SHIFT)) "$KEY_1"  # option+shift+1..4 : send window to space
set_shortcut throw-space-2 $((OPTION + SHIFT)) "$KEY_2"
set_shortcut throw-space-3 $((OPTION + SHIFT)) "$KEY_3"
set_shortcut throw-space-4 $((OPTION + SHIFT)) "$KEY_4"
set_shortcut focus-ccw "$OPTION" "$KEY_J"                 # option+j : focus previous window
set_shortcut focus-cw "$OPTION" "$KEY_K"                  # option+k : focus next window
set_shortcut swap-ccw $((OPTION + SHIFT)) "$KEY_J"        # option+shift+j : swap with previous window
set_shortcut swap-cw $((OPTION + SHIFT)) "$KEY_K"         # option+shift+k : swap with next window

open -a Amethyst
