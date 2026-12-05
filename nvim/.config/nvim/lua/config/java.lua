local M = {}

local fs = vim.fs
local uv = vim.uv

local bundles = nil
local dap_ready = {}

function M.bundles(mason)
  if bundles then
    return bundles
  end

  bundles = {}
  local debug_jar = mason .. "/share/java-debug-adapter/com.microsoft.java.debug.plugin.jar"
  if uv.fs_stat(debug_jar) then
    table.insert(bundles, debug_jar)
  end

  local exclude = {
    ["com.microsoft.java.test.runner-jar-with-dependencies.jar"] = true,
    ["jacocoagent.jar"] = true,
  }

  local builtin = {}
  for name in fs.dir(mason .. "/share/jdtls/plugins") do
    builtin[name] = true
  end
  local test_dir = mason .. "/share/java-test"
  local seen = {}
  if uv.fs_stat(test_dir) then
    for name, type in fs.dir(test_dir) do
      if (type == "file" or type == "link") and name:sub(-4) == ".jar" and not exclude[name] and not builtin[name] then
        local path = test_dir .. "/" .. name
        local real = uv.fs_realpath(path) or path
        if not seen[real] then
          seen[real] = true
          table.insert(bundles, path)
        end
      end
    end
  end
  table.sort(bundles)

  vim.env.MASON = vim.env.MASON or mason
  vim.list_extend(bundles, require("spring_boot").java_extensions())

  return bundles
end

function M.setup_dap_once(workspace_dir)
  if dap_ready[workspace_dir] then
    return
  end
  dap_ready[workspace_dir] = true
  require("jdtls").setup_dap({
    hotcodereplace = "auto",
    config_overrides = {},
  })
  require("jdtls.dap").setup_dap_main_class_configs()
end

return M
