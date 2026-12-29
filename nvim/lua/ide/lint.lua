-- Linters that are not language servers. shellcheck runs in bash-language-server and
-- ansible-lint in ansible-language-server.
local lint = require('lint')

lint.linters_by_ft = {
  terraform = { 'tflint' },
  dockerfile = { 'hadolint' },
  ['yaml.github'] = { 'actionlint' },
}

-- The parser of nvim-lint 232133d reports every line one too low
local severities = { error = vim.diagnostic.severity.ERROR, warning = vim.diagnostic.severity.WARN }
lint.linters.tflint = {
  cmd = 'tflint',
  args = { '--format=json' },
  append_fname = false,
  stdin = false,
  ignore_exitcode = true,
  parser = function(output, buffer)
    local ok, result = pcall(vim.json.decode, output)
    local name = vim.fs.basename(vim.api.nvim_buf_get_name(buffer))
    local diagnostics = {}
    for _, issue in ipairs(ok and result.issues or {}) do
      if vim.fs.basename(issue.range.filename) == name then
        diagnostics[#diagnostics + 1] = {
          lnum = issue.range.start.line - 1,
          col = issue.range.start.column - 1,
          end_lnum = issue.range['end'].line - 1,
          end_col = issue.range['end'].column - 1,
          severity = severities[issue.rule.severity] or vim.diagnostic.severity.INFO,
          source = 'tflint',
          code = issue.rule.name,
          message = issue.message,
        }
      end
    end
    return diagnostics
  end,
}

local function run(buffer)
  if vim.bo[buffer].buftype ~= '' then
    return
  end
  local names = vim.list_slice(lint.linters_by_ft[vim.bo[buffer].filetype] or {})
  if vim.b[buffer].ide_cloudformation then
    names[#names + 1] = 'cfn_lint'
  end
  names = vim.tbl_filter(function(name)
    return vim.fn.executable(lint.linters[name].cmd) == 1
  end, names)
  if #names > 0 then
    -- tflint checks the module in its working directory
    lint.try_lint(names, { cwd = vim.fs.dirname(vim.api.nvim_buf_get_name(buffer)) })
  end
end

vim.api.nvim_create_autocmd({ 'BufWinEnter', 'BufWritePost' }, {
  group = vim.api.nvim_create_augroup('ide_lint', {}),
  callback = function(event)
    run(event.buf)
  end,
})
