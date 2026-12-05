local M = {}

local function fzf(picker)
  return function()
    require("fzf-lua")[picker]()
  end
end

local function float_dims(w, h)
  return { max_width = math.floor(vim.o.columns * w), max_height = math.floor(vim.o.lines * h) }
end

local function configure_diagnostics()
  local diag = vim.diagnostic
  local sev = diag.severity
  diag.config({
    float = { focusable = true, style = "minimal", source = true },
    signs = {
      text = {
        [sev.ERROR] = "",
        [sev.WARN] = "",
        [sev.INFO] = "",
        [sev.HINT] = "󰌶",
      },
    },
    severity_sort = true,
    jump = {
      on_jump = function(_, bufnr)
        diag.open_float({ bufnr = bufnr, scope = "cursor", focus = false })
      end,
    },
  })
end

local function on_attach(ev)
  local diag, lsp_buf = vim.diagnostic, vim.lsp.buf
  local function map(lhs, rhs)
    vim.keymap.set("n", lhs, rhs, { buffer = ev.buf, silent = true })
  end
  local function jump(count, severity)
    return function()
      diag.jump({ count = count, severity = severity })
    end
  end

  map("K", function()
    lsp_buf.hover(float_dims(0.7, 0.7))
  end)
  map("gs", function()
    lsp_buf.signature_help(float_dims(0.4, 0.5))
  end)
  map("<leader>r", lsp_buf.rename)

  map("[e", jump(-1, diag.severity.ERROR))
  map("]e", jump(1, diag.severity.ERROR))
  map("[w", jump(-1, diag.severity.WARN))
  map("]w", jump(1, diag.severity.WARN))
  map("<leader>Y", diag.setqflist)
  map("<leader>y", diag.setloclist)
  map("<leader>o", diag.open_float)

  map("<M-cr>", fzf("lsp_code_actions"))
  map("<leader>g", fzf("lsp_code_actions"))
  map("gD", fzf("lsp_declarations"))
  map("gd", fzf("lsp_definitions"))
  map("gh", fzf("lsp_typedefs"))
  map("gi", fzf("lsp_implementations"))
  map("gr", fzf("lsp_references"))
  map("<leader>I", fzf("lsp_incoming_calls"))
  map("<leader>O", fzf("lsp_outgoing_calls"))
  map("<leader>M", fzf("diagnostics_workspace"))
  map("<leader>m", fzf("diagnostics_document"))
  map("<leader>T", fzf("lsp_document_symbols"))
  map("<leader>t", fzf("lsp_live_workspace_symbols"))
  map("<leader>U", fzf("lsp_type_super"))
  map("<leader>u", fzf("lsp_type_sub"))
end

function M.setup()
  for _, lhs in ipairs({ "gra", "gri", "grn", "grr", "grt", "grx" }) do
    pcall(vim.keymap.del, { "n", "x" }, lhs)
  end

  local configured = false
  vim.api.nvim_create_autocmd("LspAttach", {
    group = vim.api.nvim_create_augroup("LspAttachKeymaps", { clear = true }),
    callback = function(ev)
      if not configured then
        configured = true
        configure_diagnostics()
      end
      on_attach(ev)
    end,
  })
end

return M
