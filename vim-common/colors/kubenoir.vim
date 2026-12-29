" kubenoir: dark colour scheme for Vim and Neovim with the colours of www.bereslaszlo.hu
" Works with true colour (GUI, 'termguicolors') and in 256-colour terminals.
" SPDX-License-Identifier: MIT

highlight clear
if exists('syntax_on')
  syntax reset
endif
set background=dark
let g:colors_name = 'kubenoir'

" The whole palette: [true colour, nearest entry of the 256-colour palette].
" lua/kubenoir reads the same dictionary, so a colour is only ever changed here.
let g:kubenoir_palette = {
      \ 'page':      ['#0b0f14', 233],
      \ 'surface':   ['#121820', 234],
      \ 'raised':    ['#1a222c', 235],
      \ 'border':    ['#232c38', 236],
      \ 'text':      ['#e8edf2', 255],
      \ 'mist':      ['#b2bcc7', 250],
      \ 'muted':     ['#7c8b9c', 246],
      \ 'dim':       ['#5c6b7c', 242],
      \ 'teal':      ['#36d399', 43],
      \ 'mint':      ['#b5f5de', 158],
      \ 'amber':     ['#ff9f1c', 214],
      \ 'sand':      ['#ffc46b', 215],
      \ 'coral':     ['#ff5c5c', 203],
      \ 'sky':       ['#8fbbe8', 110],
      \ 'ink':       ['#031310', 16],
      \ 'selection': ['#183a36', 23],
      \ 'tealtint':  ['#0e2722', 235],
      \ 'ambertint': ['#2b2117', 234],
      \ 'coraltint': ['#331c22', 52],
      \ 'NONE':      ['NONE', 'NONE'],
      \ }

" Arguments: group, foreground, background, attributes, colour of the underline
function! s:hi(group, fg, ...) abort
  let l:fg = g:kubenoir_palette[a:fg]
  let l:bg = g:kubenoir_palette[get(a:000, 0, 'NONE')]
  let l:attr = get(a:000, 1, 'NONE')
  let l:sp = g:kubenoir_palette[get(a:000, 2, 'NONE')]
  execute 'highlight' a:group
        \ 'guifg=' . l:fg[0] 'ctermfg=' . l:fg[1]
        \ 'guibg=' . l:bg[0] 'ctermbg=' . l:bg[1]
        \ 'gui=' . l:attr 'cterm=' . l:attr 'guisp=' . l:sp[0]
endfunction

function! s:link(target, groups) abort
  for l:group in a:groups
    execute 'highlight! link' l:group a:target
  endfor
endfunction

" Editor
call s:hi('Normal', 'text', 'page')
call s:hi('Cursor', 'ink', 'teal')
call s:hi('CursorLine', 'NONE', 'surface')
call s:hi('CursorLineNr', 'teal', 'surface', 'bold')
call s:hi('LineNr', 'dim')
call s:hi('SignColumn', 'dim')
call s:hi('FoldColumn', 'dim')
call s:hi('Folded', 'mist', 'raised')
call s:hi('ColorColumn', 'NONE', 'surface')
call s:hi('Conceal', 'muted')
call s:hi('NonText', 'dim')
call s:hi('EndOfBuffer', 'page')
call s:hi('VertSplit', 'dim')
call s:hi('Visual', 'text', 'selection')
call s:hi('Search', 'ink', 'sand')
call s:hi('IncSearch', 'ink', 'amber', 'bold')
call s:hi('MatchParen', 'amber', 'border', 'bold')
call s:hi('Pmenu', 'text', 'raised')
call s:hi('PmenuSel', 'ink', 'teal')
call s:hi('PmenuMatch', 'amber', 'raised', 'bold')
call s:hi('PmenuMatchSel', 'ink', 'teal', 'bold,underline')
call s:hi('PmenuKind', 'sand', 'raised')
call s:hi('PmenuExtra', 'muted', 'raised')
call s:hi('PmenuSbar', 'NONE', 'raised')
call s:hi('PmenuThumb', 'NONE', 'dim')
call s:hi('StatusLine', 'text', 'raised')
call s:hi('StatusLineNC', 'muted', 'surface')
call s:hi('TabLine', 'muted', 'raised')
call s:hi('TabLineFill', 'muted', 'surface')
call s:hi('TabLineSel', 'ink', 'teal', 'bold')
call s:hi('ToolbarLine', 'text', 'raised')
call s:hi('ToolbarButton', 'amber', 'raised', 'bold')
call s:hi('Title', 'teal', 'NONE', 'bold')
call s:hi('Directory', 'teal', 'NONE', 'bold')
call s:hi('ErrorMsg', 'coral')
call s:hi('WarningMsg', 'amber')
call s:hi('ModeMsg', 'teal', 'NONE', 'bold')
call s:hi('Question', 'teal')
call s:hi('QuickFixLine', 'text', 'selection')
call s:link('CursorLine', ['CursorColumn'])
call s:link('IncSearch', ['CurSearch'])
call s:link('ModeMsg', ['MoreMsg'])
call s:link('NonText', ['SpecialKey', 'Whitespace'])
call s:link('PmenuSel', ['WildMenu'])
call s:link('StatusLine', ['StatusLineTerm'])
call s:link('StatusLineNC', ['StatusLineTermNC'])
call s:link('Visual', ['VisualNOS'])
call s:link('Cursor', ['lCursor', 'TermCursor'])

" Syntax
call s:hi('Comment', 'muted', 'NONE', 'italic')
call s:hi('Constant', 'amber')
call s:hi('String', 'mint')
call s:hi('Identifier', 'text')
call s:hi('Function', 'sky')
call s:hi('Statement', 'teal')
call s:hi('Operator', 'mist')
call s:hi('PreProc', 'sand')
call s:hi('Type', 'sand')
call s:hi('Special', 'amber')
call s:hi('Delimiter', 'mist')
call s:hi('Underlined', 'sky', 'NONE', 'underline')
call s:hi('Ignore', 'muted')
call s:hi('Error', 'coral', 'coraltint')
call s:hi('Todo', 'ink', 'amber', 'bold')
call s:link('String', ['Character'])
call s:link('Statement', ['Include', 'Tag'])

" Keys of data formats; Vim's syntax files link them to groups that are too plain here
call s:link('Statement', ['yamlBlockMappingKey', 'yamlFlowMappingKey', 'jsonKeyword', 'tomlKey',
      \ 'dockerfileKeyword', 'terraBlockType', 'hclBlockType'])
call s:link('PreProc', ['tomlTable', 'tomlTableArray'])

" Diff
call s:hi('DiffAdd', 'NONE', 'tealtint')
call s:hi('DiffChange', 'NONE', 'ambertint')
call s:hi('DiffDelete', 'coral', 'coraltint')
call s:hi('DiffText', 'ink', 'amber')
call s:hi('diffAdded', 'teal')
call s:hi('diffRemoved', 'coral')
call s:hi('diffChanged', 'amber')
call s:link('Title', ['diffFile', 'diffIndexLine'])
call s:link('PreProc', ['diffLine'])
call s:link('diffAdded', ['Added', 'GitGutterAdd'])
call s:link('diffRemoved', ['Removed', 'GitGutterDelete', 'GitGutterChangeDelete'])
call s:link('diffChanged', ['Changed', 'GitGutterChange'])

" Spelling and diagnostics
call s:hi('SpellBad', 'NONE', 'NONE', 'undercurl', 'coral')
call s:hi('SpellCap', 'NONE', 'NONE', 'undercurl', 'amber')
call s:hi('SpellLocal', 'NONE', 'NONE', 'undercurl', 'teal')
call s:hi('SpellRare', 'NONE', 'NONE', 'undercurl', 'sky')
call s:hi('KubenoirError', 'coral')
call s:hi('KubenoirWarn', 'amber')
call s:hi('KubenoirInfo', 'sky')
call s:hi('KubenoirHint', 'teal')

" Vim plugins: ALE, yegappan/lsp, fern
call s:link('KubenoirError', ['ALEErrorSign', 'ALEVirtualTextError', 'LspDiagSignErrorText'])
call s:link('KubenoirWarn', ['ALEWarningSign', 'ALEVirtualTextWarning', 'LspDiagSignWarningText'])
call s:link('KubenoirInfo', ['ALEInfoSign', 'ALEVirtualTextInfo', 'LspDiagSignInfoText'])
call s:link('KubenoirHint', ['LspDiagSignHintText'])
call s:link('SpellBad', ['ALEError'])
call s:link('SpellCap', ['ALEWarning'])
call s:link('SpellRare', ['ALEInfo'])
call s:link('PmenuMatch', ['LspSigActiveParameter'])
call s:link('Pmenu', ['LspPopup'])
call s:hi('LspPopupBorder', 'muted', 'raised')
call s:link('Conceal', ['LspInlayHintsType', 'LspInlayHintsParam'])
call s:link('Search', ['LspSymbolName'])
call s:link('Visual', ['LspSymbolRange'])
call s:link('Directory', ['FernBranchText', 'FernRootText'])
call s:link('LineNr', ['FernLeafSymbol', 'FernBranchSymbol'])

" Status line, see autoload/kubenoir/statusline.vim
for [s:name, s:colour] in [['Normal', 'teal'], ['Insert', 'amber'], ['Visual', 'sand'],
      \ ['Replace', 'coral'], ['Command', 'sky'], ['Terminal', 'mint']]
  call s:hi('KubenoirMode' . s:name, 'ink', s:colour, 'bold')
  call s:hi('KubenoirModeSep' . s:name, s:colour, 'raised')
endfor
call s:hi('KubenoirBarFile', 'text', 'raised')
call s:hi('KubenoirBarSep', 'raised', 'surface')
call s:hi('KubenoirBarGit', 'teal', 'surface')
call s:hi('KubenoirBarInfo', 'muted', 'surface')
call s:hi('KubenoirBarError', 'coral', 'surface', 'bold')
call s:hi('KubenoirBarWarn', 'amber', 'surface', 'bold')

" Sixteen colours of :terminal
let s:ansi = ['raised', 'coral', 'teal', 'amber', 'sky', 'sand', 'mint', 'mist',
      \ 'muted', 'coral', 'teal', 'sand', 'sky', 'sand', 'mint', 'text']
if has('nvim')
  for s:index in range(16)
    let g:terminal_color_{s:index} = g:kubenoir_palette[s:ansi[s:index]][0]
  endfor
  lua require('kubenoir').apply()
else
  let g:terminal_ansi_colors = map(copy(s:ansi), 'g:kubenoir_palette[v:val][0]')
  call s:hi('Terminal', 'text', 'page')
endif

unlet! s:name s:colour s:ansi s:index
