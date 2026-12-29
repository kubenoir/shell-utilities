local o = vim.o

vim.g.mapleader = ' '
vim.g.maplocalleader = ' '

-- Files must not be able to configure the editor
o.modeline = false
o.exrc = false
-- No contents of registers on disk: "<0"
o.shada = "'100,<0,s10,h"
-- The version checks of Terraform and Packer
vim.env.CHECKPOINT_DISABLE = '1'
-- Language providers for remote plugins are not used
for _, name in ipairs({ 'node', 'perl', 'python3', 'ruby' }) do
  vim.g['loaded_' .. name .. '_provider'] = 0
end

o.number = true
o.cursorline = true
o.signcolumn = 'yes'
o.scrolloff = 4
o.wrap = false
o.list = true
o.listchars = 'tab:» ,trail:·,nbsp:␣'
o.splitright = true
o.splitbelow = true
o.winborder = 'rounded'
o.showmode = false
o.laststatus = 3
o.statusline = '%!kubenoir#statusline#build()'

o.expandtab = true
o.shiftwidth = 2
o.softtabstop = 2
o.ignorecase = true
o.smartcase = true
o.undofile = true
o.confirm = true
o.updatetime = 300
o.timeoutlen = 500
o.completeopt = 'menuone,noselect,fuzzy,popup'
o.foldlevelstart = 99

local group = vim.api.nvim_create_augroup('ide_options', {})
vim.api.nvim_create_autocmd('FileType', {
  group = group,
  pattern = { 'java', 'groovy', 'python' },
  command = 'setlocal shiftwidth=4 softtabstop=4',
})
vim.api.nvim_create_autocmd('FileType', {
  group = group,
  pattern = { 'markdown', 'gitcommit' },
  command = 'setlocal wrap linebreak',
})
vim.api.nvim_create_autocmd('TextYankPost', {
  group = group,
  callback = function()
    vim.hl.on_yank()
  end,
})
