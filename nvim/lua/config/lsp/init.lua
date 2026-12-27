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

-- TS/Vue.js LSP configuration
local vue_language_server_path =
  vim.fn.expand("$MASON/packages" .. "/vue-language-server" .. "/node_modules/@vue/language-server")
local tsserver_filetypes = { "typescript", "javascript", "javascriptreact", "typescriptreact", "vue" }
local vue_plugin = {
  name = "@vue/typescript-plugin",
  location = vue_language_server_path,
  languages = { "vue" },
  configNamespace = "typescript",
}
-- TypeScript 7 is the native port: it ships no tsserver.js for ts_ls
-- to wrap, but serves LSP itself via `tsc --lsp`. Pick the server by
-- what the workspace actually installed.
local function workspace_typescript(bufnr)
  local dir = vim.fs.dirname(vim.api.nvim_buf_get_name(bufnr))
  for parent in vim.fs.parents(dir) do
    local ts_dir = parent .. "/node_modules/typescript"
    if vim.uv.fs_stat(ts_dir .. "/package.json") then
      return parent, vim.uv.fs_stat(ts_dir .. "/lib/tsserver.js") ~= nil
    end
  end
end

local function ts_root(bufnr, on_dir, native)
  local root, has_tsserver = workspace_typescript(bufnr)
  if root and has_tsserver ~= native then
    on_dir(root)
  elseif not root and not native then
    -- No workspace TypeScript: ts_ls with its bundled version
    on_dir(vim.fs.root(bufnr, { "package.json", ".git" }) or vim.fs.dirname(vim.api.nvim_buf_get_name(bufnr)))
  end
end

local ts_ls_config = {
  on_attach = on_attach,
  capabilities = capabilities,
  init_options = {
    plugins = {
      vue_plugin,
    },
  },
  filetypes = tsserver_filetypes,
  root_dir = function(bufnr, on_dir)
    -- Vue buffers still need ts_ls + the Vue plugin, even on TS 7
    if vim.bo[bufnr].filetype == "vue" then
      local root = workspace_typescript(bufnr)
      on_dir(root or vim.fs.root(bufnr, { "package.json", ".git" }))
    else
      ts_root(bufnr, on_dir, false)
    end
  end,
}
local vue_ls_config = {
  on_attach = on_attach,
  capabilities = capabilities,
}
vim.lsp.config("vue_ls", vue_ls_config)
vim.lsp.config("ts_ls", ts_ls_config)

-- Native TypeScript 7 server from the workspace's own tsc
vim.lsp.config("ts_native", {
  on_attach = on_attach,
  capabilities = capabilities,
  filetypes = { "typescript", "javascript", "javascriptreact", "typescriptreact" },
  root_dir = function(bufnr, on_dir)
    ts_root(bufnr, on_dir, true)
  end,
  cmd = function(dispatchers, config)
    return vim.lsp.rpc.start({ config.root_dir .. "/node_modules/.bin/tsc", "--lsp", "--stdio" }, dispatchers)
  end,
})
vim.lsp.enable("ts_native")

return {
  on_attach = on_attach,
  capabilities = capabilities,
}
