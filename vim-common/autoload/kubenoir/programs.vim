" External programs of the file types and the hint about the missing ones.
" Used by vim/ and nvim/.
" SPDX-License-Identifier: MIT

let s:programs = {
      \ 'java': ['jdtls', 'google-java-format'],
      \ 'groovy': ['groovy-language-server'],
      \ 'python': ['basedpyright-langserver', 'ruff'],
      \ 'sh': ['bash-language-server', 'shellcheck', 'shfmt'],
      \ 'terraform': ['terraform', 'terraform-ls', 'tflint'],
      \ 'terraform-vars': ['terraform', 'terraform-ls'],
      \ 'hcl': ['terragrunt', 'terragrunt-ls'],
      \ 'hcl.packer': ['packer'],
      \ 'yaml': ['yaml-language-server'],
      \ 'yaml.ansible': ['ansible', 'ansible-language-server', 'ansible-lint'],
      \ 'yaml.docker-compose': ['yaml-language-server'],
      \ 'yaml.github': ['yaml-language-server', 'actionlint'],
      \ 'yaml.gitlab': ['yaml-language-server'],
      \ 'yaml.helm-values': ['yaml-language-server'],
      \ 'helm': ['helm_ls', 'yaml-language-server'],
      \ 'dockerfile': ['docker-langserver', 'hadolint'],
      \ 'json': ['vscode-json-language-server'],
      \ 'toml': ['tombi'],
      \ 'markdown': ['marksman', 'rumdl'],
      \ }

function! kubenoir#programs#filetypes() abort
  return sort(keys(s:programs))
endfunction

function! kubenoir#programs#missing(filetype) abort
  return filter(copy(get(s:programs, a:filetype, [])), '!executable(v:val)')
endfunction

" Shows one hint per file type and session; advice tells what to do about it
function! kubenoir#programs#setup(advice) abort
  let s:advice = a:advice
  let s:hinted = {}
  augroup kubenoir_programs
    autocmd!
    autocmd FileType * call s:hint(expand('<amatch>'))
  augroup END
endfunction

function! s:hint(filetype) abort
  if has_key(s:hinted, a:filetype) || !empty(&buftype)
    return
  endif
  let s:hinted[a:filetype] = 1
  let l:missing = kubenoir#programs#missing(a:filetype)
  if !empty(l:missing)
    let l:text = a:filetype . ': not installed: ' . join(l:missing, ', ') . '. ' . s:advice
    call timer_start(0, {-> s:show(l:text)})
  endif
endfunction

function! s:show(text) abort
  echohl WarningMsg
  echomsg a:text
  echohl None
endfunction
