local caffeinate = hs.caffeinate
local console = hs.console
local delayed = hs.timer.delayed
local distributednotifications = hs.distributednotifications
local host = hs.host
local task = hs.task

local STATE_FILE = os.getenv("HOME") .. "/.cache/zsh/theme"

local THEMES = {
  [true] = { name = "dark", signal = "USR1", gemini = "Default", btop = "tokyo-storm" },
  [false] = { name = "light", signal = "USR2", gemini = "Default Light", btop = "kanagawa-lotus" },
}

local SCRIPT = [=[
theme=$1 signal=$2 gemini=$3 btop=$4

mkdir -p ~/.cache/zsh && print -r -- $theme > ~/.cache/zsh/theme

# Only interactive zsh shells trap USR1/USR2; for any other zsh the signal is fatal.
pids=$(ps -ww -o pid= -o args= | awk '$2 ~ /(\/|^)-?zsh$/ {
  for (i = 3; i <= NF; i++) if ($i !~ /^-[il]+$/ && $i !~ /^--(login|interactive)$/) next
  print $1
}')
[[ -n $pids ]] && kill -$signal ${=pids}

[[ -f ~/.gemini/settings.json ]] &&
  { plutil -replace ui.theme -string $gemini ~/.gemini/settings.json &&
    plutil -convert json -r ~/.gemini/settings.json } &

[[ -d ~/.config/k9s/skins ]] &&
  { cp -f ~/.config/k9s/skins/$theme.yaml ~/.config/k9s/skins/current.yaml &&
    touch ~/.config/k9s/config.yaml } &

[[ -f ~/.config/btop/btop.conf ]] &&
  { sed -i '' -e "s/^color_theme = .*/color_theme = \"$btop\"/" ~/.config/btop/btop.conf &&
    pkill -USR2 -x btop } &

wait
]=]

local function isSystemDark()
  return host.interfaceStyle() == "Dark"
end

local function lastAppliedIsDark()
  local f = io.open(STATE_FILE)
  if not f then
    return nil
  end
  local name = f:read("l")
  f:close()
  return name == "dark"
end

local appliedIsDark = lastAppliedIsDark()
local syncTask, toggleTask

local function applySystemTheme()
  if syncTask and syncTask:isRunning() then
    return
  end
  local isDark = isSystemDark()
  console.darkMode(isDark)
  if isDark == appliedIsDark then
    return
  end
  appliedIsDark = isDark

  local t = THEMES[isDark]
  syncTask = task
    .new("/bin/zsh", function()
      syncTask = nil
      applySystemTheme()
    end, { "-f", "-c", SCRIPT, "zsh", t.name, t.signal, t.gemini, t.btop })
    :start()
end

Hyper:bind({}, "/", function()
  if toggleTask and toggleTask:isRunning() then
    return
  end
  toggleTask = task
    .new("/usr/bin/osascript", nil, {
      "-e",
      ('tell app "System Events" to tell appearance preferences to set dark mode to %s'):format(
        tostring(not isSystemDark())
      ),
    })
    :start()
end)

local wakeSync = delayed.new(3.0, applySystemTheme)
local themeSync = delayed.new(0.1, applySystemTheme)

applySystemTheme()

return {
  caffeinate = caffeinate.watcher
    .new(function(event)
      if event == caffeinate.watcher.systemDidWake then
        wakeSync:start()
      end
    end)
    :start(),
  theme = distributednotifications
    .new(function()
      themeSync:start()
    end, "AppleInterfaceThemeChangedNotification")
    :start(),
}
