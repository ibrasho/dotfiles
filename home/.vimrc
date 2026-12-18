" Minimal, plugin-free vimrc for quick terminal edits.
" (Primary editing happens in JetBrains/VS Code; this keeps vim pleasant
" without a plugin manager to maintain.)

set nocompatible
syntax enable
filetype plugin indent on

" UI
set number              " show line numbers
set relativenumber      " relative numbers for easy motions
set showcmd             " show command in bottom bar
set cursorline          " highlight current line
set wildmenu            " visual autocomplete for command menu
set lazyredraw          " redraw only when needed
set showmatch           " highlight matching [{()}]
set laststatus=2        " always show the status line
set ruler               " cursor position in status line
set scrolloff=4         " keep context lines visible when scrolling
set display=lastline    " show as much of a long line as fits

" Search
set incsearch           " search as characters are entered
set hlsearch            " highlight matches
set ignorecase          " case-insensitive search...
set smartcase           " ...unless the pattern has capitals
" clear search highlight
nnoremap <silent> <leader><space> :nohlsearch<CR>

" Indentation
set tabstop=4           " visual spaces per tab
set softtabstop=4       " spaces per tab when editing
set shiftwidth=4        " spaces per indent step
set expandtab           " tabs are spaces
set autoindent

" Behavior
set hidden              " allow switching buffers without saving
set backspace=indent,eol,start
set mouse=a             " mouse support in all modes
set clipboard=unnamed   " use the macOS clipboard
set ttimeoutlen=50      " snappy escape from insert mode
set updatetime=300

" Files
set encoding=utf-8
set nobackup            " no backup/swap clutter; rely on git
set noswapfile
set undofile            " but DO keep persistent undo
set undodir=~/.vim/undo//
if !isdirectory(expand('~/.vim/undo'))
  call mkdir(expand('~/.vim/undo'), 'p', 0700)
endif

" Leader shortcuts
let mapleader=","
" jk is escape
inoremap jk <esc>
" edit/reload vimrc
nnoremap <leader>ev :vsp $MYVIMRC<CR>
nnoremap <leader>sv :source $MYVIMRC<CR>

" Filetype tweaks
augroup configgroup
  autocmd!
  autocmd FileType ruby,yaml,json,javascript,typescript,vue setlocal tabstop=2 shiftwidth=2 softtabstop=2
  " See s:FixTypescriptArrowFuncDef below. Must run after the syntax file loads, which
  " `syntax enable` at the top guarantees: its Syntax autocmd is registered before this one.
  autocmd Syntax typescript,typescriptreact call s:FixTypescriptArrowFuncDef()
  autocmd BufEnter Makefile setlocal noexpandtab
  autocmd BufEnter *.sh setlocal tabstop=2 shiftwidth=2 softtabstop=2
  " strip trailing whitespace on save for code files
  autocmd BufWritePre *.php,*.py,*.js,*.ts,*.vue,*.sh,*.md :%s/\s\+$//e
augroup END

" Vim's bundled TS syntax (syntax/shared/typescriptcommon.vim, yats.vim 2024-05-24) matches
" arrow functions with /(\%(\_[^()]\+\|(\_[^()]*)\)*)\_s*=>/: a \+ nested in a * backtracks
" exponentially when no `=>` follows. A multi-line call like
" `defineConfig({ plugins: lazyPlugins(() => [` makes one synID() take 16s+, so opening the
" file hits redrawtime and drops all highlighting, and the TS indent script and matchparen
" (both call synID, with no time limit) freeze vim at 100% CPU. Fixed upstream in Vim
" bb1d7bc6 + cff1d9e4 (2026-09/10; yats.vim #306): the patterns below are copied from cff1d9e4,
" which also avoids E363 memory errors under regexpengine=1. Apple's /usr/bin/vim still ships
" the 2024 runtime; delete this function once `vim --clean` highlights vite.config.ts quickly.
function! s:FixTypescriptArrowFuncDef() abort
  syntax clear typescriptArrowFuncDef
  syntax match   typescriptArrowFuncDef contained /\K\k*\s*=>/
    \ contains=typescriptArrowFuncArg,typescriptArrowFunc
    \ nextgroup=@typescriptExpression,typescriptBlock
    \ skipwhite skipempty
  syntax match   typescriptArrowFuncDef contained /(\_[^()]*\%((\_[^()]*)\_[^()]*\)*)\_s*=>/
    \ contains=typescriptArrowFuncArg,typescriptArrowFunc,@typescriptCallSignature
    \ nextgroup=@typescriptExpression,typescriptBlock
    \ skipwhite skipempty
  syntax region  typescriptArrowFuncDef contained start=/(\_[^()]*\%((\_[^()]*)\_[^()]*\)*):/ matchgroup=typescriptArrowFunc end=/=>/
    \ contains=typescriptArrowFuncArg,typescriptTypeAnnotation,@typescriptCallSignature
    \ nextgroup=@typescriptExpression,typescriptBlock
    \ skipwhite skipempty keepend
endfunction
