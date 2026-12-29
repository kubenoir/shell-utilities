" Keys that need no plugin; the same as in nvim/ where both have the function
nnoremap <silent> <Esc><Esc> :nohlsearch<CR>
nnoremap <leader>w :write<CR>
nnoremap <leader>q :quit<CR>
noremap <leader>y "+y
noremap <leader>p "+p
nnoremap <C-h> <C-w>h
nnoremap <C-j> <C-w>j
nnoremap <C-k> <C-w>k
nnoremap <C-l> <C-w>l

" One shell at the bottom that can be shown and hidden
function! s:terminal() abort
  let l:window = exists('s:shell') ? bufwinid(s:shell) : -1
  if l:window != -1
    call win_execute(l:window, 'hide')
  elseif exists('s:shell') && bufexists(s:shell)
    execute 'botright sbuffer' s:shell
    resize 15
  else
    let s:shell = term_start(&shell, {'term_rows': 15, 'term_finish': 'close', 'hidden': 1})
    execute 'botright sbuffer' s:shell
    resize 15
  endif
endfunction
if has('terminal')
  nnoremap <silent> <leader>tt :call <SID>terminal()<CR>
  tnoremap <Esc><Esc> <C-w>N
endif
