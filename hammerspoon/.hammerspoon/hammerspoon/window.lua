local screen = require("hs.screen")
local window = require("hs.window")

local allScreens = screen.allScreens
local desktop = window.desktop
local focusedWindow = window.focusedWindow
local mainScreen = screen.mainScreen
local orderedWindows = window.orderedWindows
local visibleWindows = window.visibleWindows

local OUTER_MARGIN = 3
local INNER_MARGIN = OUTER_MARGIN / 2
local STEP = 20

local whitelist = {
  ["Brave Browser"] = true,
  ["Helium"] = true,
  ["IntelliJ IDEA"] = true,
  ["Safari"] = true,
  ["kitty"] = true,
}

local function isWhitelisted(win)
  local app = win:application()
  return app and whitelist[app:title()] or false
end

local function sortedScreens()
  local screens = allScreens()
  table.sort(screens, function(a, b)
    local fa, fb = a:frame(), b:frame()
    if fa.x ~= fb.x then
      return fa.x < fb.x
    end
    return fa.y < fb.y
  end)
  return screens
end

local function screenAtOffset(from, offset)
  local screens = sortedScreens()
  for i, s in ipairs(screens) do
    if s == from then
      return screens[(i - 1 + offset) % #screens + 1]
    end
  end
end

local function withFocused(fn)
  return function()
    local win = focusedWindow()
    if win then
      fn(win)
    end
  end
end

local function focusScreen(target)
  if not target then
    return
  end
  for _, win in ipairs(orderedWindows()) do
    if win:screen() == target then
      win:focus()
      return
    end
  end
  local desk = desktop()
  if desk then
    desk:focus()
  end
end

local function moveWindowToFraction(win, x1, y1, x2, y2)
  local left = (x1 == 0) and OUTER_MARGIN or INNER_MARGIN
  local right = (x2 == 1) and OUTER_MARGIN or INNER_MARGIN
  local top = (y1 == 0) and OUTER_MARGIN or INNER_MARGIN
  local bottom = (y2 == 1) and OUTER_MARGIN or INNER_MARGIN

  local f = win:screen():frame()
  win:setFrame({
    x = f.x + f.w * x1 + left,
    y = f.y + f.h * y1 + top,
    w = f.w * (x2 - x1) - (left + right),
    h = f.h * (y2 - y1) - (top + bottom),
  })
end

local function fractionMover(x1, y1, x2, y2)
  return withFocused(function(win)
    moveWindowToFraction(win, x1, y1, x2, y2)
  end)
end

local function fixedSizeMover(width, height)
  return withFocused(function(win)
    local f = win:screen():frame()
    local w, h = math.min(width, f.w), math.min(height, f.h)
    win:setFrame({ x = f.x + (f.w - w) / 2, y = f.y + (f.h - h) / 2, w = w, h = h })
  end)
end

local function frameAdjuster(dx, dy, dw, dh)
  return withFocused(function(win)
    local f = win:frame()
    f.x, f.y, f.w, f.h = f.x + dx, f.y + dy, f.w + dw, f.h + dh
    win:setFrame(f)
  end)
end

local function screenFocuser(offset)
  return withFocused(function(win)
    focusScreen(screenAtOffset(win:screen(), offset))
  end)
end

local function moveToScreen(win, target)
  if target then
    win:moveToScreen(target, false, true)
  end
end

local function screenMover(offset)
  return withFocused(function(win)
    moveToScreen(win, screenAtOffset(win:screen(), offset))
  end)
end

local function directionFocuser(method)
  return withFocused(function(win)
    local candidates = {}
    for _, w in ipairs(win:otherWindowsSameScreen()) do
      if isWhitelisted(w) then
        candidates[#candidates + 1] = w
      end
    end
    win[method](win, candidates)
  end)
end

local function allWindowsMaximizer(apply)
  return function()
    local activeScreen = mainScreen()
    for _, win in ipairs(visibleWindows()) do
      if isWhitelisted(win) and win:isStandard() and win:screen() == activeScreen then
        apply(win)
      end
    end
  end
end

Hyper:bind({}, "[", screenFocuser(-1))
Hyper:bind({}, "]", screenFocuser(1))
for _, mods in ipairs({ { "alt" }, { "cmd" } }) do
  Hyper:bind(mods, "[", screenMover(-1))
  Hyper:bind(mods, "]", screenMover(1))
end

for i = 1, 3 do
  local key = tostring(i)
  Hyper:bind({}, key, function()
    focusScreen(sortedScreens()[i])
  end)
  Hyper:bind(
    { "cmd" },
    key,
    withFocused(function(win)
      moveToScreen(win, sortedScreens()[i])
    end)
  )
end

Hyper:bind({}, ";", fractionMover(0, 0, 1, 1))
Hyper:bind(
  {},
  "'",
  withFocused(function(win)
    win:maximize()
  end)
)
Hyper:bind(
  { "cmd" },
  ";",
  allWindowsMaximizer(function(win)
    moveWindowToFraction(win, 0, 0, 1, 1)
  end)
)
Hyper:bind(
  { "cmd" },
  "'",
  allWindowsMaximizer(function(win)
    win:maximize()
  end)
)

Hyper:bind({}, "h", directionFocuser("focusWindowWest"))
Hyper:bind({}, "j", directionFocuser("focusWindowSouth"))
Hyper:bind({}, "k", directionFocuser("focusWindowNorth"))
Hyper:bind({}, "l", directionFocuser("focusWindowEast"))

Hyper:bind({}, "p", fixedSizeMover(1300, 810))
Hyper:bind(
  { "cmd" },
  "p",
  withFocused(function(win)
    win:centerOnScreen(nil, true)
  end)
)
Hyper:bind({ "alt" }, "p", fractionMover(1 / 3, 0, 2 / 3, 1))
Hyper:bind({ "ctrl" }, "p", fractionMover(0, 1 / 3, 1, 2 / 3))

local fractionalLayouts = {
  { { "cmd" }, "h", 0, 0, 1 / 2, 1 },
  { { "cmd" }, "j", 0, 1 / 2, 1, 1 },
  { { "cmd" }, "k", 0, 0, 1, 1 / 2 },
  { { "cmd" }, "l", 1 / 2, 0, 1, 1 },

  { { "cmd" }, "y", 0, 0, 2 / 3, 1 },
  { { "cmd" }, "u", 0, 1 / 3, 1, 1 },
  { { "cmd" }, "i", 0, 0, 1, 2 / 3 },
  { { "cmd" }, "o", 1 / 3, 0, 1, 1 },

  { { "alt" }, "y", 0, 0, 1 / 3, 1 },
  { { "alt" }, "u", 0, 2 / 3, 1, 1 },
  { { "alt" }, "i", 0, 0, 1, 1 / 3 },
  { { "alt" }, "o", 2 / 3, 0, 1, 1 },

  { {}, "Left", 0, 0, 1 / 2, 1 / 2 },
  { {}, "Down", 0, 1 / 2, 1 / 2, 1 },
  { {}, "Up", 1 / 2, 0, 1, 1 / 2 },
  { {}, "Right", 1 / 2, 1 / 2, 1, 1 },
}

for _, l in ipairs(fractionalLayouts) do
  Hyper:bind(l[1], l[2], fractionMover(l[3], l[4], l[5], l[6]))
end

local adjustments = {
  { {}, "y", 0, 0, -STEP, 0 },
  { {}, "u", 0, 0, 0, STEP },
  { {}, "i", 0, 0, 0, -STEP },
  { {}, "o", 0, 0, STEP, 0 },
  { { "ctrl" }, "h", -STEP, 0, 0, 0 },
  { { "ctrl" }, "j", 0, STEP, 0, 0 },
  { { "ctrl" }, "k", 0, -STEP, 0, 0 },
  { { "ctrl" }, "l", STEP, 0, 0, 0 },
}

for _, a in ipairs(adjustments) do
  local fn = frameAdjuster(a[3], a[4], a[5], a[6])
  Hyper:bind(a[1], a[2], fn, nil, fn)
end
