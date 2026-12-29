let mapleader = ' '
let maplocalleader = ' '

for s:directory in ['undo', 'swap']
  call mkdir(g:kubenoir_data . '/' . s:directory, 'p', 0700)
endfor
unlet s:directory
let &undodir = g:kubenoir_data . '/undo'
let &directory = g:kubenoir_data . '/swap//'
let &viminfofile = g:kubenoir_data . '/viminfo'
" No contents of registers on disk: "<0"
set viminfo='100,<0,s10,h
set undofile
" The version checks of Terraform and Packer
let $CHECKPOINT_DISABLE = '1'

set encoding=utf-8
set cursorline
set signcolumn=yes
set list listchars=tab:»\ ,trail:·,nbsp:␣
set splitright splitbelow
set wildmenu wildoptions=pum,fuzzy
set completeopt=menuone,noselect,popup
set updatetime=300
set timeoutlen=500 ttimeoutlen=50
set noshowmode
set mouse=a
set foldlevelstart=99
if $COLORTERM ==# 'truecolor' || $COLORTERM ==# '24bit'
  set termguicolors
endif

call kubenoir#secrets#setup()
" Before Vim's own detection, which then leaves these files alone
call kubenoir#filetype#setup()
filetype plugin indent on
syntax enable
colorscheme kubenoir
set statusline=%!kubenoir#statusline#build()

augroup ide_options
  autocmd!
  autocmd FileType java,groovy,python setlocal shiftwidth=4 softtabstop=4
  autocmd FileType markdown,gitcommit setlocal wrap linebreak
  " Vim has no syntax file of these names
  autocmd FileType terraform-vars setlocal syntax=terraform commentstring=#\ %s
  autocmd FileType helm setlocal shiftwidth=2 softtabstop=2 commentstring={{/*\ %s\ */}}
augroup END
