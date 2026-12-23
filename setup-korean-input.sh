#!/usr/bin/env bash
set -e

cd "$(dirname "$0")"
launch_agent="local.dotfiles.right-command-f18.plist"
launch_dir="$HOME/Library/LaunchAgents"
launch_domain="gui/$(id -u)"
launch_service="$launch_domain/local.dotfiles.right-command-f18"

/usr/bin/swift - <<'SWIFT'
import Carbon
import Foundation

let requiredSources = [
    "com.apple.keylayout.ABC",
    "com.apple.inputmethod.Korean.2SetKorean"
]
let inputSources = TISCreateInputSourceList(nil, true).takeRetainedValue() as? [TISInputSource] ?? []

for identifier in requiredSources {
    guard let source = inputSources.first(where: { source in
        guard let property = TISGetInputSourceProperty(source, kTISPropertyInputSourceID) else {
            return false
        }
        return Unmanaged<CFString>.fromOpaque(property).takeUnretainedValue() as String == identifier
    }) else {
        throw NSError(domain: "dotfiles.inputSources", code: 1, userInfo: [
            NSLocalizedDescriptionKey: "Input source unavailable: \(identifier)"
        ])
    }

    if let enabled = TISGetInputSourceProperty(source, kTISPropertyInputSourceIsEnabled),
       CFBooleanGetValue(Unmanaged<CFBoolean>.fromOpaque(enabled).takeUnretainedValue()) {
        continue
    }

    let status = TISEnableInputSource(source)
    guard status == noErr else {
        throw NSError(domain: NSOSStatusErrorDomain, code: Int(status), userInfo: [
            NSLocalizedDescriptionKey: "Could not enable input source: \(identifier)"
        ])
    }
}
SWIFT

# Shortcut 60 is Select the previous input source. Key code 79 is F18.
/usr/bin/defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add 60 '
<dict>
  <key>enabled</key><true/>
  <key>value</key>
  <dict>
    <key>parameters</key>
    <array><integer>65535</integer><integer>79</integer><integer>8388608</integer></array>
    <key>type</key><string>standard</string>
  </dict>
</dict>'
/System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings -u

mapping_dir="$HOME/Library/Application Support/Keyboard Mappings"
mapping_script="$mapping_dir/mx-keys-mapping.py"
mkdir -p "$launch_dir" "$mapping_dir"
install -m 644 mx-keys-mapping.py "$mapping_script"
staged_agent=$(mktemp)
trap 'rm -f "$staged_agent"' EXIT
cp "$launch_agent" "$staged_agent"
/usr/bin/plutil -replace ProgramArguments.1 -string "$mapping_script" "$staged_agent"
if ! cmp -s "$staged_agent" "$launch_dir/$launch_agent"; then
    if launchctl print "$launch_service" >/dev/null 2>&1; then
        launchctl bootout "$launch_service"
    fi
    install -m 644 "$staged_agent" "$launch_dir/$launch_agent"
fi
if ! launchctl print "$launch_service" >/dev/null 2>&1; then
    launchctl bootstrap "$launch_domain" "$launch_dir/$launch_agent"
fi

/usr/bin/python3 "$mapping_script"
