#!/usr/bin/env bash
set -e

cd "$(dirname "$0")"
repo_dir=$PWD

if [[ ${1:-} != --config-only ]]; then
    brew update
    brew bundle --file=.brewrc
fi

fnm install 24
fnm default 24

uv python install 3.14
uv python pin --global 3.14
python_base="$HOME/.local/share/venvs/python314-base"
if [[ ! -x "$python_base/bin/python" ]]; then
    mkdir -p "$(dirname "$python_base")"
    uv venv --python 3.14 "$python_base"
fi

"$(brew --prefix rustup)/bin/rustup" default stable

code --install-extension ms-python.python \
    --install-extension ms-python.vscode-pylance \
    --install-extension rust-lang.rust-analyzer \
    --install-extension Dart-Code.flutter \
    --install-extension dbaeumer.vscode-eslint \
    --install-extension esbenp.prettier-vscode

bash "$repo_dir/setup-korean-input.sh"

checkout_dependency() {
    local url=$1 commit=$2 destination=$3
    if [[ -d "$destination" || -L "$destination" || -e "$destination" ]]; then
        if [[ "$(git -C "$destination" rev-parse --show-toplevel 2>/dev/null)" == "$destination" &&
              "$(git -C "$destination" rev-parse HEAD)" == "$commit" ]]; then
            return
        fi
        printf 'Existing dependency differs: %s\n' "$destination" >&2
        return 1
    fi
    local temporary
    temporary=$(mktemp -d "${destination}.XXXXXX")
    git -C "$temporary" init -q
    git -C "$temporary" remote add origin "$url"
    git -C "$temporary" fetch -q --depth=1 origin "$commit"
    git -C "$temporary" checkout -q --detach FETCH_HEAD
    mv "$temporary" "$destination"
}

checkout_dependency https://github.com/ohmyzsh/ohmyzsh.git \
    8e3f188f0163b652e8c899bc47aae5ba66cfce45 "$HOME/.oh-my-zsh"
custom_plugins="$HOME/.oh-my-zsh/custom/plugins"
checkout_dependency https://github.com/zsh-users/zsh-syntax-highlighting.git \
    71cc62871d79f0e68bfd6ccecbc624bb1a0ebbc2 "$custom_plugins/zsh-syntax-highlighting"
checkout_dependency https://github.com/zsh-users/zsh-autosuggestions.git \
    85919cd1ffa7d2d5412f6d3fe437ebdbeeec4fc5 "$custom_plugins/zsh-autosuggestions"
curl --fail --silent --show-error --location \
    https://raw.githubusercontent.com/rupa/z/d37a763a6a30e1b32766fecc3b8ffd6127f8a0fd/z.sh \
    --output "$HOME/.z"

git submodule update --init --recursive
(cd vimrc && bash setup.sh)

if [[ "$SHELL" != */zsh ]]; then
    chsh -s /bin/zsh
fi

[[ -e "$HOME/.gitconfig" || -L "$HOME/.gitconfig" ]] || ln -s "$repo_dir/.gitrc" "$HOME/.gitconfig"
[[ -e "$HOME/.tmux.conf" || -L "$HOME/.tmux.conf" ]] || ln -s "$repo_dir/.tmuxrc" "$HOME/.tmux.conf"
ln -nfs "$repo_dir/.aliases" "$HOME/.aliases"
ln -nfs "$repo_dir/.exports" "$HOME/.exports"
if [[ "$(readlink "$HOME/.zshrc" 2>/dev/null || true)" != "$repo_dir/.zshrc" ]]; then
    if [[ -e "$HOME/.zshrc" || -L "$HOME/.zshrc" ]]; then
        cp -pL "$HOME/.zshrc" "$(mktemp "$HOME/.zshrc.backup.XXXXXX")"
    fi
    ln -nfs "$repo_dir/.zshrc" "$HOME/.zshrc"
fi

if [[ ${DOTFILES_DEFER_MACOS:-0} != 1 ]]; then
    if ! bash "$repo_dir/setup-silicon-monitor.sh"; then
        echo "Silicon Monitor setup pending. Retry after Raycast and private repository access are ready." >&2
    fi
    bash "$repo_dir/setup-galaxy-tab.sh"
    bash "$repo_dir/.osxrc"
    bash "$repo_dir/setup-thaw.sh"
fi
