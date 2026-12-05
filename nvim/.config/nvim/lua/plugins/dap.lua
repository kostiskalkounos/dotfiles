local WINDOW_KEYS = {
  ["<M-s>"] = "dapui_scopes",
  ["<M-t>"] = "dapui_stacks",
  ["<M-b>"] = "dapui_breakpoints",
  ["<M-w>"] = "dapui_watches",
  ["<M-r>"] = "dap-repl",
  ["<M-c>"] = "dapui_console",
  ["<M-e>"] = "editor",
}

local function maven_project_name()
  local pom = vim.fs.find("pom.xml", { path = vim.fn.expand("%:p:h"), upward = true })[1]
  if not pom then
    return nil
  end
  local xml = table.concat(vim.fn.readfile(pom), "\n")
  if xml:match("<packaging>%s*pom%s*</packaging>") then
    return nil
  end
  return (xml:gsub("<parent>.-</parent>", ""):match("<artifactId>%s*([%w%.%-_${}]+)%s*</artifactId>"))
end

local function java_configurations()
  local configs = {
    {
      name = "Debug Launch",
      type = "java",
      request = "launch",
      projectName = maven_project_name,
      vmArgs = "-Xmx4g",
    },
    {
      name = "Debug Attach (port)",
      type = "java",
      request = "attach",
      projectName = maven_project_name,
      hostName = "127.0.0.1",
      port = function()
        return tonumber(vim.fn.input("Enter debug port: "))
      end,
    },
  }
  for _, port in ipairs({ 8000, 8001, 8002 }) do
    configs[#configs + 1] = {
      name = ("Debug Attach (%d)"):format(port),
      type = "java",
      request = "attach",
      projectName = maven_project_name,
      hostName = "127.0.0.1",
      port = port,
    }
  end
  configs[#configs + 1] = {
    name = "Debug Non-Project class",
    type = "java",
    request = "launch",
    program = "${file}",
  }
  return configs
end

return {
  {
    "mfussenegger/nvim-dap",
    dependencies = {
      "nvim-neotest/nvim-nio",
      "rcarriga/nvim-dap-ui",
      { "leoluz/nvim-dap-go", opts = {} },
      { "theHamsta/nvim-dap-virtual-text", opts = { virt_text_pos = "eol" } },
    },
    config = function()
      local dapui = require("dapui")
      local d = require("dap")

      local sign = vim.fn.sign_define
      sign("DapBreakpoint", { text = "", texthl = "DiagnosticSignError" })
      sign("DapBreakpointCondition", { text = "", texthl = "DiagnosticError" })
      sign("DapStopped", { text = "󰁕 ", texthl = "DiagnosticWarn", linehl = "DapStoppedLine" })
      sign("DapBreakpointRejected", { text = "", texthl = "DiagnosticError" })
      sign("DapLogPoint", { text = "󰁕 ", texthl = "DiagnosticInfo" })

      vim.api.nvim_create_autocmd("FileType", {
        group = vim.api.nvim_create_augroup("DapReplAutocomplete", { clear = true }),
        pattern = "dap-repl",
        callback = function()
          require("dap.ext.autocompl").attach()
        end,
      })

      dapui.setup({
        icons = { expanded = "", collapsed = "", current_frame = "" },
        mappings = {
          expand = { "<cr>", "<2-LeftMouse>" },
          open = "o",
          remove = "d",
          edit = "e",
          repl = "r",
          toggle = "t",
        },
        expand_lines = true,
        force_buffers = true,
        layouts = {
          {
            position = "left",
            size = 0.30,
            elements = {
              { id = "scopes", size = 0.38 },
              { id = "watches", size = 0.16 },
              { id = "stacks", size = 0.28 },
              { id = "breakpoints", size = 0.18 },
            },
          },
          {
            position = "bottom",
            size = 0.30,
            elements = {
              { id = "repl", size = 0.50 },
              { id = "console", size = 0.50 },
            },
          },
        },
        floating = { border = "rounded", mappings = { close = { "q", "<Esc>" } } },
        windows = { indent = 1 },
        render = { indent = 1 },
        controls = {
          enabled = true,
          element = "repl",
          icons = {
            pause = "",
            play = "",
            step_into = "",
            step_over = "",
            step_out = "",
            step_back = "",
            run_last = "",
            terminate = "",
            disconnect = "",
          },
        },
      })

      local function focus(element)
        for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
          local ft = vim.bo[vim.api.nvim_win_get_buf(win)].filetype
          if ft == element or (element == "editor" and d.configurations[ft]) then
            vim.api.nvim_set_current_win(win)
            return
          end
        end
      end

      local function session_start()
        dapui.open()
        for lhs, element in pairs(WINDOW_KEYS) do
          vim.keymap.set("n", lhs, function()
            focus(element)
          end, { silent = true })
        end
      end

      local function session_end()
        dapui.close()
        for lhs in pairs(WINDOW_KEYS) do
          pcall(vim.keymap.del, "n", lhs)
        end
      end

      d.listeners.before.attach.session = session_start
      d.listeners.before.launch.session = session_start
      d.listeners.before.event_terminated.session = session_end
      d.listeners.before.event_exited.session = session_end

      d.configurations.java = java_configurations()
    end,
  },
}
