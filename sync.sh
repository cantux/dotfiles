#!/usr/bin/env bash
# Copy this repo's dotfiles into $HOME.
# Run after pulling, switching branches, or when first installing.
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [[ "${1:-}" == "--dns" ]]; then
  shift
  exec python3 "$REPO/dns/configure.py" "$@"
fi

if [[ "${1:-}" == "--decrypt" ]]; then
  exec "$REPO/openwrt/openwrt.sh" decrypt
fi

items=(
  .bashrc
  .bash_aliases
  .tmux.conf
  .gitconfig
  .vimrc
  .vim
  .clang-format
  CLAUDE.md
  .claude/keybindings.json
  .claude/settings.json
  .claude/CLAUDE.md
  .config/yapf/style
  .config/clangd/config.yaml
  .config/kitty/kitty.conf
  bin/gemini
  bin/sync-openclaw-baseline
  bin/sync-openclaw-workspaces
  .config/systemd/user/openclaw-gateway.service.d/override.conf
  .codex/config.toml
  .config/autostart/easyeffects-service.desktop
  .var/app/com.github.wwmm.easyeffects/data/easyeffects/output
  .var/app/com.github.wwmm.easyeffects/data/easyeffects/autoload/output
)

# Runtime data that lives under synced dirs (e.g. ~/.vim) but is NOT in the
# repo. Never delete these or we'd wipe installed plugins / undo history.
excludes=(
  --exclude 'plugged'      # vim-plug installed plugins (incl. built YCM)
  --exclude 'autoload'     # vim-plug itself (~/.vim/autoload/plug.vim)
  --exclude 'undodir'
  --exclude 'vimundo'
  --exclude '.netrwhist'
)

echo "Syncing dotfiles: $REPO -> $HOME"
for item in "${items[@]}"; do
  src="$REPO/$item"
  dst="$HOME/$item"
  if [[ ! -e "$src" ]]; then
    echo "  skip   $item (not in repo)"
    continue
  fi
  if [[ -d "$src" ]]; then
    mkdir -p "$dst"
    rsync -a --delete "${excludes[@]}" "$src/" "$dst/"
  else
    mkdir -p "$(dirname "$dst")"
    cp "$src" "$dst"
  fi
  echo "  synced $item"
done

claude_md_copies=(
  .codex/AGENTS.md
  .gemini/config/rules/GEMINI.md
)
for copy in "${claude_md_copies[@]}"; do
  dst="$HOME/$copy"
  mkdir -p "$(dirname "$dst")"
  cp "$REPO/.claude/CLAUDE.md" "$dst"
  echo "  synced $copy (copy of .claude/CLAUDE.md)"
done

cp "$REPO/CLAUDE.md" "$HOME/AGENTS.md"
echo "  synced AGENTS.md (copy of CLAUDE.md)"

if [[ -d "$HOME/.openclaw" ]]; then
  "$REPO/bin/sync-openclaw-workspaces"
  "$REPO/bin/sync-openclaw-baseline"
  if [[ -f "$HOME/.config/systemd/user/openclaw-gateway.service" ]]; then
    systemctl --user disable openclaw-gateway.service
    echo "  disabled autostart of openclaw-gateway.service (on demand: openclaw/NOTES.md)"
  fi
fi
echo "Done. Open a new shell or 'source ~/.bashrc' to pick up changes."
