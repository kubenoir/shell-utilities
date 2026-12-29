-- :checkhealth ide
local M = {}

function M.check()
  local health = vim.health
  health.start('Programs of the file types')
  for _, filetype in ipairs(vim.fn['kubenoir#programs#filetypes']()) do
    local missing = vim.fn['kubenoir#programs#missing'](filetype)
    if #missing == 0 then
      health.ok(filetype)
    else
      health.warn(filetype .. ': not installed: ' .. table.concat(missing, ', '), 'Run :IdeTools')
    end
  end
  health.start('General programs')
  for program, purpose in pairs({
    git = 'plugins and Git functions',
    rg = 'fast text search; without it git grep is used',
    npm = 'installs the YAML, Bash, Ansible, Docker and JSON language servers',
    cc = 'compiles the syntax parsers',
    ['tree-sitter'] = 'compiles the syntax parsers',
  }) do
    if vim.fn.executable(program) == 1 then
      health.ok(program)
    else
      health.warn(program .. ' is not installed: ' .. purpose)
    end
  end
end

return M
