local conform = require('conform')

-- These have one canonical format, so formatting on save makes no surprising changes in shared files
local on_save = { terraform = true, hcl = true, ['hcl.packer'] = true }

conform.setup({
  formatters_by_ft = {
    java = { 'google-java-format' },
    python = { 'ruff_organize_imports', 'ruff_format' },
    sh = { 'shfmt' },
    terraform = { 'terraform_fmt' },
    ['terraform-vars'] = { 'terraform_fmt' },
    hcl = { 'terragrunt_stdin' },
    ['hcl.packer'] = { 'packer_fmt' },
    toml = { 'tombi' },
    markdown = { 'rumdl' },
  },
  formatters = {
    -- "terragrunt hcl fmt" formats every HCL file; --stdin leaves no temporary file next to it
    terragrunt_stdin = { command = 'terragrunt', args = { 'hcl', 'fmt', '--stdin', '--no-color', '--no-tips' } },
    shfmt = { prepend_args = { '-i', '2', '-ci' } },
  },
  -- YAML, JSON and the rest are formatted by the language server
  default_format_opts = { lsp_format = 'fallback' },
  format_on_save = function(buffer)
    if vim.b[buffer].kubenoir_secret or not on_save[vim.bo[buffer].filetype] then
      return
    end
    return { timeout_ms = 3000 }
  end,
})

vim.keymap.set({ 'n', 'x' }, '<leader>cf', function()
  conform.format({ async = true })
end, { desc = 'Format' })
