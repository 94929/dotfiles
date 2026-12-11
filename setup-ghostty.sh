#!/usr/bin/env bash
set -e

cd "$(dirname "$0")"
config_dir="${XDG_CONFIG_HOME:-$HOME/.config}/ghostty"
config="$config_dir/config.ghostty"
ghostty="/Applications/Ghostty.app/Contents/MacOS/ghostty"
launch_agent="local.dotfiles.ghostty-login.plist"
launch_dir="$HOME/Library/LaunchAgents"
launch_service="gui/$(id -u)/local.dotfiles.ghostty-login"

if [[ ! -x "$ghostty" ]]; then
    printf '%s\n' 'Ghostty is required. Run brew install --cask ghostty.' >&2
    exit 1
fi

mkdir -p "$config_dir" "$launch_dir"
if [[ ! -e "$config" && ! -L "$config" ]]; then
    install -m 644 ghostty.config "$config"
elif ! cmp -s ghostty.config "$config"; then
    printf 'Keeping existing Ghostty config at %s. Merge ghostty.config to add the hotkey.\n' "$config"
fi
"$ghostty" +validate-config

if ! cmp -s "$launch_agent" "$launch_dir/$launch_agent"; then
    if launchctl print "$launch_service" >/dev/null 2>&1; then
        launchctl bootout "$launch_service"
    fi
    install -m 644 "$launch_agent" "$launch_dir/$launch_agent"
fi
if ! launchctl print "$launch_service" >/dev/null 2>&1; then
    launchctl bootstrap "gui/$(id -u)" "$launch_dir/$launch_agent"
fi
