-- kubenoir: Neovim as an IDE for DevOps work. Needs Neovim 0.12 or newer.
-- SPDX-License-Identifier: MIT

if vim.fn.has('nvim-0.12') == 0 then
  vim.api.nvim_echo({ { 'This configuration needs Neovim 0.12 or newer.' } }, true, { err = true })
  return
end
vim.loader.enable()

require('ide.options')
require('ide.keymaps')
vim.fn['kubenoir#secrets#setup']()
vim.fn['kubenoir#filetype#setup']()
vim.cmd.colorscheme('kubenoir')

-- Without the plugins the editor still works: theme, file types, protection of secrets, basic keys
if require('ide.plugins').load() then
  require('ide.tools')
  require('ide.editor')
  require('ide.git')
  require('ide.format')
  -- KUBENOIR_SAFE=1 starts no external program for a project you do not trust
  if vim.env.KUBENOIR_SAFE ~= '1' then
    require('ide.lsp')
    require('ide.lint')
    require('ide.debug')
  end
end
