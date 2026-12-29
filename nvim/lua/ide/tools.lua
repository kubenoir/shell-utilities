-- External tools: :IdeTools installs the pinned versions. Nothing is installed without that command.
local M = {}

-- Mason package = { version, program }. "npm" marks the packages that need npm.
M.packages = {
  ['jdtls'] = { 'v1.64.0', 'jdtls' },
  ['google-java-format'] = { 'v2.0.0', 'google-java-format' },
  ['java-debug-adapter'] = { '0.59.0' },
  ['java-test'] = { '0.47.0' },
  ['groovy-language-server'] = { '347d098a928707223ce44b52cc45174a6327a5f3', 'groovy-language-server' },
  ['basedpyright'] = { '1.40.3', 'basedpyright-langserver' },
  ['ruff'] = { '0.17.8', 'ruff' },
  ['debugpy'] = { '1.8.23', 'debugpy' },
  ['bash-language-server'] = { '5.8.1', 'bash-language-server', npm = true },
  ['shellcheck'] = { 'v0.11.0', 'shellcheck' },
  ['shfmt'] = { 'v3.15.0', 'shfmt' },
  ['terraform-ls'] = { 'v0.39.1', 'terraform-ls' },
  ['tflint'] = { 'v0.66.0', 'tflint' },
  ['terragrunt-ls'] = { 'v0.0.6', 'terragrunt-ls' },
  ['ansible-language-server'] = { '26.6.0', 'ansible-language-server', npm = true },
  ['ansible-lint'] = { '26.11.1', 'ansible-lint' },
  ['yaml-language-server'] = { '2.0.0', 'yaml-language-server', npm = true },
  ['actionlint'] = { 'v1.7.12', 'actionlint' },
  ['cfn-lint'] = { '1.64.0', 'cfn-lint' },
  ['helm-ls'] = { 'v0.5.5', 'helm_ls' },
  ['dockerfile-language-server'] = { '0.15.0', 'docker-langserver', npm = true },
  ['hadolint'] = { 'v2.18.0', 'hadolint' },
  ['json-lsp'] = { '4.10.0', 'vscode-json-language-server', npm = true },
  ['tombi'] = { 'v1.12.9', 'tombi' },
  ['marksman'] = { '2026-12-18', 'marksman' },
  ['rumdl'] = { 'v0.4.4', 'rumdl' },
  ['tree-sitter-cli'] = { 'v0.27.3', 'tree-sitter' },
}

M.parsers = {
  'bash', 'diff', 'dockerfile', 'git_rebase', 'gitcommit', 'gitignore', 'gotmpl', 'groovy', 'hcl', 'helm', 'ini',
  'java', 'json', 'make', 'properties', 'python', 'regex', 'ruby', 'sql', 'terraform', 'toml', 'xml', 'yaml',
}

require('mason').setup({
  -- The registry is pinned too, because it contains the download addresses
  registries = { 'lua:ide.registry', 'github:mason-org/mason-registry@2026-12-29-amused-spike' },
  -- Ask PyPI, npm and GitHub directly instead of api.mason-registry.dev
  providers = { 'mason.providers.client' },
})

local function install_parsers()
  if vim.fn.executable('tree-sitter') == 0 then
    vim.notify('Syntax parsers need the tree-sitter program', vim.log.levels.WARN)
    return
  end
  return require('nvim-treesitter').install(M.parsers, { summary = true })
end

-- Calls done(failed) at the end; failed is a list of package names
function M.install(done)
  local registry = require('mason-registry')
  registry.update(function(success, result)
    if not success then
      vim.schedule(function()
        vim.notify('Cannot download the Mason registry: ' .. tostring(result), vim.log.levels.ERROR)
      end)
      return
    end
    vim.schedule(function()
      local has_npm = vim.fn.executable('npm') == 1
      local failed, skipped, pending = {}, {}, 1
      local function finish()
        pending = pending - 1
        if pending > 0 then
          return
        end
        table.sort(failed)
        if #skipped > 0 then
          table.sort(skipped)
          vim.notify('Skipped, because npm is not installed: ' .. table.concat(skipped, ', '), vim.log.levels.WARN)
        end
        if #failed > 0 then
          vim.notify('Failed, see :MasonLog: ' .. table.concat(failed, ', '), vim.log.levels.ERROR)
        end
        local parsers = install_parsers()
        vim.notify('Tools are ready. Restart Neovim when the syntax parsers are installed.')
        if done then
          done(failed, parsers)
        end
      end
      for name, package in pairs(M.packages) do
        local entry = registry.get_package(name)
        if package.npm and not has_npm then
          skipped[#skipped + 1] = name
        elseif not entry:is_installed() or entry:get_installed_version() ~= package[1] then
          pending = pending + 1
          entry:install({ version = package[1], force = true }, function(ok)
            vim.schedule(function()
              vim.notify(('%s %s: %s'):format(name, package[1], ok and 'installed' or 'failed'))
              if not ok then
                failed[#failed + 1] = name
              end
              finish()
            end)
          end)
        end
      end
      finish()
    end)
  end)
end

vim.api.nvim_create_user_command('IdeTools', function()
  vim.notify('Installing tools, see :Mason for the progress')
  M.install()
end, { desc = 'Install the pinned language servers, linters, formatters and parsers' })

vim.fn['kubenoir#programs#setup']('See :IdeTools and :checkhealth ide')

return M
