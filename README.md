# dotfiles (macOS + CentOS Stream 10)

My setup on two machines: shell, tmux, git, and a vim IDE (YCM + clangd,
formatters, linters, sanitizers). Tracked files are **copied** into `$HOME` by
`sync.sh` — not symlinked.

Branches: `master` holds both OSes behind OS switches (see below). `mac` is
`master` flattened to macOS, with no switches. `centos` is the CentOS branch;
it merges into `master`. Branch `centos_xps_9700` derives from `centos` and
adds the configuration specific to the Dell XPS 17 9700.

Any file that repo's `sync.sh` tracks (check its `items` list for the exact
set — currently things like `.bashrc`, `.tmux.conf`, `.vimrc`, `.gitconfig`,
`.config/kitty/kitty.conf`, `.claude/keybindings.json`, `.claude/settings.json`)
must be edited there first, then applied with `./sync.sh` — never edited
directly under `$HOME`. A direct edit under `$HOME` will be silently
overwritten the next time `sync.sh` runs (it does `rsync --delete`, not a merge).

`sync.sh` also fans the agent prompt out from one source: `.claude/CLAUDE.md`
becomes `~/.claude/CLAUDE.md` (`claude`), `~/.codex/AGENTS.md` (`codex`) and
`~/.gemini/config/rules/GEMINI.md` (`agy`), and this file becomes `~/CLAUDE.md`
plus `~/AGENTS.md`. Those generated copies get overwritten too — edit the repo.

See `~/Projects/dotfiles/README.md` for the full workflow (reload commands,
etc).

# Where programs live (CentOS)

- Prefer a package over a download. Check `rpm -qf <path>`, then
  `dnf provides '*/bin/<name>'` across BaseOS, AppStream, CRB, EPEL and the
  configured vendor repositories (pkgs.k8s.io, Docker CE), then
  `snap find <name>`. Download only when no package exists (kind) or when a
  project pins a version no package provides.
- `~/Downloads` receives the download itself: tarball, AppImage, installer
  script, archive.
- `~/Applications` receives what a download unpacks or installs into: the
  extracted directory, the standalone binary, the integrated AppImage. Give
  installers that accept a target directory `~/Applications`. AppImageLauncher
  already integrates into it and its daemon watches it; non-AppImage files
  there are ignored.
- `~/.local/bin` is on PATH (`.bashrc`). Self-installing tools (pipx, claude,
  codex, agy) put themselves there; leave them. Expose a program from
  `~/Applications` with a symlink: `ln -s ~/Applications/foo/foo
  ~/.local/bin/foo`. Keep `~/Applications` off PATH.
- Manager-owned installs stay where their manager put them: dnf (`/usr`),
  rustup (`~/.cargo/bin`), npm (`~/.npm-global/bin`).

## Quick start

Fresh machine — install everything and lay down the config (CentOS needs `sudo`):

```
./init.sh        # OS packages + pipx tools, then sync.sh + vim/tmux plugins
```

Already set up — after editing any file in this repo:

```
./sync.sh        # copy tracked files into $HOME
```

Reload without a new shell: `source ~/.bashrc` · `tmux source-file ~/.tmux.conf` ·
`:source $MYVIMRC` in vim.

> **Cardinal rule:** edit the copy in this repo, then `./sync.sh`. Never edit the
> `$HOME` copy directly — the next sync overwrites it. `sync.sh` does `cp`/`rsync`,
> not symlinks.

## OS switch (master only)

Each tool checks the OS itself, so nothing depends on an exported variable:

- bash: `OS=mac|linux` from `uname -s`, set at the top of `.bashrc` (used there
  and in `.bash_aliases`), `sync.sh` and `init.sh`.
- vim: `has('mac')`.
- tmux: `if-shell 'test "$(uname -s)" = Darwin'`.

What differs: ls colors, bash-completion path + Homebrew shellenv, `clang-tidy` /
`scan-build` aliases, `memcheck` (`leaks` vs valgrind), the ctags path, the
yank→clipboard path, `init.sh` packages, and `kitty.conf` (linux only).

Flow: merge `master` into `mac`/`centos` to pull updates. Port a change made on
`mac`/`centos` to `master` with `git cherry-pick -x`. Never merge `mac` into
`master`: its flatten commit would strip the switches.

### Ctrl+Enter to submit (terminal + tmux)

Keybindings are `enter`→newline, `ctrl+enter`→submit (`.claude/keybindings.json`).
For Ctrl+Enter to reach Claude as a *distinct* key, two pieces are needed:

1. **A terminal that emits a distinct Ctrl+Enter.** Both send the CSI-u sequence
   `ESC[13;5u` (Shift+Enter: `ESC[13;2u`) instead of a bare `\r`, so it's
   deterministic, not reliant on flaky protocol negotiation.
   - mac: iTerm2 key map. `iterm2/keymap-divergence.plist` holds only our two
     Ctrl/Shift+Enter entries — the divergence from iTerm2's defaults, not the
     whole plist (there is no default-prefs file to diff against).
     `iterm2/apply-keymap.sh` merges them into the live prefs, idempotently.
     **Quit iTerm2 first** (run it from Terminal.app): iTerm2 rewrites prefs on
     quit, so the script skips while it's running. To change a binding: edit
     the plist, quit iTerm2, run the script.
   - linux: `kitty` via `.config/kitty/kitty.conf` (gnome-terminal can't; it
     sends Ctrl+Enter as plain Enter).
2. **tmux ≥ 3.4 to relay it.** `.tmux.conf` sets `extended-keys-format csi-u`,
   guarded so it's a no-op on el10's packaged 3.3a. Homebrew tmux is new enough;
   on CentOS build one:
   ```
   ./install_tmux.sh        # builds tmux >= 3.4 into /usr/local (needs sudo)
   tmux kill-server         # then start a fresh tmux
   ```

> Prefer **Ctrl+J**? It's a single byte (LF) that submits reliably in *any* terminal
> with no setup. Bind `ctrl+j`→`chat:submit` and you need neither the key map nor
> the newer tmux for submitting.

### Session persistence (tmux-resurrect)

Sessions, window splits, working directories, and pane history can be persisted
across machine reboots via `tmux-resurrect` (TPM; `.tmux.conf` auto-installs it):
- **Save session**: `Ctrl+b` + `Ctrl+s` (saves to `~/.local/share/tmux/resurrect/`)
- **Restore session**: `Ctrl+b` + `Ctrl+r`

## What's tracked

`sync.sh` copies: `.bashrc`, `.bash_aliases`, `.tmux.conf`, `.gitconfig`,
`.vimrc`, `.vim/`, `.clang-format`, `.claude/keybindings.json`, `.claude/settings.json`, `.claude/CLAUDE.md`,
`.config/yapf/style`, `.config/clangd/config.yaml`, and `CLAUDE.md`; on linux
also `.config/kitty/kitty.conf`.

`sync.sh` also deploys renamed copies so Claude, Codex, and Antigravity read
the same instructions at both layers:

- Global prompt, from `.claude/CLAUDE.md`: `~/.claude/CLAUDE.md` (Claude),
  `~/.codex/AGENTS.md` (Codex), `~/.gemini/config/rules/GEMINI.md` (Antigravity).
- `$HOME`-level note, from `CLAUDE.md`: `~/CLAUDE.md` (Claude),
  `~/AGENTS.md` (Codex and Antigravity).

It **excludes** `.vim/plugged`, `autoload`, `undodir`, `vimundo`, `.netrwhist`,
`.DS_Store` so a sync never wipes installed plugins, vim-plug, or undo history.

When `~/.openclaw` exists, `sync.sh` also runs `bin/sync-openclaw-workspaces`,
which writes the tracked `SOUL.md` and `IDENTITY.md` of every agent into
`~/.openclaw/workspaces/`, and `bin/sync-openclaw-baseline`, which embeds
`.claude/CLAUDE.md` into every workspace `AGENTS.md`. It then disables the
autostart of `openclaw-gateway.service`, which runs on demand. Details, the
import direction and the restore procedure: `openclaw/NOTES.md`.

## Packages

pipx tools on both: `yapf` (Python formatter), `cpplint` (Google C++ linter).

### macOS (Homebrew)

`init.sh` installs the Homebrew leaves (formulae installed on request, not
deps). Regenerate the formula list any time with:

```
brew leaves --installed-on-request
```

Casks: `iterm2` (terminal). `init.sh` installs it and applies our key map.

### CentOS (dnf)

`init.sh` enables **EPEL + CRB**, installs the `"Development Tools"` group
(gcc/g++/make/autoconf/git), then a single `dnf install` of the package set
below. rust-analyzer isn't packaged, so it's installed via **rustup**.

| tool | dnf package | repo |
|---|---|---|
| bash-completion | `bash-completion` | baseos |
| borgbackup | `borgbackup` | EPEL |
| clang / clang-format / clang-tidy / clangd | `clang clang-tools-extra` | appstream |
| scan-build | `clang-analyzer` | appstream |
| cmake | `cmake` | appstream |
| cppcheck | `cppcheck` | EPEL |
| cscope | `cscope` | appstream |
| ctags (Universal Ctags 6.x) | `ctags` | EPEL |
| googletest | `gtest-devel` | EPEL |
| kitty (terminal — distinct Ctrl+Enter) | `kitty` | EPEL |
| llvm | `llvm` | appstream |
| node + npm | `nodejs nodejs-npm` | appstream |
| poppler | `poppler-utils` | appstream |
| python 3.12 | `python3 python3-devel python3-pip` | baseos/appstream |
| pipx | `pipx` | EPEL |
| qemu | `qemu-kvm qemu-img` | appstream |
| rclone | `rclone` | EPEL |
| tmux | `tmux` | baseos |
| valgrind | `valgrind` | appstream |
| vim (`+python3`) | `vim-enhanced` | appstream |
| rust-analyzer | via `rustup component add rust-analyzer` | rustup |

`init.sh` also installs `curl` and `rsync` (baseos, usually already present):
`curl` bootstraps rustup, `rsync` powers `sync.sh`.

## Where programs live (CentOS)

- Package first: `dnf provides '*/bin/<name>'` (BaseOS, AppStream, CRB, EPEL,
  vendor repos), then `snap find <name>`. Download only when no package
  exists or a project pins a version no package provides.
- `~/Downloads`: the download itself (tarball, AppImage, installer script).
- `~/Applications`: what it unpacks or installs into (extracted directory,
  standalone binary, integrated AppImage). Installers that take a target
  directory get `~/Applications`. AppImageLauncher integrates into it and its
  daemon watches it, ignoring non-AppImage files. `init.sh` creates it.
- `~/.local/bin`: on PATH via `.bashrc`. Self-installing tools (pipx, claude,
  codex, agy) land here and stay. Programs in `~/Applications` get a symlink
  here (`ln -s ~/Applications/foo/foo ~/.local/bin/foo`); `~/Applications`
  itself stays off PATH.
- Manager-owned installs stay put: dnf (`/usr`), rustup (`~/.cargo/bin`),
  npm (`~/.npm-global/bin`).
- Example, calibre: save the installer to `~/Downloads`, then
  `TMPDIR=~/Downloads sh ~/Downloads/linux-installer.sh install_dir=~/Applications bin_dir=~/.local/bin share_dir=~/.local/share`.
  Tarball cache under `~/Downloads/calibre-installer-cache`, program in
  `~/Applications/calibre`, symlinks in `~/.local/bin`, desktop entries in
  `~/.local/share`.

## vim

A single IDE around YCM. YCM **is** the LSP client — don't add a second one
(coc/vim-lsp); feed servers into YCM instead.

### Format — `,F`

vim-codefmt (Google maktaba/codefmt/glaive). `,F` = `:FormatCode` (whole file),
visual `,F` = `:FormatLines`.

- **C/C++** → clang-format, Google style (2-space), from `~/.clang-format` (synced; one source for vim, CLI, clangd, agents).
- **Python** → yapf, 2-space to match (config: `~/.config/yapf/style`).

### Lint / static analysis

- **clang-tidy** runs inside **clangd** (`g:ycm_clangd_args = ['--clang-tidy']`);
  checks + `-std=c++20` live in `~/.config/clangd/config.yaml`. Shows inline.
- **ALE** adds what clangd doesn't: **cpplint** + **cppcheck** (signs only; it
  leaves the location list to YCM). Jump ALE results with `]a` / `[a`.

### Sanitizers / leaks (shell helpers in `.bash_aliases`)

ASan/UBSan/TSan work on both OSes; MSan does not (unsupported on mac; no
instrumented libc++ on el10).

- `asan foo.cpp` / `tsan foo.cpp` — build with the sanitizer and run `./a.out`.
- `memcheck ./a.out` — mac: Apple's `leaks` (no LeakSanitizer on mac); linux:
  **valgrind** (also catches uninitialized reads).
- `clang-tidy` / `scan-build` — mac: aliases to keg-only Homebrew llvm; linux: on
  PATH from dnf `clang-tools-extra` / `clang-analyzer`.

### Navigation

- **YCM** (semantic): `,g` GoTo · `,r` references · `,def` / `,dec` def/decl ·
  `,i` impl · `,t` type · `,o` outline · `,D` doc · `,h` hover · `,R` rename ·
  `,fx` fixit · `,ca` / `,ce` callers/callees. Diagnostics: `,dd`, jump `]d`/`[d`.
- **cscope + ctags** (for external trees like glibc/kernel): `,fg` global def ·
  `,fs` symbol · `,fc` callers · `,fd` callees. `<C-]>` jump, `<C-t>` back, `g]`
  list. Build an index from a project root: `ctags -R .` (writes `./tags`).
- `,mk` reads the C++ Makefile skeleton (`~/.vim/templates/Makefile`); `,ut` the
  Google Test skeleton (`~/.vim/templates/gtest.cpp`).
- F5 toggles the Tagbar outline.

### Editor tweaks

- Indent 2 spaces (`expandtab`, `tabstop`/`shiftwidth`/`softtabstop=2`).
- Tabs→spaces on save (`retab` on `BufWritePre`; skips `make`/`go`).
- SGR mouse on so the wheel scrolls inside tmux.
- Arrow keys wrap across line ends (`whichwrap`); `h`/`l` stay line-bounded.
- linux: plain yanks mirror to the system clipboard via OSC52 (vim-oscyank),
  which works over SSH; tmux forwards it (`set-clipboard on`).

## Appendix: vim / YCM build on a fresh box

vim-plug clones plugins but does **not** fetch YCM's submodules or compile
`ycm_core`. The `.vimrc` YCM line carries a build hook so `:PlugInstall` /
`:PlugUpdate` compiles it (needs cmake, clang, python3 headers). It also pins
the `master` branch: without it vim-plug clones GitHub's default branch, which
is the frozen `legacy-vim`.

```vim
Plug 'ycm-core/YouCompleteMe', { 'branch': 'master', 'do': './install.py --clangd-completer' }
```

One-time manual build (do it with no vim open on the YCM repo):

```
cd ~/.vim/plugged/YouCompleteMe
git submodule update --init --recursive
python3 install.py --clangd-completer      # clangd = C/C++, bundled jedi = Python
```

Extra language servers go **through** YCM via `g:ycm_language_server`
(e.g. `rust-analyzer`, `typescript-language-server`).

- **mac:** system vim (`/usr/bin/vim`) is built `-python3`, so YCM can't load
  there. `brew install vim` gives a `+python3/dyn` build, and `/opt/homebrew/bin`
  is ahead of `/usr/bin` on PATH, so it shadows the system vim. Apple's
  `/usr/bin/ctags` is a stub — `brew install universal-ctags` lands a real one at
  `/opt/homebrew/bin/ctags`.
- **CentOS:** `dnf install vim-enhanced` gives a `+python3` build. EPEL's `ctags`
  (`/usr/bin/ctags`) is Universal Ctags 6.x.

Check either with `vim --version | grep python3`.
