" Keeps files that usually contain secrets out of swap, undo, backup and format on save.
" Used by vim/ and nvim/. Such buffers have b:kubenoir_secret set.
" SPDX-License-Identifier: MIT

let s:patterns = [
      \ '*.tfvars', '*.tfvars.json', '*.tfstate', '*.tfstate.*', '.terraformrc', '*.tfrc', '*/credentials.tfrc.json',
      \ '.env', '.env.*', '*.env', '.envrc',
      \ '*.pem', '*.key', '*.p12', '*.pfx', '*.jks', '*.keystore', '*.kdbx', '*.gpg', '*.asc', '*.age', 'id_*',
      \ '*vault*.yml', '*vault*.yaml', '.vault*', '*/ansible-local-*/*',
      \ '*secret*.yml', '*secret*.yaml', '*secret*.json', '*.sops.*', '*/kubectl-edit-*',
      \ '*/.kube/config', '*kubeconfig*', '*/.aws/*', '*/.ssh/*', '*/.gnupg/*', '*/.docker/config.json',
      \ '*/pass.*/*', '.netrc', '.pgpass', '.npmrc', '.pypirc', '.git-credentials', 'credentials', 'credentials.*',
      \ ]

function! s:protect() abort
  setlocal noswapfile noundofile
  let b:kubenoir_secret = 1
endfunction

function! s:swapfile() abort
  if empty(&buftype) && !exists('b:kubenoir_secret') && !&l:swapfile
    setlocal swapfile
  endif
endfunction

function! kubenoir#secrets#setup() abort
  " Vim makes no backup for these, not even the temporary one during a write
  let &backupskip = join([&backupskip] + s:patterns, ',')
  " A swap file is created before the file name can be checked, so it is off until the check is done
  set noswapfile
  augroup kubenoir_secrets
    autocmd!
    " BufFilePost and BufWritePre cover :saveas and :write with a new name
    execute 'autocmd BufNewFile,BufReadPre,BufFilePost,BufWritePre' join(s:patterns, ',') 'call s:protect()'
    autocmd BufReadPost * if getline(1) =~# '^\$ANSIBLE_VAULT;' | call s:protect() | endif
    autocmd BufReadPost,BufNewFile,BufWritePost * call s:swapfile()
  augroup END
endfunction
