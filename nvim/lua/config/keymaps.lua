local map = vim.keymap.set
local o = { noremap = true, silent = true }

-- Clear search highlights when pressing <Esc>
map("n", "<esc>", "<cmd>nohlsearch<cr>", vim.tbl_extend("force", o, { desc = "Clear search" }))

-- Navigate between split windows using Ctrl + h/j/k/l
map("n", "<C-h>", "<C-w>h", o)
map("n", "<C-j>", "<C-w>j", o)
map("n", "<C-k>", "<C-w>k", o)
map("n", "<C-l>", "<C-w>l", o)

-- Resize splits using Alt + Arrow keys
map("n", "<A-Left>", "<cmd>vertical resize -2<cr>", o)
map("n", "<A-Right>", "<cmd>vertical resize +2<cr>", o)
map("n", "<A-Up>", "<cmd>resize +1<cr>", o)
map("n", "<A-Down>", "<cmd>resize -1<cr>", o)

-- Tree Navigator
map("n", "<C-n>", "<cmd>NvimTreeToggle<cr>", o)

-- Command Line
map("c", "<C-a>", "<Home>", vim.tbl_extend("force", o, { silent = false }))
map("c", "<C-e>", "<End>", vim.tbl_extend("force", o, { silent = false }))

-- Telescope fuzzy finder
local builtin = require("telescope.builtin")
map("n", "<C-p>", builtin.find_files, vim.tbl_extend("force", o, { desc = "Telescope find files" }))
map("n", "<leader>ff", builtin.find_files, vim.tbl_extend("force", o, { desc = "Telescope find files" }))
map("n", "<leader>fg", builtin.live_grep, vim.tbl_extend("force", o, { desc = "Telescope live grep" }))
map("n", "<leader>fb", builtin.buffers, vim.tbl_extend("force", o, { desc = "Telescope buffers" }))
map("n", "<leader>fh", builtin.help_tags, vim.tbl_extend("force", o, { desc = "Telescope help tags" }))

vim.keymap.set("c", "%%", function()
  return vim.fn.expand("%:p:h")
end, { expr = true, replace_keycodes = false })

-- Copy diagnostics to the clipboard (replaces copy-diagnostics.nvim,
-- whose healthcheck is broken upstream)
local function copy_diagnostics(diagnostics)
  if #diagnostics == 0 then
    vim.notify("No diagnostics to copy", vim.log.levels.INFO)
    return
  end
  local lines = {}
  for _, d in ipairs(diagnostics) do
    table.insert(lines, string.format("%s:%d:%d: %s", vim.fn.expand("%"), d.lnum + 1, d.col + 1, d.message))
  end
  vim.fn.setreg("+", table.concat(lines, "\n"))
  vim.notify(string.format("Copied %d diagnostic(s)", #diagnostics), vim.log.levels.INFO)
end
map("n", "<leader>cy", function()
  copy_diagnostics(vim.diagnostic.get(0))
end, vim.tbl_extend("force", o, { desc = "Copy all diagnostics" }))
map("n", "<leader>cY", function()
  copy_diagnostics(vim.diagnostic.get(0, { lnum = vim.fn.line(".") - 1 }))
end, vim.tbl_extend("force", o, { desc = "Copy diagnostics on cursor line" }))
