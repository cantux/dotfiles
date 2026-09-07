#!/usr/bin/env bash
# Bootstrap a fresh Mac to today's package set, then sync dotfiles.
# Idempotent: safe to re-run. Order is: Homebrew -> formulae -> casks ->
# iTerm2 key map -> power -> pipx tools -> dotfiles + vim plugins -> tmux plugins.
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# --- Homebrew ---------------------------------------------------------------
if ! command -v brew >/dev/null 2>&1; then
  echo "Installing Homebrew..."
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
fi
eval "$(/opt/homebrew/bin/brew shellenv)"
brew update

# --- Formulae ---------------------------------------------------------------
# Regenerate the list with:  brew leaves --installed-on-request
# (these are the packages installed on request, not pulled in as deps).
brew install \
  bash-completion@2 \
  borgbackup \
  clang-format \
  cmake \
  cppcheck \
  cscope \
  llvm \
  make \
  node \
  pipx \
  poppler \
  python@3.13 \
  qemu \
  rclone \
  rust-analyzer \
  tmux \
  universal-ctags \
  vim

# --- Casks ------------------------------------------------------------------
brew install --cask iterm2

# --- iTerm2 key map ---------------------------------------------------------
# Ctrl+Enter / Shift+Enter -> distinct escape sequences (for Claude Code).
# Safe here: iTerm2 was just installed and isn't running yet.
"$REPO/iterm2/apply-keymap.sh"

# --- Power (on AC) ----------------------------------------------------------
# Never sleep while plugged in; display off after 15 min.
sudo pmset -c sleep 0
sudo pmset -c displaysleep 15

# --- pipx CLI tools ---------------------------------------------------------
pipx ensurepath
pipx install yapf
pipx install cpplint

# --- Dotfiles + vim plugins -------------------------------------------------
"$REPO/sync.sh"
# vim-plug bootstraps itself on first launch; install plugins headless.
vim -es -u "$HOME/.vimrc" -c 'PlugInstall --sync' -c 'qa!' </dev/null || true

# --- TPM & tmux plugins -----------------------------------------------------
if [ ! -d "$HOME/.tmux/plugins/tpm" ]; then
  git clone https://github.com/tmux-plugins/tpm "$HOME/.tmux/plugins/tpm"
fi
tmux start-server \; source-file "$HOME/.tmux.conf" 2>/dev/null || true
"$HOME/.tmux/plugins/tpm/bin/install_plugins" || true

echo "Done. Open a new shell (or 'source ~/.bashrc') to pick up PATH changes."
