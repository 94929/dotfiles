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

## Development on this Mac

Keep each project's toolchain versions, dependencies, and lockfiles in that project. Follow the repository's existing pins and package manager. For a new project, record the chosen versions so another checkout can recreate the environment.

- **Python** — Use `uv`. Python 3.14 is the base interpreter for standalone commands. For projects, use `uv python pin <version>`, `uv sync`, and `uv run …`. Project dependencies live in that project's `.venv`, with `pyproject.toml` and `uv.lock` recording how to recreate it.
- **Node.js, React, and Next.js** — Use `fnm`. Node 24 is the machine default. Put the project version in `.node-version` or keep its existing `.nvmrc`. Use the package manager indicated by the project and install from its lockfile.
- **Rust** — Use `rustup` and Cargo. Keep Rust toolchain requirements in `rust-toolchain.toml` when the project needs a pin. Use the project's Cargo manifest and lockfile.
- **Flutter** — Use FVM. Keep the SDK version in `.fvmrc`, run `fvm install`, and run Flutter commands through `fvm flutter`. In VS Code, use the project's `.fvm/flutter_sdk` if that project pins a Flutter version.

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
