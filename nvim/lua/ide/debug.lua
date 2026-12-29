-- Debugger and tests for Python and Java. The plugins are loaded at the first use of a key.
local mason = vim.fs.joinpath(vim.fn.stdpath('data'), 'mason')
local ready = false

local function dap()
  local client = require('dap')
  if not ready then
    ready = true
    vim.fn.sign_define('DapBreakpoint', { text = '●', texthl = 'DapBreakpoint' })
    vim.fn.sign_define('DapStopped', { text = '▶', texthl = 'DapStopped', linehl = 'DapStopped' })
    require('dap-view').setup({ auto_toggle = true })
    local python = mason .. '/packages/debugpy/venv/bin/python'
    if vim.fn.executable(python) == 1 then
      require('dap-python').setup(python)
    end
  end
  return client
end

-- Runs the test at the cursor or the tests of the class
local function test(scope)
  return function()
    dap()
    if vim.bo.filetype == 'java' then
      require('jdtls')[scope == 'method' and 'test_nearest_method' or 'test_class']()
    elseif vim.bo.filetype == 'python' then
      require('dap-python')[scope == 'method' and 'test_method' or 'test_class']()
    else
      vim.notify('Tests are set up for Java and Python only', vim.log.levels.WARN)
    end
  end
end

local function map(keys, action, desc)
  vim.keymap.set('n', keys, action, { desc = desc })
end
for keys, entry in pairs({
  ['<leader>db'] = { 'toggle_breakpoint', 'Breakpoint' },
  ['<leader>dc'] = { 'continue', 'Start or continue' },
  ['<leader>di'] = { 'step_into', 'Step into' },
  ['<leader>do'] = { 'step_over', 'Step over' },
  ['<leader>dO'] = { 'step_out', 'Step out' },
  ['<leader>dq'] = { 'terminate', 'Stop' },
}) do
  map(keys, function()
    dap()[entry[1]]()
  end, entry[2])
end
map('<leader>dt', test('method'), 'Test at the cursor')
map('<leader>dT', test('class'), 'Tests of the class')
