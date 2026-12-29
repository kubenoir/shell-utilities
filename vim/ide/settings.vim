" Settings and keys of the plugins, except the language servers

" ALE: linters, formatters and one place for all diagnostics
let g:ale_linters_explicit = 1
" Only programs from PATH: never run one that lies in the opened project
let g:ale_use_global_executables = 1
let g:ale_disable_lsp = 1
let g:ale_lint_on_text_changed = 'never'
let g:ale_lint_on_insert_leave = 0
let g:ale_echo_msg_format = '[%linter%] %code: %%s'
let g:ale_sign_error = 'E'
let g:ale_sign_warning = 'W'
let g:ale_sign_info = 'I'
let g:ale_virtualtext_prefix = '● '
let g:ale_floating_preview = 1
let g:ale_sh_shfmt_options = '-i 2 -ci'

function! IdeTerragruntFix(buffer) abort
  return {'command': 'terragrunt hcl fmt --stdin --no-color --no-tips'}
endfunction

let g:ale_linters = {
      \ 'terraform': ['tflint'],
      \ 'dockerfile': ['hadolint'],
      \ 'sh': executable('bash-language-server') ? [] : ['shellcheck'],
      \ 'ansible': ['ansible_lint'],
      \ }
let g:ale_fixers = {
      \ 'java': ['google_java_format'],
      \ 'python': ['ruff_format'],
      \ 'sh': ['shfmt'],
      \ 'terraform': ['terraform'],
      \ 'terraform-vars': ['terraform'],
      \ 'hcl': ['IdeTerragruntFix'],
      \ 'toml': ['tombi_format'],
      \ 'markdown': ['rumdl'],
      \ }

" YAML, JSON and files with secrets are formatted by the language server
function! s:format() abort
  if exists(':ALEFix') && !exists('b:kubenoir_secret') && (has_key(g:ale_fixers, &filetype) || exists('b:ale_fixers'))
    ALEFix
  elseif exists(':LspFormat')
    LspFormat
  endif
endfunction

augroup ide_settings
  autocmd!
  " ALE and vim-gitgutter pass the text of a buffer to programs in temporary files
  autocmd BufReadPost,BufNewFile,BufWritePost * if exists('b:kubenoir_secret')
        \ | let b:ale_enabled = 0 | let b:gitgutter = {'enabled': 0} | endif
  autocmd User ALELintPost redrawstatus
  autocmd FileType yaml.github let b:ale_linters = {'yaml': ['actionlint']}
  autocmd FileType hcl.packer let b:ale_fixers = ['packer']
  " These have one canonical format; files with secrets are left alone
  autocmd FileType terraform,hcl,hcl.packer let b:ale_fix_on_save = !exists('b:kubenoir_secret')
augroup END

nnoremap <silent> <leader>cf :call <SID>format()<CR>
if !g:kubenoir_safe
  nnoremap <silent> ]d :ALENextWrap<CR>
  nnoremap <silent> [d :ALEPreviousWrap<CR>
  nnoremap <silent> <leader>xx :ALEPopulateQuickfix<Bar>copen<CR>
  nnoremap <silent> <leader>xb :ALEPopulateLocList<Bar>lopen<CR>
  nnoremap <silent> <leader>xd :ALEDetail<CR>
endif

" fzf: the plugin offers to download its program, so check before every use
function! s:find(command) abort
  if !executable('fzf')
    echohl WarningMsg | echomsg 'The finder needs fzf' | echohl None
    return
  endif
  execute a:command
endfunction
function! s:grep() abort
  if executable('rg')
    Rg
  else
    call fzf#vim#grep('git grep --line-number --color=always -- ' . fzf#shellescape(input('Text: ')), 0)
  endif
endfunction
for [s:key, s:command] in items({'f': 'Files', 'g': 'call s:grep()', 'b': 'Buffers', 'r': 'History', 'h': 'Helptags',
      \ 'k': 'Maps'})
  execute 'nnoremap <silent> <leader>f' . s:key ':call <SID>find(' . string(s:command) . ')<CR>'
endfor
unlet s:key s:command

" Explorer
nnoremap <silent> <leader>e :Fern . -drawer -toggle -reveal=%<CR>

" Git
let g:gitgutter_map_keys = 0
nmap ]c <Plug>(GitGutterNextHunk)
nmap [c <Plug>(GitGutterPrevHunk)
nmap <leader>gp <Plug>(GitGutterPreviewHunk)
nmap <leader>gs <Plug>(GitGutterStageHunk)
xmap <leader>gs <Plug>(GitGutterStageHunk)
nmap <leader>gr <Plug>(GitGutterUndoHunk)
nnoremap <silent> <leader>gb :Git blame<CR>
nnoremap <silent> <leader>gd :Gvdiffsplit<CR>
nnoremap <silent> <leader>gl :Git log --oneline -200<CR>

" Snippets: the same files as in nvim/
let g:vsnip_snippet_dir = g:kubenoir_root . '/snippets'
imap <expr> <C-j> vsnip#expandable() ? '<Plug>(vsnip-expand)' : '<C-j>'
imap <expr> <C-l> vsnip#jumpable(1) ? '<Plug>(vsnip-jump-next)' : '<C-l>'
smap <expr> <C-l> vsnip#jumpable(1) ? '<Plug>(vsnip-jump-next)' : '<C-l>'
imap <expr> <C-h> vsnip#jumpable(-1) ? '<Plug>(vsnip-jump-prev)' : '<C-h>'
smap <expr> <C-h> vsnip#jumpable(-1) ? '<Plug>(vsnip-jump-prev)' : '<C-h>'
inoremap <expr> <Tab> pumvisible() ? "\<C-n>" : "\<Tab>"
inoremap <expr> <S-Tab> pumvisible() ? "\<C-p>" : "\<S-Tab>"
