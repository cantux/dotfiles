" VimPlug
"
" Install vim-plug if not found
if empty(glob('~/.vim/autoload/plug.vim'))
  silent !curl -fLo ~/.vim/autoload/plug.vim --create-dirs
      \ https://raw.githubusercontent.com/junegunn/vim-plug/master/plug.vim
endif
"
" Run PlugInstall if there are missing plugins
autocmd VimEnter * if len(filter(values(g:plugs), '!isdirectory(v:val.dir)'))
    \| PlugInstall --sync | source $MYVIMRC
    \| endif


call plug#begin('~/.vim/plugged')

Plug 'VundleVim/Vundle.vim'

Plug 'xolox/vim-misc'

Plug 'fholgado/minibufexpl.vim'

" Pinned to 'master' explicitly: without a branch key, vim-plug clones
" whatever GitHub's default branch happens to be at install time. That's how
" this silently landed on 'legacy-vim' (frozen since 2020) for 5+ years with
" nobody noticing until Python 3.12 broke its vendored deps.
Plug 'ycm-core/YouCompleteMe', { 'branch': 'master', 'do': './install.py --clangd-completer' }

Plug 'scrooloose/nerdtree'
Plug 'Xuyuanp/nerdtree-git-plugin'

Plug 'xolox/vim-easytags'
Plug 'majutsushi/tagbar'

Plug 'tmhedberg/SimpylFold'

Plug 'romainl/vim-dichromatic'
Plug 'morhetz/gruvbox'

Plug 'kien/ctrlp.vim'
Plug 'mbbill/undotree'

" Async lint engine (cpplint + cppcheck for C/C++; clang-tidy comes via clangd)
Plug 'dense-analysis/ale'

" Google formatter stack (vim-codefmt wraps clang-format, gofmt, etc.)
Plug 'google/vim-maktaba'
Plug 'google/vim-codefmt'
Plug 'google/vim-glaive'

" OSC52 yank -> system clipboard; used on linux (see the clipboard block under
" Autocommands). Branch pinned (see YCM note above).
Plug 'ojroques/vim-oscyank', { 'branch': 'main' }

call plug#end()

" clang-format style is NOT set here. codefmt's default is -style=file, which
" resolves to ~/.clang-format (synced from this repo) for anything under $HOME,
" so vim, the clang-format CLI, clangd and the agents all read one source.

" Auto-format C/C++ on save so clang-format runs before cpplint lints. Without
" this, edits get saved (and linted) but never formatted, so cpplint warns about
" layout clang-format would have fixed. Guard keeps first launch quiet.
augroup autoformat_settings
  autocmd!
  autocmd FileType c,cpp,proto,objc,objcpp
        \ if exists(':AutoFormatBuffer') | AutoFormatBuffer clang-format | endif
augroup END

" ALE — async C/C++ linting. clang-tidy + compiler diagnostics already come
" from clangd (via YCM, see g:ycm_clangd_args below), so ALE only adds the
" linters clangd lacks: cpplint (Google style) + cppcheck. Let YCM own
" completion/LSP and the location list; ALE shows signs only.
let g:ale_disable_lsp = 1
let g:ale_completion_enabled = 0
let g:ale_set_loclist = 0
let g:ale_set_signs = 1
let g:ale_sign_column_always = 1
let g:ale_lint_on_text_changed = 'never'
let g:ale_lint_on_insert_leave = 1
let g:ale_lint_on_save = 1
let g:ale_linters = {'cpp': ['cpplint', 'cppcheck'], 'c': ['cppcheck']}
" clang-format owns layout, so drop cpplint's whitespace checks. Stops the two
" tools from disagreeing (e.g. "two spaces before comment"); cpplint still flags
" naming, include order, and the rest clang-format can't.
let g:ale_cpp_cpplint_options = '--filter=-legal/copyright,-build/include_subdir,-whitespace'
let g:ale_cpp_cppcheck_options = '--enable=warning,style,performance,portability --std=c++20 --inline-suppr'
let g:ale_c_cppcheck_options = '--enable=warning,style,performance,portability --inline-suppr'

" Don't lint buffers over 1 MB. cpplint is pure Python and cppcheck does whole
" translation-unit analysis; on bpftool's generated vmlinux.h (3 MB) they cost
" 23 s and >900 s. ALE re-lints on every BufWinEnter, so each buffer switch
" restarts that burn. :ALEToggleBuffer lints such a buffer on demand.
augroup ale_skip_huge_files
  autocmd!
  autocmd BufReadPre * if getfsize(expand('<afile>')) > 1024 * 1024
        \ | let b:ale_enabled = 0
        \ | endif
augroup END
" jump ALE results with ]a / [a  (]d / [d stay YCM's, see below)
nnoremap ]a :ALENextWrap<CR>
nnoremap [a :ALEPreviousWrap<CR>


"----------------------------------------------------------------------------------------------------------------------"
" Global Settings
"----------------------------------------------------------------------------------------------------------------------"

set nocompatible              " be iMproved, required
filetype off                  " required

" [global] set nowrap        do not wrap lines (use set wrap! from inside vim to manually toggle this)
set nowrap

" [global] writebackup       make a backup before overwriting a file
" set wb
" [global] backupdir         list of directories for the backup file and swap file
" set bdir=$HOME/.vimbk
" set directory=$HOME/.vimbk

" [global] undodir           directory for persistent undo 
set undodir=$HOME/.vim/vimundo
set undofile

" insert space characters whenever the tab key is pressed
set expandtab
" set number of spaces that <Tab> uses while editing
set tabstop=2
" backspace over an indent removes 2 spaces as one unit
set softtabstop=2
" set number of space characters inserted for indentation
set shiftwidth=2

" enable mouse in all modes so scroll events reach vim (e.g. inside tmux)
set mouse=a
" use SGR mouse protocol: reliable scrolling inside tmux / wide terminals
if has('mouse_sgr')
  set ttymouse=sgr
endif

set smartindent
set ignorecase
set smartcase

" fold by syntax (za toggle, zR open all, zM close all)
" SimpylFold still overrides this for Python
set foldmethod=syntax

set hidden

"----------------------------------------------------------------------------------------------------------------------"
" Appearance 
"----------------------------------------------------------------------------------------------------------------------"
" set color scheme to dark blue 
colorscheme dichromatic
" colorscheme gruvbox
set background=dark

if &term =~ '256color'
  " disable Background Color Erase (BCE) so that color schemes
  " render properly when inside 256-color tmux and GNU screen.
  " see also http://snk.tuxfamily.org/log/vim-256color-bce.html
    set t_ut=
endif

" start with ruler
set ruler

" show title
set title

" syntax on wax off
syntax on

set showcmd                     "Show incomplete cmds down the bottom
set showmode                    "Show current mode down the bottom
set number                      "Line numbers are good
set backspace=indent,eol,start  "Allow backspace in insert mode
" Let the arrow keys move across line boundaries: <Left> at column 1 goes to the
" end of the previous line, <Right> at EOL goes to the start of the next.
" <,> are the normal/visual-mode arrows; [,] are the insert/replace-mode ones.
" h and l are deliberately left out so they stay line-bounded.
set whichwrap+=<,>,[,]
set incsearch

set scrolloff=8

set colorcolumn=80
highlight ColorColumn ctermbg=0 guibg=lightgrey

"----------------------------------------------------------------------------------------------------------------------"
" Mappings
"
"" block commenting
noremap <F2> :call Comment()<CR>
noremap <F3> :call Uncomment()<CR>

" CTRL-Z is Undo; not in cmdline though
noremap <C-Z> u
inoremap <C-Z> <C-O>u

" CTRL-Y is Redo in normal mode (native <C-R> also works).
" Insert-mode <C-Y> intentionally left unmapped: lets YCM accept a completion
" with <C-y>, and restores native <C-Y> (copy char from the line above).
noremap <C-Y> <C-R>

" map for quick "change to current directory"
map ,cd :cd %:p:h<CR>

nnoremap <silent> <F5> :TagbarToggle<CR>

" shortcut to open NERDTree
nnoremap <F6> :NERDTreeToggle<CR>

let g:ctrlp_map = '<C-p>'
let g:ctrlp_cmd = 'CtrlP'

noremap <C-Down>  <C-W>j
noremap <C-Up>    <C-W>k
noremap <C-Left>  <C-W>h
noremap <C-Right> <C-W>l

" Insert-mode word editing
" keep <Esc> snappy since the Option/Alt (Meta) sequence starts with ESC
set ttimeout ttimeoutlen=30
" Option (mac) / Alt (linux) + Backspace: delete the word before the cursor.
" The terminal must send it as Meta (ESC prefix): iTerm2 'Option as Meta',
" xterm/kitty default; tmux forwards it. It then sends ESC + DEL. Map both
" the <M-BS> notation and the raw ESC+DEL bytes so it works either way.
inoremap <M-BS> <C-w>
execute "inoremap \<Esc>\<Char-0x7f> \<C-w>"
" Ctrl+Left / Ctrl+Right: skip back/forward one word (xterm-keys passes these via tmux)
inoremap <C-Left>  <C-o>b
inoremap <C-Right> <C-o>w

let py_template = [
            \"#!/usr/bin/env python",
            \"",
            \"def fnc():",
            \"  return None",
            \"",
            \"def test():",
            \"  assert fnc() == None",
            \"",
            \"if __name__ == \"__main__\":",
            \"  test()",
            \""
            \]
inoremap <C-T> <C-o>:set paste<CR><C-o>:call append(line('$'), py_template)<CR><C-o>:set nopaste<CR>

command FormatJson %!python3 -m json.tool --indent 2

"----------------------------------------------------------------------------------------------------------------------"
" Autocommands
"----------------------------------------------------------------------------------------------------------------------"

augroup vimrc_autocmds
  autocmd!
  " Convert any literal tabs to spaces on save (expandtab only affects new
  " input). Skip filetypes that REQUIRE real tabs.
  autocmd BufWritePre * if &expandtab && index(['make','go'], &filetype) < 0 | retab | endif
augroup END

" Yank -> system clipboard.
if has('mac')
  " +clipboard build: the unnamed register is the OS clipboard, so y/d/c/p all
  " use it; "0p pastes the last yank if a delete clobbered it.
  set clipboard=unnamed
else
  " Linux vim is built -clipboard, so mirror every plain yank (y into the
  " unnamed register) via OSC52: the terminal sets the local clipboard, works
  " over SSH, and tmux forwards it (.tmux.conf: set-clipboard on). Deletes and
  " changes are excluded so d/c don't clobber the clipboard. Guard keeps first
  " launch (plugin not yet installed) quiet. Explicit registers stay vim-local.
  let g:oscyank_silent = 1        " no 'N chars copied' echo on every yank
  augroup osc52_yank
    autocmd!
    autocmd TextYankPost *
          \ if exists(':OSCYankRegister') && v:event.operator is# 'y' && v:event.regname is# ''
          \ |   execute 'OSCYankRegister "'
          \ | endif
  augroup END
endif


"----------------------------------------------------------------------------------------------------------------------"
" Plugins
"----------------------------------------------------------------------------------------------------------------------"
" MiniBufExplorer
let g:miniBufExplModSelTarget = 1
let g:miniBufExplBuffersNeeded = 1

" Universal Ctags for Tagbar + EasyTags (Apple's /usr/bin/ctags is a stub)
let s:ctags = has('mac') ? '/opt/homebrew/bin/ctags' : '/usr/bin/ctags'

" TagBar
let tagbar_ctags_bin = s:ctags
" Don't build a tag tree for files over 1 MB. Tagbar renders one vimscript
" function call per tag: a 3 MB vmlinux.h yields 103k tags, costing ~100 s on
" open and ~20 s again on every buffer switch, because it re-prints the whole
" tree each time the current buffer changes. :TagbarForceUpdate builds it anyway.
let g:tagbar_file_size_limit = 1024 * 1024
" autocmd vimenter * TagbarOpen
autocmd VimEnter * nested :TagbarOpen

" Drop Tagbar's WinEnter handler. It calls close() on quit, which Vim 9
" forbids inside a WinEnter autocmd (E1312). Use :qa to quit instead.
augroup TagbarFixE1312
  autocmd!
  autocmd BufWinEnter,WinEnter * if exists('#TagbarAutoCmds#WinEnter')
        \ |   execute 'autocmd! TagbarAutoCmds WinEnter *'
        \ | endif
augroup END

set tags=tags,./tags

" External source trees (glibc, kernel) for tag + cscope navigation.
" Build indexes with: (kernel) make ARCH=x86_64 tags cscope (gmake on mac) ; (glibc) ctags -R . && cscope -Rbq
set tags+=~/src/glibc/tags,~/src/linux/tags
if has('cscope')
  set cscopetag           " :tag and <C-]> also consult cscope
  set csto=1              " try ctags first, then cscope
  " ':cs add' does not expand '~', so do it here. Guarding on filereadable()
  " also means a tree that hasn't been indexed yet is skipped quietly instead
  " of erroring behind a silent!.
  for s:csdb in [expand('~/src/glibc/cscope.out'), expand('~/src/linux/cscope.out')]
    if filereadable(s:csdb)
      " 'silent' so the "Added cscope database" message does not trigger a
      " hit-enter prompt at every startup. Not 'silent!' -- filereadable()
      " already guards the missing-file case, so a real error should show.
      execute 'silent cs add' fnameescape(s:csdb) fnameescape(fnamemodify(s:csdb, ':h'))
    endif
  endfor
  " cscope queries on the word under the cursor:
  nnoremap <leader>fg :cs find g <C-r><C-w><CR>   " global definition
  nnoremap <leader>fs :cs find s <C-r><C-w><CR>   " all symbol occurrences
  nnoremap <leader>fc :cs find c <C-r><C-w><CR>   " callers of this function
  nnoremap <leader>fd :cs find d <C-r><C-w><CR>   " functions this one calls
endif
" EasyTags
let g:easytags_cmd = s:ctags
let g:easytags_auto_update = 0
let g:easytags_always_enabled = 0
let g:easytags_auto_highlight = 0
let g:easytags_suppress_ctags_warning = 1

" NERDTree
" close vim if the only window left open is a NERDTree
autocmd bufenter * if (winnr("$") == 1 && exists("b:NERDTree") && b:NERDTree.isTabTree()) | q | endif

" Open NERDTree when vim starts
let g:NERDTreeDirArrowExpandable = '+'
let g:NERDTreeDirArrowCollapsible = '-'

augroup NERD
    au!
    autocmd VimEnter * NERDTree
    autocmd VimEnter * wincmd p
augroup END

" CtrlP
set wildignore+=*/tmp/*,*.so,*.swp,*.zip,*/build/*,*/dist/*
let g:ctrlp_working_path_mode = 'ra'

" YCM
let g:ycm_collect_identifiers_from_tags_files=1
" Run clang-tidy inside clangd (checks configured in ~/.config/clangd/config.yaml);
" don't auto-insert #includes on completion.
let g:ycm_clangd_args = ['--clang-tidy', '--header-insertion=never']
let mapleader = ","

" ,g -- jump to definition, LSP first and tags second.
"
" ':YcmCompleter GoTo' alone is useless in a tree clangd cannot configure:
" ~/src/linux has no compile_commands.json, so clangd resolves nothing there
" and ,g just fails. Falling back to ':tjump' picks up the ctags index built
" by 'make ARCH=x86_64 tags', and because 'cscopetag' is set that consults the
" cscope database too. Net effect: ,g works on C++ projects via clangd and on
" the kernel via tags, with the same keystroke.
"
" Success is detected by the cursor actually moving -- YCM reports a failed
" GoTo as a message rather than a catchable exception.
function! s:GoToDefinition() abort
  let l:word = expand('<cword>')
  let l:here = [bufnr('%'), line('.'), col('.')]

  if exists(':YcmCompleter') == 2
    silent! YcmCompleter GoTo
    if [bufnr('%'), line('.'), col('.')] !=# l:here
      return
    endif
  endif

  if empty(l:word)
    return
  endif

  try
    execute 'tjump' l:word
  catch
    echohl WarningMsg
    echomsg 'GoTo: no LSP result and no tag for "' . l:word . '"'
    echohl None
  endtry
endfunction

nnoremap <silent> <leader>g :call <SID>GoToDefinition()<CR>
nnoremap <leader>r :YcmCompleter GoToReferences<CR>
nnoremap <leader>def :YcmCompleter GoToDefinition<CR>
nnoremap <leader>dec :YcmCompleter GoToDeclaration<CR>

" clangd / YCM power maps (keys picked to not extend ,g or ,r)
nnoremap <leader>i  :YcmCompleter GoToImplementation<CR>
nnoremap <leader>a  :YcmCompleter GoToAlternateFile<CR>
nnoremap <leader>t  :YcmCompleter GetType<CR>
nnoremap <leader>T  :YcmCompleter GoToType<CR>
nnoremap <leader>o  :YcmCompleter GoToDocumentOutline<CR>
nnoremap <leader>D  :YcmCompleter GetDoc<CR>
nnoremap <leader>F  :FormatCode<CR>
vnoremap <leader>F  :FormatLines<CR>
nnoremap <leader>R  :YcmCompleter RefactorRename<Space>
nnoremap <leader>fx :YcmCompleter FixIt<CR>
nnoremap <leader>ca :YcmCompleter GoToCallers<CR>
nnoremap <leader>ce :YcmCompleter GoToCallees<CR>
nnoremap <leader># :YcmCompleter GoToInclude<CR>
nmap     <leader>h  <plug>(YCMHover)

" Diagnostics: move detailed-message off ,d (clashed with ,def/,dec) to ,dd,
" send diagnostics to the location list, jump with ]d / [d.
let g:ycm_key_detailed_diagnostics = '<leader>dd'
let g:ycm_always_populate_location_list = 1
nnoremap ]d :lnext<CR>
nnoremap [d :lprev<CR>

" Insert the C++ Makefile skeleton at the top of the file (real tabs preserved).
nnoremap <leader>mk :0read ~/.vim/templates/Makefile<CR>

" Run the current python file (its test()) in a shell.
nnoremap <leader>pt :!python3 %<CR>

" Insert the Google Test skeleton at the top of the file (unit test).
nnoremap <leader>ut :0read ~/.vim/templates/gtest.cpp<CR>


"

"----------------------------------------------------------------------------------------------------------------------"
" Custom Functions
"----------------------------------------------------------------------------------------------------------------------"

" Comments range (handles multiple file types) 
function! Comment() range 
  if &filetype == "c" || &filetype == "php" || &filetype == "css" 
    execute ":" . a:firstline . "," . a:lastline . 's/^\(.*\)$/\/\* \1 \*\//' 
  elseif &filetype == "html" || &filetype == "xml" || &filetype == "xslt" || &filetype == "xsd" 
    execute ":" . a:firstline . "," . a:lastline . 's/^\(.*\)$/<!-- \1 -->/' 
  else 
    if &filetype == "java" || &filetype == "cpp" || &filetype == "cs" 
      let commentString = "\\/\\/" 
    elseif &filetype == "vim" 
      let commentString = '"' 
    elseif &filetype == "sql" 
      let commentString = '--' 
    else 
      let commentString = "#" 
    endif 
    execute ":" . a:firstline . "," . a:lastline . 's/^/' . commentString . ' /' 
  endif 
endfunction 

" Uncomments range (handles multiple file types) 
function! Uncomment() range 
  if &filetype == "c" || &filetype == "php" || &filetype == "css" || &filetype == "html" || &filetype == "xml" || &filetype == "xslt" || &filetype == "xsd" 
    " http://www.vim.org/tips/tip.php?tip_id=271 
    execute ":" . a:firstline . "," . a:lastline . 's/^\([/(]\*\|<!--\) \(.*\) \(\*[/)]\|-->\)$/\2/' 
  else 
    if &filetype == "java" || &filetype == "cpp" || &filetype == "cs" 
      let commentString = "\\/\\/" 
    elseif &filetype == "vim" 
      let commentString = '"' 
    elseif &filetype == "sql" 
      let commentString = '--' 
    else 
      let commentString = "#" 
    endif 
    execute ":" . a:firstline . "," . a:lastline . 's/^' . commentString . ' //' 
  endif 
endfunction 

command! -complete=shellcmd -nargs=+ Shell call s:RunShellCommand(<q-args>)
function! s:RunShellCommand(cmdline)
  echo a:cmdline
  let expanded_cmdline = a:cmdline
  for part in split(a:cmdline, ' ')
     if part[0] =~ '\v[%#<]'
        let expanded_part = fnameescape(expand(part))
        let expanded_cmdline = substitute(expanded_cmdline, part, expanded_part, '')
     endif
  endfor
  botright new
  setlocal buftype=nofile bufhidden=wipe nobuflisted noswapfile nowrap
  call setline(1, 'You entered:    ' . a:cmdline)
  call setline(2, 'Expanded Form:  ' .expanded_cmdline)
  call setline(3,substitute(getline(2),'.','=','g'))
  execute '$read !'. expanded_cmdline
  setlocal nomodifiable
  
endfunction


