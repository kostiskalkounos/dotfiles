local launchOrFocusByBundleID = require("hs.application").launchOrFocusByBundleID

-- BundleID: osascript -e 'id of app "name"'
local appBindings = {
  {
    mods = {},
    apps = {
      a = "net.kovidgoyal.kitty",
      c = "com.apple.iCal",
      d = "net.imput.helium",
      e = "com.apple.mail",
      f = "com.apple.finder",
      g = "com.apple.systempreferences",
      q = "org.whispersystems.signal-desktop",
      r = "com.apple.Notes",
      s = "com.apple.Safari",
      t = "com.apple.calculator",
      v = "com.apple.reminders",
      w = "net.whatsapp.WhatsApp",
      x = "com.apple.AppStore",
      z = "com.apple.ActivityMonitor",
    },
  },
  {
    mods = { "cmd" },
    apps = {
      e = "com.mongodb.compass",
      q = "com.jetbrains.intellij",
      w = "com.usebruno.app",
    },
  },
}

for _, binding in ipairs(appBindings) do
  for key, bundleID in pairs(binding.apps) do
    Hyper:bind(binding.mods, key, function()
      launchOrFocusByBundleID(bundleID)
    end)
  end
end
