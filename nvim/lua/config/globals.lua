local g = vim.g

-- Disable unused providers (silences checkhealth warnings about
-- missing neovim npm/gem packages; no plugin here needs them)
g.loaded_perl_provider = 0
g.loaded_node_provider = 0
g.loaded_ruby_provider = 0
