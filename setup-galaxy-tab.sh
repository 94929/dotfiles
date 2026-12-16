#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"
apps_dir="${DOTFILES_APPS_DIR:-/Applications}"
betterdisplay="$apps_dir/BetterDisplay.app/Contents/MacOS/BetterDisplay"
parsec="$apps_dir/Parsec.app"
name='Galaxy Tab S8 Ultra'
screen=(-objectType=VirtualScreen "-name=$name")
display=(-objectType=display "-name=$name")
launch_dir="$HOME/Library/LaunchAgents"
label=local.galaxytab.TabPointer
domain="gui/$(id -u)"
service="$domain/$label"
plist="$launch_dir/$label.plist"

if [[ ! -x "$betterdisplay" || ! -d "$parsec" ]]; then
    printf '%s\n' 'Install BetterDisplay and Parsec with brew bundle first.' >&2
    exit 1
fi

parsec_dir="$HOME/.parsec"
if pgrep -x parsecd >/dev/null; then
    printf '%s\n' 'Quit Parsec and rerun this script to apply bandwidth and host audio settings.'
elif [[ -d /Users/Shared/.parsec || -L "$parsec_dir" ]]; then
    printf '%s\n' 'Set the bandwidth and host audio options manually for this Parsec installation.'
elif ! python3 galaxy-tab/parsec-settings.py "$parsec_dir"; then
    printf '%s\n' 'Set the bandwidth and host audio options in Parsec Advanced Settings.'
fi

tmp=$(mktemp -d)
snapshot="$tmp/displays.json"
target_id=0
activated=0
recover_layout=0
cleanup() {
    local status=$?
    trap - EXIT
    if [[ $recover_layout == 1 ]]; then
        local verify_target=$target_id
        if [[ $activated == 1 ]]; then
            "$betterdisplay" set "${screen[@]}" -connected=off >/dev/null || true
            verify_target=0
        fi
        "$tmp/display-layout" restore "$snapshot" "$target_id" || true
        "$tmp/display-layout" verify "$snapshot" "$verify_target" || true
    fi
    rm -rf "$tmp"
    exit "$status"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

# BetterDisplay versions return either a JSON array or comma-separated JSON objects.
tab_record() {
    local listing
    listing=$("$betterdisplay" get -identifiers) || return 1
    jq -ceRs --arg name "$name" '
        . as $raw | (try fromjson catch ("[" + $raw + "]" | fromjson))
        | if type == "object" then [.] else . end
        | map(select(.name == $name)) as $matches
        | if ($matches | length) > 1 or any($matches[]; .deviceType != "VirtualScreen")
          then error("The display name is ambiguous") else $matches[0] // {} end
    ' <<< "$listing"
}

open -g -a "$apps_dir/BetterDisplay.app"
record=
for ((attempt=0; attempt<15; attempt++)); do
    if record=$(tab_record 2>"$tmp/list-error"); then break; fi
    sleep 1
done
if [[ -z "$record" ]]; then
    cat "$tmp/list-error" >&2
    printf '%s\n' 'Could not identify displays through BetterDisplay. Check its first-run setup and CLI integration.' >&2
    exit 1
fi

connected=off
if [[ "$record" != '{}' ]]; then
    connected=$("$betterdisplay" get "${screen[@]}" -connected)
    [[ "$connected" == on || "$connected" == off ]]
fi
if [[ "$connected" == on ]]; then
    target_id=$(jq -er '.displayID | tonumber | select(. > 0)' <<< "$record")
fi

swiftc galaxy-tab/DisplayLayout.swift -o "$tmp/display-layout"
"$tmp/display-layout" snapshot "$snapshot" "$target_id"
recover_layout=1
if [[ "$record" == '{}' ]]; then
    activated=1
    "$betterdisplay" create -type=VirtualScreen "-virtualScreenName=$name" \
        -aspectWidth=16 -aspectHeight=10 -sizeInch=14.6 -virtualScreenHiDPI=on \
        -useResolutionList=on -resolutionList=1480x924,1920x1200,2960x1848,3840x2400 -connected=on >/dev/null
elif [[ "$connected" == off ]]; then
    activated=1
    "$betterdisplay" set "${screen[@]}" -connected=on >/dev/null
fi

for ((attempt=0; attempt<15; attempt++)); do
    if record=$(tab_record) && id=$(jq -er '.displayID | tonumber | select(. > 0)' <<< "$record"); then
        target_id=$id
        break
    fi
    sleep 1
done
[[ "$target_id" != 0 ]]

tab_mode_ok() {
    [[ "$("$betterdisplay" get "${display[@]}" -resolution)" == 1920x1200 &&
       "$("$betterdisplay" get "${display[@]}" -hiDPI)" == on &&
       "$("$betterdisplay" get "${display[@]}" -refreshRate)" == 60Hz ]]
}
if ! tab_mode_ok; then
    "$betterdisplay" set "${display[@]}" -resolution=1920x1200 -hiDPI=on -refreshRate=60Hz >/dev/null
fi

# Restore any moved physical displays, then verify both the layout and target mode.
if [[ "$activated" == 1 ]]; then
    "$tmp/display-layout" restore "$snapshot" "$target_id" place
else
    "$tmp/display-layout" restore "$snapshot" "$target_id"
fi
"$tmp/display-layout" verify "$snapshot" "$target_id"
tab_mode_ok
recover_layout=0

app="$HOME/Applications/TabPointer.app"
# Reuse the previous helper and login job if present. Retry loading our own
# plist if the previous run installed it before the GUI domain was ready.
if launchctl print "$service" >/dev/null 2>&1 || pgrep -x TabPointer >/dev/null; then
    printf '%s\n' 'Existing TabPointer installation detected.'
    exit 0
fi
if [[ -e "$plist" || -L "$plist" ]]; then
    if [[ "$(plutil -extract ProgramArguments.3 raw "$plist" 2>/dev/null)" == "$app" ]]; then
        codesign --verify "$app"
        launchctl bootstrap "$domain" "$plist"
    else
        printf '%s\n' 'Keeping the existing TabPointer login item.'
    fi
    exit 0
fi

if [[ ! -e "$app" && ! -L "$app" ]]; then
    built="$tmp/TabPointer.app"
    mkdir -p "$built/Contents/MacOS" "$HOME/Applications"
    cp galaxy-tab/TabPointer.Info.plist "$built/Contents/Info.plist"
    swiftc -O galaxy-tab/TabPointer.swift -o "$built/Contents/MacOS/TabPointer"
    codesign --sign - "$built"
    mv "$built" "$app"
fi
codesign --verify "$app"

mkdir -p "$launch_dir"
plist_tmp=$(mktemp "$launch_dir/$label.XXXXXX")
plutil -create xml1 "$plist_tmp"
plutil -insert Label -string "$label" "$plist_tmp"
plutil -insert ProgramArguments -json '["/usr/bin/open","-g","-a"]' "$plist_tmp"
plutil -insert ProgramArguments.3 -string "$app" "$plist_tmp"
plutil -insert RunAtLoad -bool YES "$plist_tmp"
plutil -lint "$plist_tmp"
/bin/chmod 644 "$plist_tmp"
mv "$plist_tmp" "$plist"
launchctl bootstrap "$domain" "$plist"
