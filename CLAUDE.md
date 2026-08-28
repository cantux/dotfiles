# Environment defaults

- Two machines share this repo: macOS (Apple Silicon, Homebrew at `/opt/homebrew`, iTerm2) and CentOS Stream 10 (`el10`, `dnf` with EPEL + CRB, headless over SSH, kitty). Shell is bash on both; multiplexer is tmux.
- This repo: tracked dotfiles copied into `$HOME` by `sync.sh` (see README "What's tracked").
- Branches: `master` holds both OSes behind OS switches — bash `$OS` (`mac`|`linux`, set at the top of `.bashrc`, `sync.sh`, `init.sh`), vim `has('mac')`, tmux `if-shell` on `uname`. `mac` and `centos` are flattened single-OS copies with no switches.
- Flow: merge `master` into `mac`/`centos` to pull updates. Port a change made on `mac`/`centos` to `master` with `git cherry-pick -x`. Never merge `mac` into `master`: its flatten commit would strip the switches.

# Workflow

- After editing any tracked dotfile in this repo, run `./sync.sh` to copy it into `$HOME`. Edits here do not take effect until synced — `sync.sh` does `cp`/`rsync`, not symlinks.
- For live-reloading after sync: `source ~/.bashrc` for shell changes, `tmux source-file ~/.tmux.conf` for tmux, `:source $MYVIMRC` inside vim.
