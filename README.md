# dotfiles

My personal macOS dotfiles, managed with [GNU Stow](https://www.gnu.org/software/stow/).
Each top-level directory is a stow package whose contents mirror `$HOME`.

## What's here

| Package       | What it configures                                                      |
| ------------- | ----------------------------------------------------------------------- |
| `atuin`       | [Atuin](https://atuin.sh) shell history                                 |
| `ccstatusline` | [ccstatusline](https://github.com/sirmalloc/ccstatusline) for Claude Code |
| `claude`      | [Claude Code](https://claude.com/claude-code) theme (OMTheme)           |
| `direnv`      | [direnv](https://direnv.net)                                            |
| `dotfiles-update` | LaunchAgent that pulls this repo hourly and re-stows every package  |
| [`ethernet-failover`](ethernet-failover/README.md) | Opt-in LaunchAgent that switches to Wi-Fi when Ethernet has link but no traffic |
| `ghostty`     | [Ghostty](https://ghostty.org) terminal, plus the OMTheme color scheme  |
| `git`         | Git config and global ignore                                            |
| `herdr`       | herdr                                                                   |
| `homebrew`    | `~/.Brewfile` of formulae, casks, and taps                              |
| `hunk`        | hunk                                                                    |
| `keychain`    | `op-keychain-sync` script that copies chosen 1Password fields to the keychain |
| `nvim`        | Neovim config (lazy.nvim) and a custom OMTheme colorscheme              |
| `oh-my-posh`  | [Oh My Posh](https://ohmyposh.dev) prompt                               |
| `openlogi`    | OpenLogi settings for the MX Master 3 (button bindings, scrolling)      |
| [`paperless`](paperless/README.md) | LaunchAgent that uploads `~/Inbox` to Paperless, then trashes the files |
| `rex`         | Rex terminal key bindings (`init.lua`)                                  |
| `spaceman`    | Spaceman tiling window manager settings (window rules, max width)        |
| `timemachine` | `tm-exclude` script that applies Time Machine exclusions for caches     |
| `zsh`         | `.zshrc`                                                                |

OMTheme is my own color scheme, shared across Ghostty, Neovim, and Claude Code.

## How it's wired up

- **Homebrew:** the Brewfile is maintained with `brew bundle dump --global`.
  `.zshrc` sets `HOMEBREW_BUNDLE_FILE_GLOBAL` so `--global` resolves to
  `~/.Brewfile` (otherwise `~/.homebrew`, Claude Code's trust store, would
  redirect the lookup).
- **Auto-update:** a LaunchAgent runs `~/.local/bin/dotfiles-update` hourly
  and at login. It fast-forwards this repo (skipping a dirty tree), re-stows
  every package, and posts a notification when it updates or starts failing.
  The log is `~/Library/Logs/dotfiles-update.log`. On a new Mac, stow the
  package and then load it once:

  ```sh
  launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/net.wetzler.dotfiles-update.plist
  ```
