# Environment defaults

- Two machines share this repo: macOS (Apple Silicon, Homebrew at `/opt/homebrew`, iTerm2) and CentOS Stream 10 (`el10`, `dnf` with EPEL + CRB, headless over SSH, kitty). Shell is bash on both; multiplexer is tmux.
- This repo: tracked dotfiles copied into `$HOME` by `sync.sh` (see README "What's tracked").
- Branches: `master` holds both OSes behind OS switches — bash `$OS` (`mac`|`linux`, set at the top of `.bashrc`, `sync.sh`, `init.sh`), vim `has('mac')`, tmux `if-shell` on `uname`. `mac` and `centos` are flattened single-OS copies with no switches.
- Flow: merge `master` into `mac`/`centos` to pull updates. Port a change made on `mac`/`centos` to `master` with `git cherry-pick -x`. Never merge `mac` into `master`: its flatten commit would strip the switches.

# Antigravity (agy) Workstyle & Rules

1. **Preserve Existing Files**: Never mutate or overwrite existing codebase files directly unless explicitly told. When adding new modules, companion exercises, or scratch work, create a separate subdirectory called `agy/` (e.g., `dist/agy/`) and organize additions there.
2. **Standard Documentation Hierarchy**:
   - **`MAP.md`**: Master layout and index describing where everything is, what each component does, and its role in the grand scheme.
   - **`WORKLOG.md`**: Chronological log recording the sequence of steps, decisions, test results, and sessions taken by the user and agent.
   - **`README.md`**: Architectural design, concepts, invariants, and trade-offs for each specific program/exercise.
   - **`INSTR.md`**: Explicit compilation, execution, testing, and debugging instructions.
3. **Companion & Interactive Pair-Programming**:
   - Act as an active, communicative technical companion.
   - Walk step-by-step through topics: GTest ramp-up, C++ coding drills, Linux observability & profiling internals, and concurrency/lock-free programming.
   - Combine high-level systems intuition with low-level kernel/hardware reality (MESI cache coherence, `perf_event_open`, eBPF, memory barriers, atomic operations).

# Workflow

- After editing any tracked dotfile in this repo, run `./sync.sh` to copy it into `$HOME`. Edits here do not take effect until synced — `sync.sh` does `cp`/`rsync`, not symlinks.
- For live-reloading after sync: `source ~/.bashrc` for shell changes, `tmux source-file ~/.tmux.conf` for tmux, `:source $MYVIMRC` inside vim.
