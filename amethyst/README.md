# macOS window tabbing (IntelliJ only)

Goal: only IntelliJ IDEA opens new windows as tabs. Everything else (Alacritty, ...) keeps separate windows.

## Setup

1. Global default: do not prefer tabs.
   - System Settings -> Desktop & Dock -> "Prefer tabs when opening documents" -> **In Full Screen Only** (or Manually)
   - or: `defaults delete NSGlobalDomain AppleWindowTabbingMode`
2. Enable tabs for IntelliJ only (quit IntelliJ first, restart afterwards):
   ```sh
   defaults write com.jetbrains.intellij AppleWindowTabbingMode -string always
   ```
   - Bundle ID: `com.jetbrains.intellij` (Ultimate) / `com.jetbrains.intellij.ce` (Community)
   - Check yours: `osascript -e 'id of app "IntelliJ IDEA"'`
3. Merge windows that are already open: menu bar **Window -> Merge All Windows**.

## Notes

- If the global setting is ever set to "Always", force Alacritty back to separate windows:
  `defaults write org.alacritty AppleWindowTabbingMode -string manual` (see `alacritty/apply-prefs.sh`).
- Undo the IntelliJ override: `defaults delete com.jetbrains.intellij AppleWindowTabbingMode`
- IntelliJ's own "open project in new window / this window" choice:
  Settings -> Appearance & Behavior -> System Settings -> Project -> "Open project in".

# Keyboard shortcuts (Karabiner)

Defined in `karabiner/.config/karabiner/assets/complex_modifications/alacritty-launcher.json`
(symlinked into `~/.config/karabiner`), and enabled in the Karabiner default profile.

- **option+q** -> cmd+q: quits the frontmost app fully, in every app (Alacritty included).
- **option+t** -> opens a new Alacritty window (always a new one, never a tab).
