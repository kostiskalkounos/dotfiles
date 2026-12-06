local jdtls = require("jdtls")

local fs = vim.fs
local uv = vim.uv

local home = os.getenv("HOME") or ""
local data = vim.fn.stdpath("data")
local mason = data .. "/mason"
local jdtls_config = uv.os_uname().machine == "arm64" and "config_mac_arm" or "config_mac"
local root_dir = fs.root(0, { ".git", "mvnw", "gradlew" }) or vim.fn.getcwd()
local project_name = fs.basename(root_dir)

local workspace_dir = data .. "/jdtls/" .. project_name .. "-" .. vim.fn.sha256(root_dir):sub(1, 8)

local java = require("config.java")
local bundles = java.bundles(mason)
local extendedClientCapabilities = jdtls.extendedClientCapabilities
extendedClientCapabilities.resolveAdditionalTextEditsSupport = true

local config = {
  cmd = {
    "java",
    "-Declipse.application=org.eclipse.jdt.ls.core.id1",
    "-Dosgi.bundles.defaultStartLevel=4",
    "-Declipse.product=org.eclipse.jdt.ls.core.product",
    "-Dlog.level=WARNING",
    "-javaagent:" .. mason .. "/share/jdtls/lombok.jar",
    "-Xmx4g",
    "-XX:+UseG1GC",
    "-XX:+UseStringDeduplication",
    "--add-modules=ALL-SYSTEM",
    "--add-opens",
    "java.base/java.util=ALL-UNNAMED",
    "--add-opens",
    "java.base/java.lang=ALL-UNNAMED",
    "-jar",
    mason .. "/share/jdtls/plugins/org.eclipse.equinox.launcher.jar",
    "-configuration",
    mason .. "/packages/jdtls/" .. jdtls_config,
    "-data",
    workspace_dir,
  },
  root_dir = root_dir,
  capabilities = require("blink.cmp").get_lsp_capabilities(),
  settings = {
    java = {
      autobuild = { enabled = false },
      configuration = {
        updateBuildConfiguration = "interactive",
        -- runtimes = {
        --   {
        --     name = "JavaSE-26",
        --     path = "/Library/Java/JavaVirtualMachines/openjdk.jdk/Contents/Home",
        --     default = true,
        --   },
        --   {
        --     name = "JavaSE-26",
        --     path = "/Library/Java/JavaVirtualMachines/temurin-26.jdk/Contents/Home",
        --   },
        -- },
      },
      contentProvider = { preferred = "fernflower" },
      eclipse = { downloadSources = true },
      maven = { downloadSources = true },
      maxConcurrentBuilds = 2,
      implementationsCodeLens = { enabled = false },
      referencesCodeLens = { enabled = false },
      references = { includeDecompiledSources = true },
      format = { enabled = true },
      saveActions = { organizeImports = false },
      signatureHelp = { enabled = true },
      completion = {
        maxResults = 20,
        importOrder = { "java", "javax", "com", "org" },
        favoriteStaticMembers = {
          "org.hamcrest.MatcherAssert.assertThat",
          "org.hamcrest.Matchers.*",
          "org.hamcrest.CoreMatchers.*",
          "org.junit.jupiter.api.Assertions.*",
          "java.util.Objects.requireNonNull",
          "java.util.Objects.requireNonNullElse",
          "org.mockito.Mockito.*",
        },
      },
      sources = { organizeImports = { starThreshold = 9999, staticStarThreshold = 9999 } },
      codeGeneration = {
        toString = { template = "${object.className}{${member.name()}=${member.value}, ${otherMembers}}" },
        useBlocks = true,
      },
    },
  },
  init_options = {
    bundles = bundles,
    extendedClientCapabilities = extendedClientCapabilities,
  },
}

local function jdtls_goto_subjects()
  require("jdtls.tests").goto_subjects()
end

local function jdtls_generate()
  require("jdtls.tests").generate()
end

config.on_attach = function(_, bufnr)
  java.setup_dap_once(workspace_dir)

  local set = vim.keymap.set
  local opts = { silent = true, buffer = bufnr }

  set("n", "<F9>", jdtls.test_class, opts)
  set("n", "<F10>", jdtls.test_nearest_method, opts)
  set("n", "<leader><Tab>", jdtls_goto_subjects, opts)
  set("n", "<leader><S-Tab>", jdtls_generate, opts)
end

jdtls.start_or_attach(config)
