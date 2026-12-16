# macOS setup

Install [Homebrew](https://brew.sh/) and sign in to the Mac App Store before running the setup.

```sh
git clone --recurse-submodules https://github.com/94929/dotfiles.git
cd dotfiles
bash bootstrap.sh
```

Open a new iTerm2 window after setup. The script installs Node.js 24 through `fnm`, and Flutter projects can use `fvm install` from a directory with a `.fvmrc`.

- Install [ego lite](https://www.egolite.ai/download) separately and complete its first-run setup.
- Open Xcode and Android Studio to finish setup. Download simulator runtimes and emulator images as you need them.

## Project development

Bootstrap installs the language managers and VS Code extensions. Follow each repository's existing tool versions, package manager, and lockfiles. On new projects, record the versions in the repository.

| Stack | Project files | Run commands with |
| --- | --- | --- |
| Python | `.python-version`, `pyproject.toml`, `uv.lock` | `uv sync`, `uv run` |
| Node.js, React, Next.js | `.node-version` or `.nvmrc`, package-manager lockfile | `fnm install`, then the project's package manager |
| Rust | `rust-toolchain.toml` when pinned, `Cargo.toml`, `Cargo.lock` | `cargo` |
| Flutter | `.fvmrc`, `pubspec.yaml`, `pubspec.lock` for apps | `fvm install`, `fvm flutter` |

In VS Code, select the project's `.venv` or `.fvm/flutter_sdk` when needed.

## macOS preferences after reinstall

Run bootstrap from your logged-in macOS session. It applies fast key repeat, the 24-hour menu-bar clock with seconds, the Itsycal `yyMMdd` date, a left Dock, hidden desktop widgets, and the display sleep timeout. Enter your administrator password when prompted for the display setting. Log out and back in if held keys still show the accent menu.

- **Raycast** — Import the settings backup below or set **General → Raycast Hotkey** to **Command + Space**. Bootstrap frees that shortcut from Spotlight.
- **Itsycal** — Add Google under **System Settings → Internet Accounts** and enable Calendars. Allow Itsycal to access calendars, then select the Google calendar under **Itsycal → Settings → Events**. Enable **Launch at login** under General if you want the date on each login.
- **CleanShot X 4** — Install and activate it with your existing license. Bootstrap creates `~/Screenshot` and sets it as the export location. If CleanShot is already running, reopen it and check **General → Export location**.

## Ghostty

Setup installs Ghostty and starts it in the background at login. Press **Option + backtick** to toggle the Quick Terminal at the bottom of the primary display. It uses 85% of the display height and 92% of its width. After a fresh macOS installation, enable Ghostty in **System Settings → Privacy & Security → Accessibility** so the shortcut works from other apps. If needed, quit and reopen Ghostty after granting access.

Run `bash setup-ghostty.sh` to apply just this part after Ghostty is installed. If you already have a custom `config.ghostty`, copy the keybinding from the repository's `ghostty.config` into your config.

## Korean input shortcut

Setup enables ABC and 2-Set Korean, maps Right Command to F18 with `hidutil`, and sets F18 to switch to the previous input source. A LaunchAgent applies the mapping at login and reapplies it every five seconds to recover from keyboard reconnects. This starts in the signed-in macOS session.

Run `bash setup-korean-input.sh` to apply just this part from your logged-in macOS session.

## Reconnect to the Japan Tailscale exit node

Setup installs the standalone Tailscale app. Open it, approve the macOS VPN configuration if prompted, then sign in with the account that owns the Japan EC2 instance.

```sh
open -a Tailscale
tailscale_cli=/Applications/Tailscale.app/Contents/MacOS/Tailscale
"$tailscale_cli" login
```

Complete device approval in the browser. Then list the available exit nodes and copy the Tailscale IP for the Japan EC2 instance.

```sh
"$tailscale_cli" exit-node list
printf 'Japan EC2 Tailscale IP: '
read -r exit_node_ip
"$tailscale_cli" set --exit-node="${exit_node_ip:?Enter the EC2 Tailscale IP}"
```

Check the public IPv4 address and confirm the country code is `loc=JP`.

```sh
curl -4fsS https://www.cloudflare.com/cdn-cgi/trace | rg '^(ip|loc)='
```

Clear the exit node with `"$tailscale_cli" set --exit-node=`. If the EC2 instance is missing from the list, check that it is online and approved as an exit node in the [Tailscale admin console](https://console.tailscale.com/admin/machines).

## Galaxy Tab wireless extended display

Bootstrap installs BetterDisplay and Parsec. It reuses or creates one **Galaxy Tab S8 Ultra** virtual display at 1920 × 1200 HiDPI and 60 Hz. On first connection it places the tablet below the main display where the layout permits. It records and verifies the prior displays' arrangement and modes. It also signs and installs the TabPointer helper for the current user.

1. Open BetterDisplay once, finish its first-run setup, and enable its own launch-at-login option. If needed, rerun `bash ~/.dotfiles/setup-galaxy-tab.sh` after granting the permissions the apps request.
2. Sign in to Parsec on the Mac and tablet. Grant the macOS permissions requested for hosting, confirm the screens available to the tablet, then enable **Hosting**. For login startup, keep an existing Parsec login item or add Parsec under **System Settings → General → Login Items & Extensions** if it is absent.
3. Connect from the tablet and use **Switch Display** to select **Galaxy Tab S8 Ultra**. Keep the host resolution and enable hardware decoding and H.265 in the client where offered. The virtual display runs at 60 Hz. Parsec documents its FPS and host resolution overrides for Windows hosts.

With Parsec closed, the setup script sets the bandwidth limit to 30 Mbps and saves `server_admin_mute=0` so an owner connection keeps Mac speaker audio on. Reopen Parsec to apply the settings. Adjust the tablet's media volume separately if both devices play audio. On shared or custom Parsec installations, set the two options in Advanced Settings. [Parsec advanced settings](https://support.parsec.app/hc/en-us/articles/32381443626516-All-Advanced-Configuration-Options) · [Host audio](https://support.parsec.app/hc/en-us/articles/32361411663124-Host-Is-Being-Muted-On-Connection)

## Restore Raycast after reinstalling macOS

Install Raycast and GitHub CLI if they aren't already installed.

```sh
brew install gh
brew install --cask raycast
```

On a fresh Mac, sign in to GitHub with the account that owns the private backup. Follow the prompts to create or upload an SSH key.

```sh
gh auth login --hostname github.com --git-protocol ssh --web
ssh -T git@github.com
```

When SSH asks you to trust GitHub for the first time, verify its host fingerprint against [GitHub's SSH fingerprints](https://docs.github.com/en/authentication/keeping-your-account-and-data-secure/githubs-ssh-key-fingerprints). Successful authentication prints your account name.

Clone the private `raycast-backup` repository from that account and open the export.

```sh
backup_owner="$(gh api user --jq .login)" &&
restore_dir="$(mktemp -d)" &&
git clone --depth 1 "git@github.com:${backup_owner}/raycast-backup.git" "$restore_dir/backup" &&
open -R "$restore_dir/backup/settings.rayconfig"
```

In Raycast, run **Import Settings & Data**, pick the file revealed in Finder, enter the original export passphrase, and select **Settings, Aliases & Hotkeys**. Verify a known shortcut after import. The passphrase is required to decrypt the export.

### Resume backups on the new Mac

Save new exports from **Export Settings & Data** to `~/Documents/Raycast`. Include **Settings, Aliases & Hotkeys**. The old Mac's daily upload schedule was device-local. Recreate it on the new Mac to push the latest encrypted export as `settings.rayconfig` to the private repository over SSH. Raycast Free requires exporting manually.

For an assistant helping with recovery, verify the GitHub account and SSH access first, then fetch the latest `settings.rayconfig` from the private repository. Have the user enter the Raycast export passphrase in Raycast.

## Develop Raycast extensions

Each extension under `raycast-extensions/` has its own Node version and npm lockfile. To load the example locally:

```sh
cd raycast-extensions/dotfiles-tools
fnm install
npm ci
npm run dev
```

Search for **Open Dotfiles** in Raycast. Run `npm run typecheck` and `npm run build` before committing. Keep personal extensions and credentials in a private checkout.
