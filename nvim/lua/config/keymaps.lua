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

-- Copy diagnostics on the current line to the clipboard
map("n", "<leader>cy", function()
  local lnum = vim.api.nvim_win_get_cursor(0)[1] - 1
  local diagnostics = vim.diagnostic.get(0, { lnum = lnum })

  if #diagnostics == 0 then
    vim.notify("No diagnostics on current line", vim.log.levels.INFO)
    return
  end

  local severities = { "ERROR", "WARN", "INFO", "HINT" }
  local lines = {}

  for _, diagnostic in ipairs(diagnostics) do
    local source = diagnostic.source and (" [" .. diagnostic.source .. "]") or ""
    local code = diagnostic.code and (" (" .. diagnostic.code .. ")") or ""
    table.insert(lines, string.format(
      "%s:%d:%d: %s%s%s: %s",
      vim.fn.expand("%:."),
      diagnostic.lnum + 1,
      diagnostic.col + 1,
      severities[diagnostic.severity] or "UNKNOWN",
      source,
      code,
      diagnostic.message
    ))
  end

  vim.fn.setreg("+", table.concat(lines, "\n"))
  vim.notify(string.format("Copied %d diagnostic(s)", #diagnostics), vim.log.levels.INFO)
end, vim.tbl_extend("force", o, { desc = "Copy diagnostics on current line" }))
