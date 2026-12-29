-- Treesitter and the modules of mini.nvim
local map = vim.keymap.set

-- Treesitter: highlighting and folds where a parser exists, else the regex syntax of Vim
vim.treesitter.language.register('terraform', 'terraform-vars')
vim.api.nvim_create_autocmd('FileType', {
  group = vim.api.nvim_create_augroup('ide_treesitter', {}),
  callback = function(event)
    local stat = vim.uv.fs_stat(event.file)
    if (stat and stat.size > 1024 * 1024) or not pcall(vim.treesitter.start, event.buf) then
      return
    end
    vim.wo[0][0].foldmethod = 'expr'
    vim.wo[0][0].foldexpr = 'v:lua.vim.treesitter.foldexpr()'
    if vim.tbl_contains({ 'terraform', 'terraform-vars', 'hcl', 'hcl.packer' }, event.match) then
      vim.bo[event.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
    end
  end,
})

-- Letters by default; set it to 1 before this point (options.lua) if your terminal has a Nerd Font
require('mini.icons').setup({ style = vim.g.kubenoir_nerd_font == 1 and 'glyph' or 'ascii' })
require('mini.pairs').setup()
require('mini.surround').setup()

-- Finder
require('mini.pick').setup()
require('mini.extra').setup()
local pick, extra = MiniPick.builtin, MiniExtra.pickers
map('n', '<leader>ff', pick.files, { desc = 'Files' })
map('n', '<leader>fg', pick.grep_live, { desc = 'Text in files' })
map('n', '<leader>fb', pick.buffers, { desc = 'Open buffers' })
map('n', '<leader>fh', pick.help, { desc = 'Help' })
map('n', '<leader>fr', extra.oldfiles, { desc = 'Recent files' })
map('n', '<leader>fk', extra.keymaps, { desc = 'Keys' })
map('n', '<leader>fd', extra.diagnostic, { desc = 'Diagnostics' })
map('n', '<leader>fs', function()
  extra.lsp({ scope = 'document_symbol' })
end, { desc = 'Symbols of the file' })

-- Explorer: columns, "=" writes the changes made in them. Deleted files go to a trash directory.
require('mini.files').setup({ options = { permanent_delete = false }, windows = { preview = true } })
map('n', '<leader>e', function()
  if not MiniFiles.close() then
    local name = vim.api.nvim_buf_get_name(0)
    MiniFiles.open(vim.uv.fs_stat(name) and name or nil)
  end
end, { desc = 'File explorer' })

-- Snippets: snippets/<part of the file type>.json, so yaml.ansible reads yaml.json and ansible.json
require('mini.snippets').setup({
  snippets = {
    function()
      return vim.tbl_map(function(part)
        return MiniSnippets.read_file(vim.fs.joinpath(vim.fn.stdpath('config'), 'snippets', part .. '.json'))
      end, vim.split(vim.bo.filetype, '.', { plain = true }))
    end,
  },
})

-- Completion from the language server, else from the open buffers
require('mini.completion').setup({ lsp_completion = { source_func = 'omnifunc', auto_setup = false } })
map('i', '<Tab>', function()
  return vim.fn.pumvisible() == 1 and '<C-n>' or '<Tab>'
end, { expr = true, desc = 'Next completion' })
map('i', '<S-Tab>', function()
  return vim.fn.pumvisible() == 1 and '<C-p>' or '<S-Tab>'
end, { expr = true, desc = 'Previous completion' })

-- Key hints
local clue = require('mini.clue')
clue.setup({
  window = { delay = 400, config = { width = 'auto' } },
  triggers = {
    { mode = 'n', keys = '<Leader>' },
    { mode = 'x', keys = '<Leader>' },
    { mode = 'n', keys = 'g' },
    { mode = 'x', keys = 'g' },
    { mode = 'n', keys = '[' },
    { mode = 'n', keys = ']' },
    { mode = 'n', keys = '<C-w>' },
    { mode = 'n', keys = 'z' },
    { mode = 'n', keys = '"' },
    { mode = 'n', keys = "'" },
  },
  clues = {
    { mode = 'n', keys = '<Leader>c', desc = '+Code' },
    { mode = 'n', keys = '<Leader>d', desc = '+Debug and test' },
    { mode = 'n', keys = '<Leader>f', desc = '+Find' },
    { mode = 'n', keys = '<Leader>g', desc = '+Git' },
    { mode = 'n', keys = '<Leader>t', desc = '+Terminal' },
    { mode = 'n', keys = '<Leader>x', desc = '+Diagnostics' },
    clue.gen_clues.g(),
    clue.gen_clues.square_brackets(),
    clue.gen_clues.windows(),
    clue.gen_clues.z(),
    clue.gen_clues.registers(),
    clue.gen_clues.marks(),
  },
})
