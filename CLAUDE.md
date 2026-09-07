# Environment defaults

- OS: macOS (Apple Silicon, Homebrew at `/opt/homebrew`)
- Shell: Homebrew bash (`/opt/homebrew/bin/bash`), set as the login shell
- Terminal: iTerm2
- Multiplexer: tmux (sessions)
- This repo: tracked dotfiles copied into `$HOME` by `sync.sh` (see README "What's tracked")
- Working branch: `mac` — flattened mac-only copy of `master`, which holds both OSes (mac + centos) behind OS switches. No switches here.
- Flow: pull updates with `git merge master`; port a change made here to `master` with `git cherry-pick -x`. Never merge `mac` into `master`.

# Workflow

- After editing any tracked dotfile in this repo, run `./sync.sh` to copy it into `$HOME`. Edits here do not take effect until synced — `sync.sh` does `cp`/`rsync`, not symlinks.
- For live-reloading after sync: `source ~/.bashrc` for shell changes, `tmux source-file ~/.tmux.conf` for tmux, `:source $MYVIMRC` inside vim.
