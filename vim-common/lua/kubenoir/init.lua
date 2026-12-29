-- Neovim part of the kubenoir colour scheme: Treesitter, LSP, diagnostics, floats, plugins.
-- The palette comes from colors/kubenoir.vim, which calls apply().
-- SPDX-License-Identifier: MIT
local M = {}

-- { foreground, background, options }
local function groups()
  return {
    -- Windows
    NormalFloat = { 'text', 'raised' },
    FloatBorder = { 'muted', 'raised' },
    FloatTitle = { 'teal', 'raised', { bold = true } },
    FloatFooter = { 'muted', 'raised' },
    WinSeparator = { 'dim' },
    WinBar = { 'mist', 'page' },
    WinBarNC = { 'muted', 'page' },
    MsgArea = { 'text' },
    ComplHint = { 'muted' },
    SnippetTabstop = { nil, 'raised' },

    -- Treesitter; captures that are not listed fall back to the groups of colors/kubenoir.vim
    ['@variable'] = { 'text' },
    ['@variable.builtin'] = { 'sand', nil, { italic = true } },
    ['@variable.parameter'] = { 'mist' },
    ['@variable.member'] = { 'text' },
    ['@property'] = { 'teal' },
    ['@constant.builtin'] = { 'amber' },
    ['@function.builtin'] = { 'sky' },
    ['@function.method.call'] = { 'sky' },
    ['@constructor'] = { 'sand' },
    ['@module'] = { 'sand' },
    ['@attribute'] = { 'sand' },
    ['@type.builtin'] = { 'sand' },
    ['@label'] = { 'sand' },
    ['@string.escape'] = { 'amber' },
    ['@string.regexp'] = { 'amber' },
    ['@string.special.url'] = { 'sky', nil, { underline = true } },
    ['@punctuation.special'] = { 'amber' },
    ['@comment.todo'] = { 'ink', 'amber', { bold = true } },
    ['@comment.note'] = { 'ink', 'sky', { bold = true } },
    ['@comment.warning'] = { 'ink', 'sand', { bold = true } },
    ['@comment.error'] = { 'ink', 'coral', { bold = true } },
    ['@markup.heading'] = { 'teal', nil, { bold = true } },
    ['@markup.strong'] = { nil, nil, { bold = true } },
    ['@markup.italic'] = { nil, nil, { italic = true } },
    ['@markup.strikethrough'] = { nil, nil, { strikethrough = true } },
    ['@markup.link'] = { 'sky' },
    ['@markup.link.url'] = { 'sky', nil, { underline = true } },
    ['@markup.raw'] = { 'mint' },
    ['@markup.list'] = { 'amber' },
    ['@markup.quote'] = { 'mist', nil, { italic = true } },
    -- The block names of HCL are its keywords
    ['@type.hcl'] = { 'teal' },
    ['@type.terraform'] = { 'teal' },
    ['@lsp.type.type.terraform'] = { 'teal' },
    ['@lsp.type.keyword.terraform'] = { 'sand' },
    ['@diff.plus'] = { 'teal' },
    ['@diff.minus'] = { 'coral' },
    ['@diff.delta'] = { 'amber' },

    -- LSP
    LspReferenceText = { nil, 'raised' },
    LspReferenceRead = { nil, 'raised' },
    LspReferenceWrite = { nil, 'raised', { underline = true } },
    LspInlayHint = { 'muted', 'surface' },
    LspCodeLens = { 'muted' },
    LspSignatureActiveParameter = { 'amber', nil, { bold = true } },
    ['@lsp.type.modifier'] = { 'teal' },
    ['@lsp.type.parameter'] = { 'mist' },
    ['@lsp.mod.deprecated'] = { nil, nil, { strikethrough = true } },
    -- Treesitter is more precise here, so the semantic tokens must not repaint it
    ['@lsp.type.variable'] = {},
    ['@lsp.type.property'] = {},
    ['@lsp.type.comment'] = {},
    ['@lsp.type.string'] = {},

    -- Diagnostics
    DiagnosticError = { 'coral' },
    DiagnosticWarn = { 'amber' },
    DiagnosticInfo = { 'sky' },
    DiagnosticHint = { 'teal' },
    DiagnosticOk = { 'teal' },
    DiagnosticVirtualTextError = { 'coral', 'coraltint' },
    DiagnosticVirtualTextWarn = { 'amber', 'ambertint' },
    DiagnosticVirtualTextInfo = { 'sky', 'surface' },
    DiagnosticVirtualTextHint = { 'teal', 'tealtint' },
    DiagnosticUnderlineError = { nil, nil, { undercurl = true, sp = 'coral' } },
    DiagnosticUnderlineWarn = { nil, nil, { undercurl = true, sp = 'amber' } },
    DiagnosticUnderlineInfo = { nil, nil, { undercurl = true, sp = 'sky' } },
    DiagnosticUnderlineHint = { nil, nil, { undercurl = true, sp = 'teal' } },
    DiagnosticUnnecessary = { 'muted' },
    DiagnosticDeprecated = { nil, nil, { strikethrough = true } },

    -- gitsigns.nvim
    GitSignsAdd = { 'teal' },
    GitSignsChange = { 'amber' },
    GitSignsDelete = { 'coral' },
    GitSignsStagedAdd = { 'dim' },
    GitSignsStagedChange = { 'dim' },
    GitSignsStagedDelete = { 'dim' },
    GitSignsStagedChangedelete = { 'dim' },
    GitSignsStagedTopdelete = { 'dim' },
    GitSignsStagedUntracked = { 'dim' },
    GitSignsCurrentLineBlame = { 'muted', nil, { italic = true } },

    -- mini.nvim
    MiniIconsAzure = { 'sky' },
    MiniIconsBlue = { 'sky' },
    MiniIconsCyan = { 'mint' },
    MiniIconsGreen = { 'teal' },
    MiniIconsGrey = { 'muted' },
    MiniIconsOrange = { 'amber' },
    MiniIconsPurple = { 'sand' },
    MiniIconsRed = { 'coral' },
    MiniIconsYellow = { 'sand' },
    MiniPickMatchCurrent = { 'ink', 'teal' },
    MiniPickMatchMarked = { 'ink', 'amber' },
    MiniPickMatchRanges = { 'amber', nil, { bold = true } },
    MiniPickPrompt = { 'teal', 'raised', { bold = true } },
    MiniFilesCursorLine = { 'ink', 'teal' },
    MiniFilesTitleFocused = { 'ink', 'teal', { bold = true } },
    MiniClueNextKey = { 'amber', 'raised', { bold = true } },
    MiniClueDescGroup = { 'teal', 'raised' },
    MiniClueSeparator = { 'muted', 'raised' },

    -- nvim-dap
    DapBreakpoint = { 'coral' },
    DapStopped = { 'amber', 'ambertint' },
    NvimDapViewVirtualText = { 'muted' },
  }
end

function M.apply()
  local palette = vim.g.kubenoir_palette
  for name, spec in pairs(groups()) do
    local hl = vim.deepcopy(spec[3] or {})
    if hl.sp then
      hl.sp = palette[hl.sp][1]
    end
    if spec[1] then
      hl.fg, hl.ctermfg = palette[spec[1]][1], palette[spec[1]][2]
    end
    if spec[2] then
      hl.bg, hl.ctermbg = palette[spec[2]][1], palette[spec[2]][2]
    end
    vim.api.nvim_set_hl(0, name, hl)
  end
end

return M
