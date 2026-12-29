" File types of DevOps projects that Vim and Neovim detect as plain YAML or not at all.
" Used by vim/ and nvim/. The part before the dot (yaml.ansible) selects the syntax.
" SPDX-License-Identifier: MIT

function! kubenoir#filetype#setup() abort
  augroup kubenoir_filetype
    autocmd!
    autocmd BufNewFile,BufRead *.tf call s:set('terraform')
    autocmd BufNewFile,BufRead *.tfvars call s:set('terraform-vars')
    autocmd BufNewFile,BufRead *.tfstate,*.tfstate.backup call s:set('json')
    autocmd BufNewFile,BufRead *.hcl,.terraformrc,*.tfrc
          \ call s:set(expand('<afile>') =~# '\.pkr\.hcl$' ? 'hcl.packer' : 'hcl')
    autocmd BufNewFile,BufRead Jenkinsfile*,*.jenkinsfile,*.Jenkinsfile,*.gradle call s:set('groovy')
    autocmd BufNewFile,BufRead Vagrantfile* call s:set('ruby')
    autocmd BufNewFile,BufRead *.yml,*.yaml call s:yaml(expand('<afile>:p'))
    autocmd BufNewFile,BufRead */templates/*.tpl,*/templates/NOTES.txt call s:helm(expand('<afile>:p'))
  augroup END
endfunction

function! s:set(filetype) abort
  if &filetype !=# a:filetype
    let &l:filetype = a:filetype
  endif
endfunction

" Path of the Helm chart above a file, or an empty string
function! s:chart(path) abort
  return findfile('Chart.yaml', escape(fnamemodify(a:path, ':h'), ' ,;*?[{\') . ';')
endfunction

function! s:helm(path) abort
  if !empty(s:chart(a:path))
    call s:set('helm')
  endif
endfunction

function! s:yaml(path) abort
  let l:name = fnamemodify(a:path, ':t')
  let l:head = join(getline(1, 50), "\n")
  if l:name =~# '\.gitlab-ci\.ya\?ml$' || a:path =~# '/\.gitlab/ci/'
    call s:set('yaml.gitlab')
  elseif a:path =~# '/\.github/workflows/'
    call s:set('yaml.github')
  elseif l:name =~# '^\%(docker-\)\?compose\%([.-].*\)\?\.ya\?ml$'
    call s:set('yaml.docker-compose')
  elseif a:path =~# '/templates/' && !empty(s:chart(a:path))
    call s:set('helm')
  elseif l:name =~# '^values.*\.ya\?ml$' && !empty(s:chart(a:path))
    call s:set('yaml.helm-values')
  elseif a:path =~# '/roles/[^/]\+/\%(tasks\|handlers\|vars\|defaults\|meta\)/'
        \ || a:path =~# '/\%(playbooks\|group_vars\|host_vars\)/'
        \ || l:head =~# '\%(^\|\n\)\%(- \|  \)\%(hosts\|ansible\.builtin\.import_playbook\|import_playbook\):'
    call s:set('yaml.ansible')
  else
    call s:set('yaml')
  endif
endfunction
