" Neovim entry point (~/.config/nvim/init.vim) sharing ~/.vimrc

set runtimepath^=~/.vim runtimepath+=~/.vim/after
let &packpath = &runtimepath

if filereadable(expand('~/.vimrc'))
  source ~/.vimrc
endif
