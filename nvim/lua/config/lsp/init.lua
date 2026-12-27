-- Informative diagnostic presenttion without being noisy
vim.diagnostic.config({
  underline = true,
  virtual_text = {
    spacing = 2,
    prefix = "●",
    severity = { min = vim.diagnostic.severity.WARN },
  },
  signs = true,
  update_in_insert = false,
  severity_sort = true,
})

-- Standard on_attach sets buffer local keymaps and options
local function on_attach(client, bufnr)
  local map = function(mode, lhs, rhs, desc)
    vim.keymap.set(mode, lhs, rhs, { buffer = bufnr, silent = true, desc = desc })
  end

  -- LSP keymaps
  map("n", "gd", vim.lsp.buf.definition, "Go to definition")
  map("n", "gD", vim.lsp.buf.declaration, "Go to declaration")
  map("n", "gr", vim.lsp.buf.references, "List references")
  map("n", "gi", vim.lsp.buf.implementation, "Go to implementation")
  map("n", "gt", vim.lsp.buf.type_definition, "Type definition")
  if client.name == "monkeyc-lsp" then
    -- Garmin's server returns HTML hover and errors on signature help
    -- without a context; the plugin wraps both.
    map("n", "K", require("garmin-monkeyc").hover, "Hover")
    map({ "n", "i" }, "<C-k>", require("garmin-monkeyc").signature_help, "Signature help")
  else
    map("n", "K", vim.lsp.buf.hover, "Hover")
  end
  map("n", "<leader>rn", vim.lsp.buf.rename, "Rename symbol")
  map("n", "<leader>ca", vim.lsp.buf.code_action, "Code action")

  -- Format command that prefers server formatting when available
  vim.api.nvim_buf_create_user_command(bufnr, "LspFormat", function()
    vim.lsp.buf.format({ async = true })
  end, { desc = "Format current buffer with LSP or formatter" })

end

-- Completion capabilities negotiated with nvim-cmp if present
local capabilities = vim.lsp.protocol.make_client_capabilities()
do
  local ok, cmp_lsp = pcall(require, "cmp_nvim_lsp")
  if ok then
    capabilities = cmp_lsp.default_capabilities(capabilities)
  end
end

vim.lsp.config("lua_ls", {
  on_attach = on_attach,
  capabilities = capabilities,
  -- TODO: remove this currently Mason version of lua-lsp is not working well on arch
  cmd = { "/usr/bin/lua-language-server" },
  settings = {
    Lua = {
      diagnostics = {
        globals = { "vim" },
      },
      workspace = { checkThirdParty = false },
      telemetry = { enable = false },
    },
  },
})

-- TypeScript / JavaScript / Vue
--
-- ts_ls -> Vue projects (with the Vue TS plugin) and TypeScript < 7
-- tsc   -> TypeScript >= 7 (the native compiler; `--lsp` only exists there)
--
-- Decided per buffer through root_dir, so opening a second project in the
-- same session is handled too. Adapted from StevanFreeborn/nvim-config.

local TS_MARKERS = { "tsconfig.json", "jsconfig.json", "package.json", ".git" }

--- Read and decode a JSON file located under {root}.
---@param root string
---@param ... string Path segments relative to {root}
---@return table?
local function read_json(root, ...)
  local path = vim.fs.joinpath(root, ...)
  local ok, lines = pcall(vim.fn.readfile, path)

  if not ok or type(lines) ~= "table" or #lines == 0 then
    return nil
  end

  local decoded_ok, decoded = pcall(vim.json.decode, table.concat(lines, "\n"))

  return decoded_ok and decoded or nil
end

--- True when the project at {root} is a Vue/Nuxt project.
---@param root string
---@return boolean
local function is_vue_project(root)
  local pkg = read_json(root, "package.json")

  if pkg then
    local deps = vim.tbl_extend("force", pkg.dependencies or {}, pkg.devDependencies or {})

    if deps.vue or deps.nuxt or deps["@vue/compiler-sfc"] then
      return true
    end
  end

  return vim.fn.glob(vim.fs.joinpath(root, "vue.config.*")) ~= ""
end

--- Major version of the TypeScript compiler installed in the project, if any.
---@param root string
---@return integer?
local function ts_major(root)
  local pkg = read_json(root, "node_modules", "typescript", "package.json")

  if not pkg or type(pkg.version) ~= "string" then
    return nil
  end

  return tonumber(pkg.version:match("^(%d+)"))
end

--- Project root for TypeScript/JavaScript buffers.
---@param bufnr integer
---@return string?
local function ts_root(bufnr)
  return vim.fs.root(bufnr, TS_MARKERS)
end

local vue_plugin_path = vim.fs.joinpath(
  vim.fn.stdpath("data"),
  "mason",
  "packages",
  "vue-language-server",
  "node_modules",
  "@vue",
  "language-server"
)

-- The Vue TypeScript plugin is only loaded when the language server is actually
-- installed; a dangling `location` makes ts_ls log errors on every start.
local ts_init_options = {}

if vim.uv.fs_stat(vue_plugin_path) then
  ts_init_options.plugins = {
    {
      name = "@vue/typescript-plugin",
      location = vue_plugin_path,
      languages = { "vue" },
      configNamespace = "typescript",
    },
  }
end

vim.lsp.config("ts_ls", {
  on_attach = on_attach,
  capabilities = capabilities,
  filetypes = { "typescript", "javascript", "javascriptreact", "typescriptreact", "vue" },
  init_options = ts_init_options,
  root_dir = function(bufnr, on_dir)
    local root = ts_root(bufnr)

    if not root then
      return
    end

    if is_vue_project(root) then
      on_dir(root)
      return
    end

    local major = ts_major(root)

    if not major or major < 7 then
      on_dir(root)
    end
  end,
})

-- `tsc` replaces the deprecated `tsgo` config. It resolves node_modules/.bin
-- itself and only attaches when a binary supporting `--lsp` exists.
local base_tsc_root_dir = vim.lsp.config.tsc and vim.lsp.config.tsc.root_dir

vim.lsp.config("tsc", {
  on_attach = on_attach,
  capabilities = capabilities,
  -- lspconfig's cmd looks the binary up in a cache keyed by root_dir and
  -- falls back to a bare `tsc` on PATH; use the workspace binary directly.
  cmd = function(dispatchers, config)
    return vim.lsp.rpc.start({ config.root_dir .. "/node_modules/.bin/tsc", "--lsp", "--stdio" }, dispatchers)
  end,
  root_dir = function(bufnr, on_dir)
    local root = ts_root(bufnr)

    if not root then
      return
    end

    if is_vue_project(root) then
      return
    end

    if (ts_major(root) or 0) < 7 then
      return
    end

    if base_tsc_root_dir then
      base_tsc_root_dir(bufnr, on_dir)
    else
      on_dir(root)
    end
  end,
})
vim.lsp.enable("tsc")

vim.lsp.config("vue_ls", {
  on_attach = on_attach,
  capabilities = capabilities,
  root_dir = function(bufnr, on_dir)
    local root = ts_root(bufnr)

    if root and is_vue_project(root) then
      on_dir(root)
    end
  end,
})

return {
  on_attach = on_attach,
  capabilities = capabilities,
}
