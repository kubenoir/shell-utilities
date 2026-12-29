-- Plugins, managed by the built-in vim.pack. The exact commits are in nvim-pack-lock.json.
local M = {}

local function github(repository, version)
  return { src = 'https://github.com/' .. repository, version = version }
end
local stable = vim.version.range('*')

local specs = {
  github('neovim/nvim-lspconfig', stable), -- start commands and roots of the language servers
  github('mason-org/mason.nvim', stable), -- installs language servers, linters and formatters
  github('nvim-treesitter/nvim-treesitter', 'main'), -- syntax parsers and their queries
  github('nvim-mini/mini.nvim', 'stable'), -- finder, explorer, completion, snippets, key hints, pairs
  github('lewis6991/gitsigns.nvim', stable), -- Git signs, blame, staging and diff
  github('stevearc/conform.nvim', stable), -- formatters
  github('mfussenegger/nvim-lint'), -- linters that are not language servers
  github('b0o/SchemaStore.nvim'), -- catalogue of the JSON and YAML schemas
  github('mfussenegger/nvim-jdtls'), -- Java refactoring, test and debug on top of jdtls
  github('mfussenegger/nvim-dap'), -- debugger client
  github('mfussenegger/nvim-dap-python'), -- debugger and test configuration of Python
  github('igorlfs/nvim-dap-view', stable), -- debugger windows
}

-- Installs the missing plugins at the commits of the lock file
local function install()
  local path = vim.fs.joinpath(vim.fn.stdpath('config'), 'nvim-pack-lock.json')
  local readable, lock = pcall(vim.fn.readblob, path)
  local ok, err = pcall(vim.pack.add, specs, { confirm = false, load = false })
  if ok then
    vim.notify('Plugins are installed. Restart Neovim, then run :IdeTools')
    return
  end
  -- vim.pack removes a plugin that it could not download from the lock file, and with it the pinned commit
  if readable then
    vim.fn.writefile(lock, path)
  end
  vim.notify(err .. '\nRestart Neovim and run :IdeInstall again', vim.log.levels.ERROR)
end

-- Returns false if a plugin is missing. Nothing is downloaded here.
function M.load()
  vim.api.nvim_create_user_command('IdeInstall', install, { desc = 'Install the plugins of the lock file' })
  local directory = vim.fs.joinpath(vim.fn.stdpath('data'), 'site/pack/core/opt')
  for _, spec in ipairs(specs) do
    if not vim.uv.fs_stat(vim.fs.joinpath(directory, vim.fs.basename(spec.src))) then
      vim.schedule(function()
        vim.notify('Plugins are not installed. Run :IdeInstall', vim.log.levels.WARN)
      end)
      return false
    end
  end
  vim.pack.add(specs, { confirm = false })
  vim.api.nvim_create_user_command('IdeUpdate', function()
    vim.pack.update()
  end, { desc = 'Review and install plugin updates' })
  return true
end

return M
