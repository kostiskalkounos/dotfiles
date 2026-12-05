local caffeinate = hs.caffeinate
local configdir = hs.configdir
local console = hs.console
local delayed = hs.timer.delayed
local distributednotifications = hs.distributednotifications
local fs = hs.fs
local host = hs.host
local screen = hs.screen
local spaces = hs.spaces
local task = hs.task

local function normalizeURL(url)
  if type(url) ~= "string" then
    return nil
  end
  return (url:gsub("^file://localhost", "file://"))
end

local THEME_CONFIGS = {
  [true] = {
    name = "dark",
    signal = "USR1",
    plutil = "Default",
    btop = "tokyo-storm",
    wallpaper = normalizeURL(fs.urlFromPath(configdir .. "/wallpapers/catalina.jpg")),
  },
  [false] = {
    name = "light",
    signal = "USR2",
    plutil = "Default Light",
    btop = "kanagawa-lotus",
    wallpaper = normalizeURL(fs.urlFromPath(configdir .. "/wallpapers/forest.jpg")),
  },
}

local function isSystemDark()
  return host.interfaceStyle() == "Dark"
end

local currentThemeIsDark = isSystemDark()

console.darkMode(currentThemeIsDark)

local function syncWallpapers()
  local target = THEME_CONFIGS[currentThemeIsDark].wallpaper
  if not target then
    return
  end

  for _, s in ipairs(screen.allScreens()) do
    pcall(function()
      if normalizeURL(s:desktopImageURL()) ~= target then
        s:desktopImageURL(target)
      end
    end)
  end
end

local cmdTemplate = [=[
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"

mkdir -p $HOME/.cache/zsh
echo "{{THEME}}" > $HOME/.cache/zsh/theme

{{RUN_OSASCRIPT}}

{
  pids=$(ps -ww -o pid= -o args= | awk '$2 ~ /(\/|^)-?zsh$/ {
    interactive = 1
    for (i = 3; i <= NF; i++) {
      if ($i !~ /^-[il]+$/ && $i !~ /^--(login|interactive)$/) {
        interactive = 0
        break
      }
    }
    if (interactive) print $1
  }')
  [ -n "$pids" ] && kill -{{SIGNAL}} ${=pids}
} >/dev/null 2>&1 < /dev/null &!

{
  for s in $HOME/.cache/nvim/sockets/nvim-*.sock(N); do
    [ -S "$s" ] || continue
    pid=${${s##*/nvim-}%.sock}
    if [[ "$pid" == <-> ]] && kill -0 "$pid" 2>/dev/null; then
      nvim --headless -u NONE -i NONE --server "$s" --remote-expr "luaeval('pcall(function() vim.o.background=\"{{THEME}}\" end)', '')" >/dev/null 2>&1 < /dev/null &!
    else
      rm -f "$s"
    fi
  done
} >/dev/null 2>&1 < /dev/null &!

pgrep -qx tmux && {
  [ -f "$HOME/.tmux/{{THEME}}.conf" ] && tmux source-file "$HOME/.tmux/{{THEME}}.conf"
  tmux list-clients -F '#{client_name}' 2>/dev/null | xargs -I {} tmux refresh-client -t '{}'
} >/dev/null 2>&1 < /dev/null &!

{
  [ -f $HOME/.gemini/settings.json ] && {
    plutil -replace ui.theme -string "{{PLUTIL_THEME}}" $HOME/.gemini/settings.json && plutil -convert json -r $HOME/.gemini/settings.json
  } &

  [ -d $HOME/.config/k9s/skins ] && {
    cp -f $HOME/.config/k9s/skins/{{THEME}}.yaml $HOME/.config/k9s/skins/current.yaml && touch $HOME/.config/k9s/config.yaml
  } &

  [ -f $HOME/.config/btop/btop.conf ] && {
    sed -i '' -e 's/^color_theme = .*/color_theme = "{{BTOP_THEME}}"/' $HOME/.config/btop/btop.conf && pkill -USR2 -x btop
  } &

  wait
} >/dev/null 2>&1 < /dev/null
]=]

-- Never read: holds the running task so it isn't garbage collected mid-run.
local currentTask = nil

local function applyTheme(isDark)
  local systemDark = isSystemDark()
  if currentThemeIsDark == isDark and systemDark == isDark then
    return
  end

  currentThemeIsDark = isDark
  local cfg = THEME_CONFIGS[isDark]

  console.darkMode(isDark)
  syncWallpapers()

  local runOsascript = systemDark ~= isDark
      and string.format(
        "osascript -e 'tell app \"System Events\" to tell appearance preferences to set dark mode to %s' >/dev/null 2>&1 < /dev/null &!",
        tostring(isDark)
      )
    or ""

  local cmd = cmdTemplate:gsub("{{([%w_]+)}}", {
    BTOP_THEME = cfg.btop,
    RUN_OSASCRIPT = runOsascript,
    PLUTIL_THEME = cfg.plutil,
    SIGNAL = cfg.signal,
    THEME = cfg.name,
  })

  -- Never read: holds the running task so it isn't garbage collected mid-run.
  currentTask = task.new("/bin/zsh", nil, { "-c", cmd }):start()
end

local function applySystemTheme()
  applyTheme(isSystemDark())
end

Hyper:bind({}, "/", function()
  applyTheme(not currentThemeIsDark)
end)

local wakeSync = delayed.new(3.0, applySystemTheme)
local themeSync = delayed.new(0.1, applySystemTheme)
local wallpaperSyncOnScreens = delayed.new(2.0, syncWallpapers)
local wallpaperSyncOnSpaces = delayed.new(0.35, syncWallpapers)

_G.themeWatchers = {
  caffeinate = caffeinate.watcher
    .new(function(event)
      if event == caffeinate.watcher.systemDidWake then
        wakeSync:start()
      end
    end)
    :start(),
  screen = screen.watcher
    .new(function()
      wallpaperSyncOnScreens:start()
    end)
    :start(),
  spaces = spaces.watcher
    .new(function()
      wallpaperSyncOnSpaces:start()
    end)
    :start(),
  theme = distributednotifications
    .new(function()
      themeSync:start()
    end, "AppleInterfaceThemeChangedNotification")
    :start(),
}

hs.timer.doAfter(0, syncWallpapers)
