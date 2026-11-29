#!/usr/bin/env bash

# install packages using brew
brew update
brew bundle --file=.brewrc || exit 1

# Install the Node.js major version used by this setup.
fnm install 24 || exit 1
fnm default 24 || exit 1

# if .gitconfig does not exist under the home directory, link one from here
[ ! -f $HOME/.gitconfig ] && ln -nfs $PWD/.gitrc $HOME/.gitconfig

# if .tmux.conf does not exist under the home directory, link one from here
[ ! -f $HOME/.tmux.conf ] && ln -nfs $PWD/.tmuxrc $HOME/.tmux.conf

# change default shell to zsh, install oh-my-zsh, link .zshrc
chsh -s $(which zsh)
sh -c "$(wget https://raw.githubusercontent.com/robbyrussell/oh-my-zsh/master/tools/install.sh -O -)"
git clone https://github.com/zsh-users/zsh-syntax-highlighting.git ${ZSH_CUSTOM:-~/.oh-my-zsh/custom}/plugins/zsh-syntax-highlighting
git clone https://github.com/zsh-users/zsh-autosuggestions ${ZSH_CUSTOM:-~/.oh-my-zsh/custom}/plugins/zsh-autosuggestions
wget https://raw.githubusercontent.com/rupa/z/master/z.sh -O ~/.z
ln -nfs $PWD/.aliases $HOME/.aliases && ln -nfs $PWD/.exports $HOME/.exports && ln -nfs $PWD/.zshrc $HOME/.zshrc

# source macOS configuration file
source $PWD/.osxrc

# install vimrc
git submodule update --recursive --remote
bash $PWD/vimrc/setup.sh
