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
