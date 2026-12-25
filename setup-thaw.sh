#!/usr/bin/env bash
set -euo pipefail

domain=com.stonerl.Thaw
layout=MenuBarItemManager.savedSectionOrder

[[ -d /Applications/Thaw.app ]] || exit 0
if pgrep -x -u "$UID" Thaw >/dev/null ||
   defaults read "$domain" hasCompletedFirstLaunch >/dev/null 2>&1 ||
   defaults read "$domain" "$layout" >/dev/null 2>&1; then
    echo "Keeping existing Thaw settings."
    exit 0
fi

# Thaw 3 uses integer 0 for automatic arrangement and smart re-hiding.
defaults write "$domain" SimpleMode -bool true
defaults write "$domain" MenuBarArrangementMode -int 0
defaults write "$domain" EnableNativeAppHiding -bool false
defaults write "$domain" EnableAlwaysHiddenSection -bool false
defaults write "$domain" AutoRehide -bool true
defaults write "$domain" RehideStrategy -int 0
defaults write "$domain" NewItemsSection -string hidden
defaults write "$domain" SUEnableAutomaticChecks -bool true
defaults write "$domain" SUAutomaticallyUpdate -bool true

# Itsycal's title follows the yyMMdd format set by .osxrc.
defaults write "$domain" "$layout" "{
    visible = (
        \"me.weishu.Weft:원 안에 있는 원\",
        \"com.stonerl.Thaw:Thaw.ControlItem.Visible\",
        \"com.apple.MenuBarAgent:com.apple.menuextra.wifi\",
        \"com.apple.MenuBarAgent:com.apple.menuextra.bluetooth\",
        \"com.mowglii.ItsycalApp:Itsycal, $(date +%y%m%d)\",
        \"com.apple.TextInputMenuAgent:Item\",
        \"com.apple.MenuBarAgent:com.apple.menuextra.controlcenter\",
        \"com.apple.MenuBarAgent:com.apple.menuextra.clock\"
    );
    hidden = (
        \"com.superlogical.rex:Rex Server running\",
        \"com.openai.sky.app:Dot\",
        \"GamePolicyAgent:Rocket, filled\",
        \"com.openai.codex:ChatGPT\"
    );
}"

open -a Thaw
echo "Finish Thaw onboarding and enable Launch at Login."
