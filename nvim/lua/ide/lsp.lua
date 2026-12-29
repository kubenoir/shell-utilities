-- Language servers. nvim-lspconfig has the defaults, this file only what differs from them.
local schemastore = require('schemastore')
local map = vim.keymap.set
-- Some servers print file contents to their error output, which Neovim would write to lsp.log
vim.lsp.log.set_level(vim.log.levels.OFF)

local mason = vim.fs.joinpath(vim.fn.stdpath('data'), 'mason')

-- YAML files that no file name identifies: the content decides, then the path is added to the settings.
-- "kubernetes" stands for the resources of kubernetes_version and for well-known custom resources.
local kubernetes_version = '1.36.1'
local cloudformation_schema = 'https://raw.githubusercontent.com/awslabs/goformation/master/schema/cloudformation.schema.json'

-- Intrinsic functions of CloudFormation, added at the first template
local function cloudformation_tags()
  local tags = {}
  for _, name in ipairs({
    'And', 'Base64', 'Cidr', 'Condition', 'Equals', 'FindInMap', 'GetAtt', 'GetAZs', 'If', 'ImportValue', 'Join',
    'Not', 'Or', 'Ref', 'Select', 'Split', 'Sub', 'Transform',
  }) do
    for _, kind in ipairs({ 'scalar', 'sequence', 'mapping' }) do
      tags[#tags + 1] = ('!%s %s'):format(name, kind)
    end
  end
  return tags
end

local function has_line(buffer, pattern)
  for _, line in ipairs(vim.api.nvim_buf_get_lines(buffer, 0, 200, false)) do
    if line:find(pattern) then
      return true
    end
  end
  return false
end

local function is_cloudformation(buffer)
  return has_line(buffer, '^AWSTemplateFormatVersion:') or has_line(buffer, '^Transform: *AWS::Serverless')
end

local function associate_schema(client, buffer)
  local schema
  if vim.bo[buffer].filetype ~= 'yaml' then
    return
  elseif is_cloudformation(buffer) then
    schema = cloudformation_schema
  elseif has_line(buffer, '^apiVersion: *%S') and has_line(buffer, '^kind: *%S') then
    schema = 'kubernetes'
  else
    return
  end
  local settings = client.settings.yaml
  local files = settings.schemas[schema] or {}
  local path = vim.api.nvim_buf_get_name(buffer)
  if vim.list_contains(files, path) then
    return
  end
  files[#files + 1] = path
  settings.schemas[schema] = files
  if schema == cloudformation_schema and #settings.customTags == 1 then
    vim.list_extend(settings.customTags, cloudformation_tags())
  end
  client:notify('workspace/didChangeConfiguration', { settings = client.settings })
end

-- java-debug and vscode-java-test run inside jdtls
local function java_bundles()
  local bundles = vim.fn.glob(mason .. '/share/java-debug-adapter/com.microsoft.java.debug.plugin-*.jar', true, true)
  for _, jar in ipairs(vim.fn.glob(mason .. '/share/java-test/*.jar', true, true)) do
    local name = vim.fs.basename(jar)
    if name ~= 'com.microsoft.java.test.runner-jar-with-dependencies.jar' and name ~= 'jacocoagent.jar' then
      bundles[#bundles + 1] = jar
    end
  end
  return bundles
end

local servers = {
  ansiblels = {
    settings = {
      ansible = {
        python = { interpreterPath = 'python3' },
        validation = { lint = { arguments = '--offline' } },
      },
    },
    root_markers = { 'ansible.cfg', '.ansible-lint', '.git' },
  },
  basedpyright = {
    settings = { basedpyright = { analysis = { typeCheckingMode = 'standard' } } },
  },
  bashls = { settings = { bashIde = { shellcheckArguments = '--external-sources' } } },
  dockerls = { root_markers = { 'Dockerfile', '.git' } },
  groovyls = {},
  helm_ls = {},
  jdtls = {
    -- The index of a project lives in a directory of its own, also when two projects have the same name
    cmd = function(dispatchers, config)
      local root = config.root_dir or vim.fn.getcwd()
      local data = ('%s/jdtls/%s-%s'):format(
        vim.fn.stdpath('cache'),
        vim.fs.basename(root),
        vim.fn.sha256(root):sub(1, 8)
      )
      -- Keep the Eclipse project files out of the project
      local command = { 'jdtls', '--jvm-arg=-Djava.import.generatesMetadataFilesAtProjectRoot=false', '-data', data }
      local lombok = mason .. '/share/jdtls/lombok.jar'
      if vim.uv.fs_stat(lombok) then
        table.insert(command, 2, '--jvm-arg=-javaagent:' .. lombok)
      end
      return vim.lsp.rpc.start(command, dispatchers, { cwd = root })
    end,
    init_options = {
      bundles = java_bundles(),
      extendedClientCapabilities = require('jdtls.capabilities'),
    },
  },
  jsonls = {
    settings = { json = { schemas = schemastore.json.schemas(), validate = { enable = true } } },
  },
  marksman = {},
  ruff = {},
  rumdl = {},
  terraformls = {},
  terragrunt_ls = {},
  tombi = {},
  yamlls = {
    filetypes = { 'yaml', 'yaml.docker-compose', 'yaml.github', 'yaml.gitlab', 'yaml.helm-values' },
    settings = {
      yaml = {
        -- The catalogue comes from SchemaStore.nvim, the schemas are downloaded when a file needs them
        schemaStore = { enable = false, url = '' },
        schemas = schemastore.yaml.schemas(),
        kubernetesVersion = kubernetes_version,
        customTags = { '!reference sequence' }, -- GitLab CI
      },
    },
    on_attach = associate_schema,
  },
}

-- Program of each server; a server without its program is not enabled
local programs = {
  ansiblels = 'ansible-language-server', basedpyright = 'basedpyright-langserver', bashls = 'bash-language-server',
  dockerls = 'docker-langserver', groovyls = 'groovy-language-server', helm_ls = 'helm_ls', jdtls = 'jdtls',
  jsonls = 'vscode-json-language-server', marksman = 'marksman', ruff = 'ruff', rumdl = 'rumdl',
  terraformls = 'terraform-ls', terragrunt_ls = 'terragrunt-ls', tombi = 'tombi', yamlls = 'yaml-language-server',
}

vim.lsp.config('*', { capabilities = MiniCompletion.get_lsp_capabilities() })
for name, config in pairs(servers) do
  vim.lsp.config(name, config)
  if vim.fn.executable(programs[name]) == 1 then
    vim.lsp.enable(name)
  end
end

vim.api.nvim_create_autocmd('LspAttach', {
  group = vim.api.nvim_create_augroup('ide_lsp', {}),
  callback = function(event)
    local client = assert(vim.lsp.get_client_by_id(event.data.client_id))
    local function buffer_map(keys, action, desc)
      map('n', keys, action, { buffer = event.buf, desc = desc })
    end
    vim.bo[event.buf].omnifunc = 'v:lua.MiniCompletion.completefunc_lsp'
    -- K, grn, gra, grr, gri and grt are defaults of Neovim
    buffer_map('gd', vim.lsp.buf.definition, 'Definition')
    buffer_map('gD', vim.lsp.buf.declaration, 'Declaration')
    buffer_map('<leader>ca', vim.lsp.buf.code_action, 'Code action')
    buffer_map('<leader>cr', vim.lsp.buf.rename, 'Rename')
    buffer_map('<leader>ch', function()
      vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled({ bufnr = event.buf }), { bufnr = event.buf })
    end, 'Show or hide inlay hints')
    if client.name == 'jdtls' then
      buffer_map('<leader>co', require('jdtls').organize_imports, 'Organize imports')
      buffer_map('<leader>cv', require('jdtls').extract_variable, 'Extract variable')
    end
  end,
})

vim.api.nvim_create_autocmd('FileType', {
  group = 'ide_lsp',
  pattern = 'yaml',
  callback = function(event)
    vim.b[event.buf].ide_cloudformation = is_cloudformation(event.buf) or nil
  end,
})
-- A new file gets its content after the server has started
vim.api.nvim_create_autocmd('BufWritePost', {
  group = 'ide_lsp',
  pattern = { '*.yml', '*.yaml' },
  callback = function(event)
    for _, client in ipairs(vim.lsp.get_clients({ bufnr = event.buf, name = 'yamlls' })) do
      associate_schema(client, event.buf)
    end
  end,
})
