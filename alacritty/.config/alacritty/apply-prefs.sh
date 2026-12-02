#!/usr/bin/env bash
# macOS "Prefer tabs when opening documents" is set to Always globally, which turns every new Alacritty
# window into a tab. Override it for Alacritty only (IntelliJ and others keep the global setting).
# Restart Alacritty after running this.
set -euo pipefail

defaults write org.alacritty AppleWindowTabbingMode -string manual
