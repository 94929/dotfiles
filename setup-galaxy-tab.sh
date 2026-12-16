#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"
apps_dir="${DOTFILES_APPS_DIR:-/Applications}"
betterdisplay="$apps_dir/BetterDisplay.app/Contents/MacOS/BetterDisplay"
name='Galaxy Tab S8 Ultra'
screen=(-objectType=VirtualScreen "-name=$name")
display=(-objectType=display "-name=$name")
if [[ ! -x "$betterdisplay" ]]; then
    printf '%s\n' 'Install BetterDisplay with brew bundle first.' >&2
    exit 1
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

if [[ ${1:-} == --panehop-only ]]; then
    uuid=$(jq -er '.UUID | select(type == "string")' <<< "$record")
    bash galaxy-tab/setup-panehop.sh "$uuid"
    exit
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


uuid=$(jq -er '.UUID | select(type == "string")' <<< "$record")
if ! bash galaxy-tab/setup-panehop.sh "$uuid"; then
    printf '%s\n' 'PaneHop setup is pending. See the README and rerun with --panehop-only.' >&2
fi
