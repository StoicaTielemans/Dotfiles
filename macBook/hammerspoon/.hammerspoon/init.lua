-- Global hotkeys (work in any app, no Karabiner driver needed).
-- Stowed from ~/Dotfiles/macBook/hammerspoon

require("hs.ipc")   -- lets the `hs` command line tool talk to Hammerspoon (debugging)

-- Run quietly in the background: no Dock icon (menu bar icon stays for Reload Config), start at login
hs.dockIcon(false)
hs.autoLaunch(true)

local home = os.getenv("HOME")

-- Global hotkeys that must not fire in IntelliJ (they'd shadow its own Option shortcuts).
-- They're enabled/disabled by an application watcher (see bottom of file).
local guardedHotkeys = {}
local function bindGuarded(mods, key, fn)
  table.insert(guardedHotkeys, hs.hotkey.bind(mods, key, fn))
end

-- Option+T: open exactly ONE new Ghostty window (from any app).
-- If Ghostty isn't running, launch it; otherwise bring it forward and send Cmd+N.
-- (Avoids `open -n`, which starts a new instance that also restores every saved window.)
local lastNewTerminal = 0
bindGuarded({"alt"}, "t", function()
  local now = hs.timer.secondsSinceEpoch()
  if now - lastNewTerminal < 0.6 then return end   -- ignore double fires / key repeat
  lastNewTerminal = now
  local app = hs.application.get("com.mitchellh.ghostty")
  if app then
    app:activate()
    hs.timer.doAfter(0.15, function() hs.eventtap.keyStroke({"cmd"}, "n", 0) end)
  else
    hs.application.launchOrFocusByBundleID("com.mitchellh.ghostty")
  end
end)

-- Option+R: open Spotlight (launcher, like rofi). Sends the system Cmd+Space shortcut.
bindGuarded({"alt"}, "r", function()
  hs.timer.doAfter(0.05, function() hs.eventtap.keyStroke({"cmd"}, "space", 0) end)
end)

-- Option+Q: quit the frontmost app (like Cmd+Q). In Ghostty it closes only the current window (Cmd+W),
-- because quitting Ghostty would close every terminal window at once.
local lastQuit = 0
bindGuarded({"alt"}, "q", function()
  local now = hs.timer.secondsSinceEpoch()
  if now - lastQuit < 0.8 then return end   -- one app per press, ignore double fires / key repeat
  lastQuit = now
  local app = hs.application.frontmostApplication()
  if not app or app:bundleID() == "org.hammerspoon.Hammerspoon" then return end
  if app:bundleID() == "com.mitchellh.ghostty" then
    hs.eventtap.keyStroke({"cmd"}, "w", 0)   -- Ghostty: close just this window/terminal, not every window
  else
    app:kill()
  end
end)

-- Option+Shift+Q: force quit the frontmost app (for frozen apps)
bindGuarded({"alt", "shift"}, "q", function()
  local app = hs.application.frontmostApplication()
  if app and app:bundleID() ~= "org.hammerspoon.Hammerspoon" then app:kill9() end
end)

-- Cmd+V in Ghostty: if the clipboard holds ONLY image data (e.g. a macOS screenshot),
-- send Ctrl+V instead so Claude Code can read the image. Text/file pastes are untouched.
local function clipboardIsImageOnly()
  local types = hs.pasteboard.contentTypes() or {}
  local has = {}
  for _, t in ipairs(types) do has[t] = true end
  local image = has["public.png"] or has["public.tiff"] or has["public.jpeg"]
  local text = has["public.utf8-plain-text"] or has["public.plain-text"] or has["public.file-url"]
  return image and not text
end

ghosttyImagePaste = hs.eventtap.new({hs.eventtap.event.types.keyDown}, function(e)
  if e:getKeyCode() ~= hs.keycodes.map["v"] then return false end
  local f = e:getFlags()
  if not (f.cmd and not f.alt and not f.ctrl and not f.shift) then return false end
  local app = hs.application.frontmostApplication()
  if not app or app:bundleID() ~= "com.mitchellh.ghostty" then return false end
  if clipboardIsImageOnly() then
    hs.eventtap.keyStroke({"ctrl"}, "v", 0)
    return true   -- swallow the original Cmd+V
  end
  return false
end):start()

-- Disable the guarded hotkeys while IntelliJ is frontmost so its Option shortcuts work.
local function isIntelliJ(bundleID)
  return bundleID ~= nil and bundleID:find("^com%.jetbrains%.intellij") ~= nil
end

local function updateGuardedHotkeys(bundleID)
  for _, hk in ipairs(guardedHotkeys) do
    if isIntelliJ(bundleID) then hk:disable() else hk:enable() end
  end
end

intellijWatcher = hs.application.watcher.new(function(_, event, app)
  if event == hs.application.watcher.activated then
    updateGuardedHotkeys(app:bundleID())
  end
end):start()

local front = hs.application.frontmostApplication()
updateGuardedHotkeys(front and front:bundleID())

-- Option+Shift+B: switch every display to the next wallpaper in ~/Documents/Backgrounds (sorted by name, wraps around).
-- Works in every app (not guarded, so IntelliJ too).
local BG_DIR = home .. "/Documents/Backgrounds"
local BG_EXT = { png = true, jpg = true, jpeg = true, heic = true, webp = true }

local function listBackgrounds()
  local files = {}
  local ok, iter, dir = pcall(hs.fs.dir, BG_DIR)
  if not ok or not iter then return files end
  for name in iter, dir do
    local ext = name:match("%.([^.]+)$")
    if ext and BG_EXT[ext:lower()] and name:sub(1, 1) ~= "." then table.insert(files, name) end
  end
  table.sort(files)
  return files
end

-- macOS does not report the current wallpaper file (it returns the folder), so the position is remembered in hs.settings.
local function currentBackgroundName(files)
  for _, scr in ipairs(hs.screen.allScreens()) do
    local cur = scr:desktopImageURL()
    local name = cur and tostring(cur):match("([^/]+)$")
    name = name and name:gsub("%%(%x%x)", function(h) return string.char(tonumber(h, 16)) end)
    for _, f in ipairs(files) do if f == name then return f end end
  end
  return hs.settings.get("backgroundName")
end

function nextBackground()
  local files = listBackgrounds()
  if #files == 0 then hs.alert.show("No images in " .. BG_DIR, 2); return end
  local cur, idx = currentBackgroundName(files), 0
  for i, f in ipairs(files) do if f == cur then idx = i; break end end
  local nextName = files[(idx % #files) + 1]
  local url = "file://" .. (BG_DIR .. "/" .. nextName):gsub(" ", "%%20")
  for _, scr in ipairs(hs.screen.allScreens()) do scr:desktopImageURL(url) end
  hs.settings.set("backgroundName", nextName)
  hs.alert.show("Background: " .. nextName, 1)
end

hs.hotkey.bind({"alt", "shift"}, "b", nextBackground)

hs.alert.show("Hammerspoon loaded" .. (hs.accessibilityState() and "" or " - NO ACCESSIBILITY PERMISSION"), 2)
