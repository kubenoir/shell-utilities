" Plugins as Vim packages at fixed commits. :IdeInstall downloads them, nothing else does.
let s:plugins = {
      \ 'yegappan/lsp': 'f3651dfd73f870e20b3b95d960f8771d0d78b575',
      \ 'dense-analysis/ale': 'd3ad3deb26077d83c2c0d2c0375f70ba5bf71ce1',
      \ 'junegunn/fzf': 'f344eab223f217f3ab2bad8005c4eedb19a96634',
      \ 'junegunn/fzf.vim': 'fe5f1fd45418c1a4d905f44a59357008058cc789',
      \ 'lambdalisue/vim-fern': '9dd1bb94e7351f0b9c9ed8c3b07b34bece71ad61',
      \ 'tpope/vim-fugitive': '3b753cf8c6a4dcde6edee8827d464ba9b8c4a6f0',
      \ 'airblade/vim-gitgutter': '90b75207bd9b55d8ac4af15f72b4e935462014d0',
      \ 'towolf/vim-helm': '2c8525fd98e57472769d137317bca83e477858ce',
      \ 'hrsh7th/vim-vsnip': '9bcfabea653abdcdac584283b5097c3f8760abaa',
      \ 'hrsh7th/vim-vsnip-integ': 'c7c93934dece8315db3649bdc6898b76358a8b8d',
      \ }
let s:directory = g:kubenoir_data . '/pack/ide/opt/'

function! s:git(arguments) abort
  let l:output = system('git ' . join(map(copy(a:arguments), 'shellescape(v:val)')))
  if v:shell_error
    throw 'git failed: ' . trim(l:output)
  endif
endfunction

" Brings every plugin to its commit above; also the way to apply a changed commit
function! s:install() abort
  if !executable('git')
    echoerr 'git is not installed'
    return
  endif
  try
    for [l:repository, l:commit] in items(s:plugins)
      let l:path = s:directory . fnamemodify(l:repository, ':t')
      echo 'Installing' l:repository
      redraw
      if !isdirectory(l:path)
        call s:git(['init', '--quiet', l:path])
        call s:git(['-C', l:path, 'remote', 'add', 'origin', 'https://github.com/' . l:repository])
      endif
      call s:git(['-C', l:path, 'fetch', '--quiet', '--depth=1', 'origin', l:commit])
      call s:git(['-C', l:path, '-c', 'advice.detachedHead=false', 'checkout', '--quiet', l:commit])
      if isdirectory(l:path . '/doc')
        execute 'helptags' fnameescape(l:path . '/doc')
      endif
    endfor
    echomsg 'Plugins are installed. Restart Vim.'
  catch /git failed/
    echohl ErrorMsg
    echomsg v:exception
    echohl None
  endtry
endfunction
command! IdeInstall call s:install()

function! s:hint(...) abort
  echohl WarningMsg
  echomsg 'Plugins are not installed. Run :IdeInstall'
  echohl None
endfunction

" A checkout that was interrupted has no plugin files, so look for a file and not for the directory
for s:repository in keys(s:plugins)
  let s:path = s:directory . fnamemodify(s:repository, ':t')
  if !isdirectory(s:path . '/plugin') && !isdirectory(s:path . '/ftdetect')
    autocmd VimEnter * call timer_start(0, function('s:hint'))
    finish
  endif
endfor

" The language servers and tools that :IdeTools of nvim/ installed work here too
let s:mason = (empty($XDG_DATA_HOME) ? $HOME . '/.local/share' : $XDG_DATA_HOME) . '/nvim/mason/bin'
if isdirectory(s:mason)
  let $PATH = s:mason . ':' . $PATH
endif

" KUBENOIR_SAFE=1 starts no external program for a project you do not trust
let g:kubenoir_safe = $KUBENOIR_SAFE ==# '1'
runtime ide/settings.vim
for s:repository in keys(s:plugins)
  let s:name = fnamemodify(s:repository, ':t')
  if !g:kubenoir_safe || index(['lsp', 'ale'], s:name) < 0
    execute 'packadd!' s:name
  endif
endfor
if !g:kubenoir_safe
  call kubenoir#programs#setup('See the README of vim/')
  runtime ide/lsp.vim
endif
unlet! s:repository s:path s:name s:mason
