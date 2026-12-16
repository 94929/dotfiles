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

Bootstrap installs BetterDisplay and creates or reuses **Galaxy Tab S8 Ultra** at 1920 × 1200 HiDPI and 60 Hz. It preserves the existing displays' modes and arrangement and places a newly connected tablet below the main display where possible.

### Set up PaneHop on a new Mac

1. Finish BetterDisplay's first-run setup and enable its own launch-at-login option. Verify access to the private [PaneHop repository](https://github.com/94929/PaneHop) with your GitHub SSH key. If this is the first SSH connection, use `ssh -T git@github.com` interactively and verify GitHub's host key before accepting it.
2. In **Keychain Access → Certificate Assistant → Create a Certificate**, create one self-signed **Code Signing** certificate named **PaneHop Local Signing** in the login keychain. Use the existing PaneHop identity if one is already configured. The installer records the unique matching fingerprint in `~/Library/Application Support/PaneHop/Signing/identity.sha1` for reuse. Approve Keychain's request for codesign to use the key if prompted. See [PaneHop's signing guide](https://github.com/94929/PaneHop/blob/main/docs/Development.md#고정-서명-설정).
3. Run `bash ~/.dotfiles/setup-galaxy-tab.sh --panehop-only` to retry the PaneHop stage after GitHub or Keychain setup. This stage uses the existing virtual display. If the display has yet to be created, run the script without the flag first. It builds the pinned revision from PaneHop's `main` with upstream's signed build, installs `~/Applications/PaneHop.app`, and adds it to **System Settings → General → Login Items → Open at Login**. Allow System Events automation if prompted. Reruns reuse the existing entry or the previous installer’s LaunchAgent. A separately installed PaneHop with the expected signature keeps its build and preferences and also gets the login check. On first setup it uses the tablet's display UUID and 30 fps.
4. In PaneHop, click **손쉬운 사용 설정 열기** and allow the installed app so it can move windows. On the Mac and tablet, use the same trusted local network. Choose **Mac 창 선택**, then open the displayed address in Chrome on the tablet and enter the six-digit code, or scan the QR code. Compare the eight-digit confirmation code on both devices before approving on the Mac.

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

## Restore Silicon Monitor

Bootstrap builds the pinned private extension with Node 24. After setting up GitHub SSH access and Raycast, retry with `bash ~/.dotfiles/setup-silicon-monitor.sh`. Existing checkouts with local edits or a different revision are preserved. Restore the Raycast hotkeys from your latest settings export or assign Hyper+J to Silicon Monitor and Hyper+K to Silicon Processes in Raycast settings. Check that the previous commands no longer own the keys.

## Develop Raycast extensions

Each extension under `raycast-extensions/` has its own Node version and npm lockfile. To load the example locally:

```sh
cd raycast-extensions/dotfiles-tools
fnm install
npm ci
npm run dev
```

Search for **Open Dotfiles** in Raycast. Run `npm run typecheck` and `npm run build` before committing. Keep personal extensions and credentials in a private checkout.
