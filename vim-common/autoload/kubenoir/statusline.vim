" Powerline-style status line for Vim and Neovim, in the look of the kubenoir mc skin and prompt.
" Enable it with: set statusline=%!kubenoir#statusline#build()
" Without a Powerline font: let g:kubenoir_powerline = 0
" SPDX-License-Identifier: MIT

let s:modes = {
      \ 'n': ['Normal', 'NORMAL'], 'i': ['Insert', 'INSERT'], 'R': ['Replace', 'REPLACE'],
      \ 'v': ['Visual', 'VISUAL'], 'V': ['Visual', 'V-LINE'], "\<C-v>": ['Visual', 'V-BLOCK'],
      \ 's': ['Visual', 'SELECT'], 'S': ['Visual', 'S-LINE'], "\<C-s>": ['Visual', 'S-BLOCK'],
      \ 'c': ['Command', 'COMMAND'], 'r': ['Command', 'PROMPT'], '!': ['Command', 'SHELL'],
      \ 't': ['Terminal', 'TERMINAL'] }

" Names from outside (file, branch) appear only inside %f and %{}, which are never evaluated again
function! kubenoir#statusline#build() abort
  if get(g:, 'statusline_winid', win_getid()) != win_getid()
    return ' %f %m%r%=%l:%c '
  endif
  let l:font = get(g:, 'kubenoir_powerline', 1)
  let [l:right, l:left] = l:font ? [nr2char(0xE0B0), nr2char(0xE0B2)] : ['', '']
  let [l:group, l:label] = get(s:modes, mode()[0], s:modes.n)
  return '%#KubenoirMode' . l:group . '# ' . l:label . ' '
        \ . '%#KubenoirModeSep' . l:group . '#' . l:right
        \ . '%#KubenoirBarFile# %<%f%( %m%r%) '
        \ . '%#KubenoirBarSep#' . l:right
        \ . '%#KubenoirBarGit#%{kubenoir#statusline#git()}'
        \ . '%#KubenoirBarInfo#%='
        \ . '%#KubenoirBarError#%{kubenoir#statusline#count(0)}'
        \ . '%#KubenoirBarWarn#%{kubenoir#statusline#count(1)}'
        \ . '%#KubenoirBarInfo# %{&filetype} %{&fileformat ==# "unix" ? "" : &fileformat . " "}'
        \ . '%#KubenoirBarSep#' . l:left . '%#KubenoirBarFile# %P '
        \ . '%#KubenoirModeSep' . l:group . '#' . l:left
        \ . '%#KubenoirMode' . l:group . '# %l:%c '
endfunction

function! kubenoir#statusline#git() abort
  let l:branch = get(b:, 'gitsigns_head', '')
  if empty(l:branch) && exists('*FugitiveHead')
    let l:branch = FugitiveHead(7)
  endif
  if empty(l:branch)
    return ''
  endif
  return ' ' . (get(g:, 'kubenoir_powerline', 1) ? nr2char(0xE0A0) . ' ' : '') . l:branch . ' '
endfunction

" Number of errors (0) or warnings (1) in the buffer; empty if there are none
function! kubenoir#statusline#count(kind) abort
  let l:count = 0
  if has('nvim')
    let l:count = luaeval('#vim.diagnostic.get(0, { severity = _A })', a:kind + 1)
  elseif exists('g:loaded_ale')
    let l:ale = ale#statusline#Count(bufnr(''))
    let l:errors = l:ale.error + l:ale.style_error
    let l:count = a:kind == 0 ? l:errors : l:ale.warning + l:ale.style_warning
  endif
  return l:count > 0 ? ' ' . (a:kind == 0 ? 'E' : 'W') . l:count : ''
endfunction
