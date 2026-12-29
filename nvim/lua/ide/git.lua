require('gitsigns').setup({
  on_attach = function(buffer)
    local gitsigns = require('gitsigns')
    local function map(mode, keys, action, desc)
      vim.keymap.set(mode, keys, action, { buffer = buffer, desc = desc })
    end
    -- In diff mode ]c and [c keep their original meaning
    local function jump(key, direction)
      return function()
        if vim.wo.diff then
          vim.cmd.normal({ key, bang = true })
        else
          gitsigns.nav_hunk(direction)
        end
      end
    end
    local function selection()
      return { vim.fn.line('.'), vim.fn.line('v') }
    end
    map('n', ']c', jump(']c', 'next'), 'Next Git change')
    map('n', '[c', jump('[c', 'prev'), 'Previous Git change')
    map('n', '<leader>gp', gitsigns.preview_hunk, 'Preview change')
    map('n', '<leader>gs', gitsigns.stage_hunk, 'Stage or unstage change')
    map('n', '<leader>gr', gitsigns.reset_hunk, 'Reset change')
    map('x', '<leader>gs', function()
      gitsigns.stage_hunk(selection())
    end, 'Stage selected lines')
    map('x', '<leader>gr', function()
      gitsigns.reset_hunk(selection())
    end, 'Reset selected lines')
    map('n', '<leader>gb', function()
      gitsigns.blame_line({ full = true })
    end, 'Blame line')
    map('n', '<leader>gB', gitsigns.blame, 'Blame file')
    map('n', '<leader>gd', gitsigns.diffthis, 'Diff with the index')
  end,
})

vim.keymap.set('n', '<leader>gl', MiniExtra.pickers.git_commits, { desc = 'Commits' })
vim.keymap.set('n', '<leader>gh', MiniExtra.pickers.git_hunks, { desc = 'Changes of the repository' })
