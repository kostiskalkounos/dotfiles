local hotkey = require("hs.hotkey")

Hyper = hotkey.modal.new()

hotkey.bind({}, "F18", function()
  Hyper:enter()
end, function()
  Hyper:exit()
end)

require("hammerspoon.apps")
require("hammerspoon.theme")
require("hammerspoon.window")
