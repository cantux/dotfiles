# dotfiles (CentOS Stream 10)

My CentOS setup: shell, tmux, git, and a vim IDE (YCM + clangd, formatters,
linters, sanitizers). Branch `centos` is the CentOS port of the `mac` branch.
Branch `centos_xps_9700` derives from `centos` and adds the configuration
specific to the Dell XPS 17 9700.
Tracked files are **copied** into `$HOME` by `sync.sh` — not symlinked.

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

# Where programs live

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

Fresh machine — install everything and lay down the config (needs `sudo`):

```
./init.sh        # dnf packages (EPEL + CRB) + rustup + pipx tools, then sync.sh + vim plugins
```

Already set up — after editing any file in this repo:

```
./sync.sh        # copy tracked files into $HOME
```

Restore encrypted files, currently the OpenWrt router backups, from the repo into their local places. The passphrase comes from a TPM-sealed copy of a GNOME keyring entry, so this also works over SSH; see `openwrt/INSTR.md` §4:

```
sudo ./sync.sh --decrypt   # also works without sudo
```

Reload without a new shell: `source ~/.bashrc` · `tmux source-file ~/.tmux.conf` ·
`:source $MYVIMRC` in vim.

> **Cardinal rule:** edit the copy in this repo, then `./sync.sh`. Never edit the
> `$HOME` copy directly — the next sync overwrites it. `sync.sh` does `cp`/`rsync`,
> not symlinks.

### Ctrl+Enter to submit (terminal + tmux)

Keybindings are `enter`→newline, `ctrl+enter`→submit (`.claude/keybindings.json`,
identical to mac). For Ctrl+Enter to reach Claude as a *distinct* key, two pieces
are needed:

1. **A terminal that emits a distinct Ctrl+Enter — use `kitty`.** gnome-terminal
   can't (it sends Ctrl+Enter as plain Enter). `.config/kitty/kitty.conf` maps
   Ctrl+Enter to the CSI-u sequence `ESC[13;5u` — the same bytes iTerm2 sent on the
   mac branch — so it's deterministic, not reliant on flaky protocol negotiation.
2. **tmux ≥ 3.4 to relay it.** CentOS Stream 10 only packages tmux 3.3a, so build a
   newer one:
   ```
   ./install_tmux.sh        # builds tmux >= 3.4 into /usr/local (needs sudo)
   tmux kill-server         # then start a fresh tmux
   ```
   `.tmux.conf` carries `extended-keys-format csi-u` (guarded — a no-op on 3.3a).

> Prefer **Ctrl+J**? It's a single byte (LF) that submits reliably in *any* terminal
> with no setup. Bind `ctrl+j`→`chat:submit` and you need neither kitty nor the
> newer tmux for submitting. Ctrl+Enter (via kitty) is purely to match mac muscle memory.

### Session persistence (tmux-resurrect)

Sessions, window splits, working directories, and pane history can be persisted across machine reboots via `tmux-resurrect`:
- **Save session**: `Ctrl+b` + `Ctrl+s` (saves to `~/.local/share/tmux/resurrect/`)
- **Restore session**: `Ctrl+b` + `Ctrl+r`

## Dell XPS 17 9700: `~/windows_partition`

Branch `centos_xps_9700` binds `linux_share` on the dual-boot Windows volume
to `~/windows_partition`, space for large files beyond `/home`. Install once
with `./windows_partition/install.sh` (needs `sudo`); see
`windows_partition/README.md`.

## Dell XPS 17 9700: io_uring

Branch `centos_xps_9700` permits `io_uring_setup(2)` to group `ctuk`
(gid 1000); the CentOS Stream 10 kernel denies it to every process by
default. Install once with `./io_uring/install.sh` (needs `sudo`); see
`io_uring/README.md`.

## Dell XPS 17 9700: OpenWrt One router

Branch `centos_xps_9700` keeps the notes, public host key and helper for the
OpenWrt One router cabled to the Dell dock's RJ45 port. Connect with
`./openwrt/openwrt.sh up`, then `./openwrt/openwrt.sh ssh`; see
`openwrt/README.md`.

## Dell XPS 17 9700: MikroTik L009 router

Branch `centos_xps_9700` keeps the plan and notes for the MikroTik
L009UiGS-2HaxD-IN, cabled to the USB Ethernet adapter `enp115s0u2u1u3`.
Reinstall it with `./mikrotik/mikrotik.sh fetch`, then
`./mikrotik/mikrotik.sh netinstall`; see `mikrotik/README.md`.

## Dell XPS 17 9700: tray icons (AppIndicator)

Branch `centos_xps_9700` installs the GNOME Shell extension "AppIndicator and
KStatusNotifierItem Support" from EPEL, so that status icons, Steam's among
them, appear in the top bar; GNOME Shell 49 shows none without it. Install once
with `./appindicator/install.sh` (needs `sudo`), then log out and in; see
`appindicator/README.md`.

## Heroic Games Launcher

Runs as the Flathub Flatpak `com.heroicgameslauncher.hgl` in user scope;
CentOS Stream 10 has no 32-bit packages, which the AppImage needs from the
host for 32-bit games. See `heroic/README.md`.

## What's tracked

`sync.sh` copies: `.bashrc`, `.bash_aliases`, `.tmux.conf`, `.gitconfig`,
`.vimrc`, `.vim/`, `.clang-format`, `.claude/keybindings.json`, `.claude/settings.json`, `.claude/CLAUDE.md`,
`.config/yapf/style`, `.config/clangd/config.yaml`, `.config/kitty/kitty.conf`,
and `CLAUDE.md`.

`sync.sh` also deploys renamed copies so Claude, Codex, and Antigravity read
the same instructions at both layers:

- Global prompt, from `.claude/CLAUDE.md`: `~/.claude/CLAUDE.md` (Claude),
  `~/.codex/AGENTS.md` (Codex), `~/.gemini/config/rules/GEMINI.md` (Antigravity).
- `$HOME`-level note, from `CLAUDE.md`: `~/CLAUDE.md` (Claude),
  `~/AGENTS.md` (Codex and Antigravity).

It **excludes** `.vim/plugged`, `undodir`, `vimundo`, `.netrwhist` so a sync
never wipes installed plugins or undo history.

When `~/.openclaw` exists, `sync.sh` also runs `bin/sync-openclaw-workspaces`,
which writes the tracked `SOUL.md` and `IDENTITY.md` of every agent into
`~/.openclaw/workspaces/`, and `bin/sync-openclaw-baseline`, which embeds
`.claude/CLAUDE.md` into every workspace `AGENTS.md`. It then disables the
autostart of `openclaw-gateway.service`, which runs on demand. Details, the
import direction and the restore procedure: `openclaw/NOTES.md`.

## Packages

`init.sh` enables **EPEL + CRB**, installs the `"Development Tools"` group
(gcc/g++/make/autoconf/git), then a single `dnf install` of the package set
below, plus the pipx CLI tools. rust-analyzer isn't packaged, so it's installed
via **rustup**.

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
| natpmpc (NAT-PMP client for VPN port forwarding) | `libnatpmp` | EPEL |
| llvm | `llvm` | appstream |
| OpenVPN for NetworkManager and GNOME Settings | `NetworkManager-openvpn-gnome` | EPEL |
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

pipx tools: `yapf` (Python formatter), `cpplint` (Google C++ linter).

## Where programs live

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

ASan/UBSan/TSan work out of the box.

- `asan foo.cpp` / `tsan foo.cpp` — build with the sanitizer and run `./a.out`.
- `memcheck ./a.out` — leak/error check via **valgrind**. (Use this for
  uninitialized-read bugs: MSan is omitted because el10 ships no instrumented
  libc++, so it false-positives in the standard library.)
- `clang-tidy` / `scan-build` — from dnf `clang-tools-extra` / `clang-analyzer` (on PATH).

### Navigation

- **YCM** (semantic): `,g` GoTo · `,r` references · `,def` / `,dec` def/decl ·
  `,i` impl · `,t` type · `,o` outline · `,D` doc · `,h` hover · `,R` rename ·
  `,fx` fixit · `,ca` / `,ce` callers/callees. Diagnostics: `,dd`, jump `]d`/`[d`.
- **cscope + ctags** (for external trees like glibc/kernel): `,fg` global def ·
  `,fs` symbol · `,fc` callers · `,fd` callees. `<C-]>` jump, `<C-t>` back, `g]`
  list. Build an index from a project root: `ctags -R .` (writes `./tags`).
- `,mk` reads the C++ Makefile skeleton (`~/.vim/templates/Makefile`).
- F5 toggles the Tagbar outline.

### Editor tweaks

- Indent 2 spaces (`expandtab`, `tabstop`/`shiftwidth`/`softtabstop=2`).
- Tabs→spaces on save (`retab` on `BufWritePre`; skips `make`/`go`).
- SGR mouse on so the wheel scrolls inside tmux.

## Appendix: vim / YCM build on a fresh CentOS box

`dnf install vim-enhanced` gives a `+python3` build, so YCM can load. Check with
`vim --version | grep python3`.

vim-plug clones plugins but does **not** fetch YCM's submodules or compile
`ycm_core`. The `.vimrc` YCM line carries a build hook so `:PlugInstall` /
`:PlugUpdate` compiles it (needs `cmake`, `clang`, `python3-devel`):

```vim
Plug 'ycm-core/YouCompleteMe', { 'do': './install.py --clangd-completer' }
```

One-time manual build (do it with no vim open on the YCM repo):

```
cd ~/.vim/plugged/YouCompleteMe
git submodule update --init --recursive
python3 install.py --clangd-completer      # clangd = C/C++, bundled jedi = Python
```

Extra language servers go **through** YCM via `g:ycm_language_server`
(e.g. `rust-analyzer`, `typescript-language-server`).

EPEL's `ctags` (`/usr/bin/ctags`) is Universal Ctags 6.x — the real one Tagbar
and easytags expect (`.vimrc` points both at `/usr/bin/ctags`).
