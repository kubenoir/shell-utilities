-- Keys that need no plugin. The others are next to the plugin they belong to.
local map = vim.keymap.set

map('n', '<Esc>', '<Cmd>nohlsearch<CR>')
map('n', '<leader>w', '<Cmd>write<CR>', { desc = 'Write file' })
map('n', '<leader>q', '<Cmd>quit<CR>', { desc = 'Close window' })
map({ 'n', 'x' }, '<leader>y', '"+y', { desc = 'Yank to system clipboard' })
map({ 'n', 'x' }, '<leader>p', '"+p', { desc = 'Paste from system clipboard' })
for _, key in ipairs({ 'h', 'j', 'k', 'l' }) do
  map('n', '<C-' .. key .. '>', '<C-w>' .. key, { desc = 'Go to window ' .. key })
end

map('n', '<leader>xx', function()
  vim.diagnostic.setqflist()
end, { desc = 'List diagnostics of the project' })
map('n', '<leader>xb', function()
  vim.diagnostic.setloclist()
end, { desc = 'List diagnostics of the buffer' })
map('n', '<leader>xd', function()
  vim.diagnostic.open_float()
end, { desc = 'Show diagnostic of the line' })

-- One shell at the bottom that can be shown and hidden
local terminal
map('n', '<leader>tt', function()
  local window = terminal and vim.fn.bufwinid(terminal) or -1
  if window ~= -1 then
    vim.api.nvim_win_hide(window)
    return
  end
  vim.cmd('botright 15split')
  if terminal and vim.api.nvim_buf_is_valid(terminal) then
    vim.api.nvim_win_set_buf(0, terminal)
  else
    vim.cmd.terminal()
    terminal = vim.api.nvim_get_current_buf()
  end
  vim.cmd.startinsert()
end, { desc = 'Show or hide the terminal' })
map('t', '<Esc><Esc>', '<C-\\><C-n>', { desc = 'Leave terminal mode' })

vim.diagnostic.config({
  severity_sort = true,
  virtual_text = { spacing = 2, prefix = '●' },
  signs = { text = { 'E', 'W', 'I', 'H' } },
  float = { source = true },
})
