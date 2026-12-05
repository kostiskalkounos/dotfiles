local application = require("hs.application")
local screen = require("hs.screen")
local window = require("hs.window")

local allScreens = screen.allScreens
local applicationForPID = application.applicationForPID
local applicationsForBundleID = application.applicationsForBundleID
local desktop = window.desktop
local findScreen = screen.find
local focusedWindow = window.focusedWindow
local mainScreen = screen.mainScreen
local primaryScreen = screen.primaryScreen
local sqrt = math.sqrt
local windowList = window.list

local OUTER_MARGIN = 3
local INNER_MARGIN = OUTER_MARGIN / 2
local STEP = 20

local WHITELIST = {
  "com.apple.Safari",
  "com.brave.Browser",
  "com.jetbrains.intellij",
  "net.imput.helium",
  "net.kovidgoyal.kitty",
}

local function contains(r, x, y)
  return x >= r.x and x < r.x + r.w and y >= r.y and y < r.y + r.h
end

local function whitelistedWindows(scr, exclude)
  local sf = scr:fullFrame()
  local r = {}
  for _, bundleID in ipairs(WHITELIST) do
    local app = applicationsForBundleID(bundleID)[1]
    if app and not app:isHidden() then
      for _, w in ipairs(app:visibleWindows()) do
        if w ~= exclude then
          local f = w:frame()
          local cx, cy = f.x + f.w / 2, f.y + f.h / 2
          if contains(sf, cx, cy) then
            r[#r + 1] = { win = w, x = cx, y = cy }
          end
        end
      end
    end
  end
  return r
end

local function sortedScreens(primaryFirst)
  local primary = primaryFirst and primaryScreen()
  local screens = allScreens()
  table.sort(screens, function(a, b)
    if (a == primary) ~= (b == primary) then
      return a == primary
    end
    local fa, fb = a:fullFrame(), b:fullFrame()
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

local function topWindowOn(target)
  local sf = target:fullFrame()
  for _, info in ipairs(windowList(false) or {}) do
    local b = info.kCGWindowBounds
    if
      b
      and b.X
      and info.kCGWindowLayer == 0
      and (info.kCGWindowAlpha or 1) > 0
      and contains(sf, b.X + b.Width / 2, b.Y + b.Height / 2)
    then
      local app = applicationForPID(info.kCGWindowOwnerPID)
      if app then
        for _, w in ipairs(app:allWindows()) do
          if w:id() == info.kCGWindowNumber then
            return w
          end
        end
      end
    end
  end
end

local function focusScreen(target)
  if not target then
    return
  end
  local win = topWindowOn(target) or desktop()
  if win then
    win:focus()
  end
end

local function moveToFraction(win, x1, y1, x2, y2)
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

local function centerWithSize(win, width, height)
  local f = win:screen():frame()
  local w, h = math.min(width, f.w), math.min(height, f.h)
  win:setFrame({ x = f.x + (f.w - w) / 2, y = f.y + (f.h - h) / 2, w = w, h = h })
end

local function nudge(win, dx, dy, dw, dh)
  local f = win:frame()
  f.x, f.y, f.w, f.h = f.x + dx, f.y + dy, f.w + dw, f.h + dh
  win:setFrame(f)
end

local function moveToScreen(win, target)
  if target then
    win:moveToScreen(target, false, true)
  end
end

local function focusScreenAtOffset(win, offset)
  focusScreen(screenAtOffset(win:screen(), offset))
end

local function moveToScreenAtOffset(win, offset)
  moveToScreen(win, screenAtOffset(win:screen(), offset))
end

local function moveToScreenIndex(win, i)
  moveToScreen(win, sortedScreens(true)[i])
end

local function focusDirection(win, dx, dy)
  local f = win:frame()
  local ox, oy = f.x + f.w / 2, f.y + f.h / 2
  local ranked = {}
  for _, c in ipairs(whitelistedWindows(findScreen(f), win)) do
    local vx, vy = c.x - ox, c.y - oy
    local along = vx * dx + vy * dy
    if along > 0 then
      local dist = sqrt(vx * vx + vy * vy)
      c.score = dist / sqrt((1 + along / dist) / 2)
      ranked[#ranked + 1] = c
    end
  end
  table.sort(ranked, function(a, b)
    return a.score < b.score
  end)
  for _, c in ipairs(ranked) do
    if c.win:focus() then
      return
    end
  end
end

local function applier(fn, ...)
  local args = table.pack(...)
  if type(fn) == "string" then
    local method = fn
    fn = function(win, ...)
      win[method](win, ...)
    end
  end
  return function(win)
    fn(win, table.unpack(args, 1, args.n))
  end
end

local function onFocused(fn, ...)
  local apply = applier(fn, ...)
  return function()
    local win = focusedWindow()
    if win then
      apply(win)
    end
  end
end

local function onAll(fn, ...)
  local apply = applier(fn, ...)
  return function()
    for _, c in ipairs(whitelistedWindows(mainScreen())) do
      if c.win:isStandard() then
        apply(c.win)
      end
    end
  end
end

local bindings = {
  { {}, "[", onFocused(focusScreenAtOffset, -1) },
  { {}, "]", onFocused(focusScreenAtOffset, 1) },
  { { "alt" }, "[", onFocused(moveToScreenAtOffset, -1) },
  { { "alt" }, "]", onFocused(moveToScreenAtOffset, 1) },
  { { "cmd" }, "[", onFocused(moveToScreenAtOffset, -1) },
  { { "cmd" }, "]", onFocused(moveToScreenAtOffset, 1) },

  { {}, ";", onFocused(moveToFraction, 0, 0, 1, 1) },
  { {}, "'", onFocused("maximize") },
  { { "cmd" }, ";", onAll(moveToFraction, 0, 0, 1, 1) },
  { { "cmd" }, "'", onAll("maximize") },

  { {}, "h", onFocused(focusDirection, -1, 0) },
  { {}, "j", onFocused(focusDirection, 0, 1) },
  { {}, "k", onFocused(focusDirection, 0, -1) },
  { {}, "l", onFocused(focusDirection, 1, 0) },

  { {}, "p", onFocused(centerWithSize, 1300, 810) },
  { { "cmd" }, "p", onFocused("centerOnScreen", nil, true) },
  { { "alt" }, "p", onFocused(moveToFraction, 1 / 3, 0, 2 / 3, 1) },
  { { "ctrl" }, "p", onFocused(moveToFraction, 0, 1 / 3, 1, 2 / 3) },

  { { "cmd" }, "h", onFocused(moveToFraction, 0, 0, 1 / 2, 1) },
  { { "cmd" }, "j", onFocused(moveToFraction, 0, 1 / 2, 1, 1) },
  { { "cmd" }, "k", onFocused(moveToFraction, 0, 0, 1, 1 / 2) },
  { { "cmd" }, "l", onFocused(moveToFraction, 1 / 2, 0, 1, 1) },

  { { "cmd" }, "y", onFocused(moveToFraction, 0, 0, 2 / 3, 1) },
  { { "cmd" }, "u", onFocused(moveToFraction, 0, 1 / 3, 1, 1) },
  { { "cmd" }, "i", onFocused(moveToFraction, 0, 0, 1, 2 / 3) },
  { { "cmd" }, "o", onFocused(moveToFraction, 1 / 3, 0, 1, 1) },

  { { "alt" }, "y", onFocused(moveToFraction, 0, 0, 1 / 3, 1) },
  { { "alt" }, "u", onFocused(moveToFraction, 0, 2 / 3, 1, 1) },
  { { "alt" }, "i", onFocused(moveToFraction, 0, 0, 1, 1 / 3) },
  { { "alt" }, "o", onFocused(moveToFraction, 2 / 3, 0, 1, 1) },

  { {}, "Left", onFocused(moveToFraction, 0, 0, 1 / 2, 1 / 2) },
  { {}, "Down", onFocused(moveToFraction, 0, 1 / 2, 1 / 2, 1) },
  { {}, "Up", onFocused(moveToFraction, 1 / 2, 0, 1, 1 / 2) },
  { {}, "Right", onFocused(moveToFraction, 1 / 2, 1 / 2, 1, 1) },

  { { "ctrl" }, "h", onFocused(nudge, -STEP, 0, 0, 0), repeats = true },
  { { "ctrl" }, "j", onFocused(nudge, 0, STEP, 0, 0), repeats = true },
  { { "ctrl" }, "k", onFocused(nudge, 0, -STEP, 0, 0), repeats = true },
  { { "ctrl" }, "l", onFocused(nudge, STEP, 0, 0, 0), repeats = true },
  { { "shift" }, "h", onFocused(nudge, 0, 0, -STEP, 0), repeats = true },
  { { "shift" }, "j", onFocused(nudge, 0, 0, 0, STEP), repeats = true },
  { { "shift" }, "k", onFocused(nudge, 0, 0, 0, -STEP), repeats = true },
  { { "shift" }, "l", onFocused(nudge, 0, 0, STEP, 0), repeats = true },
}

for i = 1, 3 do
  local key = tostring(i)
  bindings[#bindings + 1] = {
    {},
    key,
    function()
      focusScreen(sortedScreens(true)[i])
    end,
  }
  bindings[#bindings + 1] = { { "cmd" }, key, onFocused(moveToScreenIndex, i) }
end

for _, b in ipairs(bindings) do
  Hyper:bind(b[1], b[2], b[3], nil, b.repeats and b[3] or nil)
end
