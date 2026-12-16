#!/usr/bin/env bash
set -euo pipefail

uuid=${1:?Expected the Galaxy Tab virtual display UUID}
[[ "$uuid" =~ ^[[:xdigit:]]{8}-[[:xdigit:]]{4}-[[:xdigit:]]{4}-[[:xdigit:]]{4}-[[:xdigit:]]{12}$ ]]
uuid=$(printf '%s' "$uuid" | tr '[:lower:]' '[:upper:]')
remote=git@github.com:94929/PaneHop.git
# Reviewed revision from main. Update this pin when adopting a new build.
revision=43b78fdfa3411b14b94e7bffc8ac6d92e74e4b86
support="$HOME/Library/Application Support/PaneHop"
identity_file="$support/Signing/identity.sha1"
keychain="$HOME/Library/Keychains/login.keychain-db"
checkout="$support/dotfiles-source"
app="$HOME/Applications/PaneHop.app"
receipt="$support/dotfiles-installed-revision"
bundle_id=local.panehop.PaneHop

if [[ -r "$identity_file" ]]; then
    fingerprint=$(cat "$identity_file")
else
    fingerprint=$(security find-identity -p codesigning "$keychain" |
        awk '/"PaneHop Local Signing"/ {print $2}' | sort -u)
    if [[ ! "$fingerprint" =~ ^[[:xdigit:]]{40}$ ]]; then
        printf '%s\n' 'Create one PaneHop Local Signing certificate in Keychain Access, then retry.' >&2
        exit 1
    fi
    (
        umask 077
        mkdir -p "$(dirname "$identity_file")"
        set -o noclobber
        printf '%s\n' "$fingerprint" > "$identity_file"
    )
fi
[[ "$fingerprint" =~ ^[[:xdigit:]]{40}$ ]]
requirement="identifier \"$bundle_id\" and certificate leaf = H\"$fingerprint\""
verify_app() {
    codesign --verify --deep --strict "$1" &&
        codesign --verify -R="$requirement" "$1"
}

ensure_login() {
    # Keep the previous installer’s LaunchAgent as the sole startup mechanism if present.
    local label=local.dotfiles.panehop-login
    local plist="$HOME/Library/LaunchAgents/$label.plist"
    local domain="gui/$(id -u)"
    if [[ -e "$plist" || -L "$plist" ]]; then
        [[ "$(plutil -extract ProgramArguments.3 raw "$plist")" == "$app" ]]
        if ! launchctl print "$domain/$label" >/dev/null 2>&1; then
            launchctl bootstrap "$domain" "$plist"
        fi
        return
    fi
    osascript - "$app" <<'APPLESCRIPT'
on run argv
    set appPath to item 1 of argv
    tell application "System Events"
        if exists (login items whose path is appPath) then return
        if exists login item "PaneHop" then error "Check the existing PaneHop login item path."
        make new login item at end with properties {path:appPath, hidden:false}
        if not (exists (login items whose path is appPath)) then error "PaneHop login registration failed."
    end tell
end run
APPLESCRIPT
}

if [[ -e "$app" || -L "$app" ]]; then
    verify_app "$app"
    if [[ ! -f "$receipt" ]]; then
        printf '%s\n' 'Keeping the independently installed PaneHop.'
        ensure_login
        exit 0
    fi
fi

if [[ ! -d "$app" || "$(cat "$receipt")" != "$revision" ]]; then
    if pgrep -x PaneHop >/dev/null; then
        printf '%s\n' 'Quit PaneHop before updating its signed app.' >&2
        exit 1
    fi
    export GIT_SSH_COMMAND='ssh -o BatchMode=yes -o StrictHostKeyChecking=yes'
    mkdir -p "$support" "$HOME/Applications"
    if [[ ! -e "$checkout" && ! -L "$checkout" ]]; then
        git clone --branch main --single-branch "$remote" "$checkout"
    fi
    [[ "$(git -C "$checkout" rev-parse --show-toplevel)" == "$checkout" &&
       "$(git -C "$checkout" remote get-url origin)" == "$remote" &&
       -z "$(git -C "$checkout" status --porcelain --untracked-files=normal)" ]]
    if ! git -C "$checkout" cat-file -e "$revision^{commit}"; then
        git -C "$checkout" fetch origin main
    fi
    git -C "$checkout" merge-base --is-ancestor "$revision" origin/main
    git -C "$checkout" checkout --detach "$revision"
    (cd "$checkout" && bash build.sh signed)
    verify_app "$checkout/build/PaneHop.app"

    stage=$(mktemp -d "$HOME/Applications/.panehop.XXXXXX")
    installed=0
    cleanup() {
        if [[ "$installed" == 0 && -d "$stage/previous.app" && ! -e "$app" ]]; then
            mv "$stage/previous.app" "$app" || return
        fi
        rm -rf "$stage"
    }
    trap cleanup EXIT
    ditto "$checkout/build/PaneHop.app" "$stage/PaneHop.app"
    if [[ -d "$app" ]]; then mv "$app" "$stage/previous.app"; fi
    mv "$stage/PaneHop.app" "$app"
    printf '%s\n' "$revision" > "$receipt"
    installed=1
fi

if ! defaults read "$bundle_id" destinationDisplay >/dev/null 2>&1; then
    defaults write "$bundle_id" destinationDisplay -string "$uuid"
fi
if ! defaults read "$bundle_id" smooth60 >/dev/null 2>&1; then
    defaults write "$bundle_id" smooth60 -bool false
fi

ensure_login
if ! pgrep -x PaneHop >/dev/null; then open -g "$app"; fi
