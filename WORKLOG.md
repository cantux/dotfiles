# WORKLOG

Chronological record of changes to this repo, with the evidence behind them.

## 2026-09-18 — vim: 90+ s to open a large generated header

### Symptom

Opening `vmlinux.h` (bpftool-generated BTF header) took ~1 minute. Switching
away to another buffer and back cost the same again.

### Measurement setup

Test file generated on this box:

```
bpftool btf dump file /sys/kernel/btf/vmlinux format c > vmlinux.h   # 3.0 MB, 143355 lines
```

Method: run vim under `tmux new-session -d`, sample `utime+stime` from
`/proc/<pid>/stat` once per second, and count the interval where vim burns CPU.
External tools (`ctags`, `cpplint`) were replaced by logging shims to count
invocations. Variant vimrcs isolated one plugin at a time.

### Results

Reading the file is not the problem: `vim -u NONE` opens the 30 MB stress copy
in 0.11 s. `syntax on` adds nothing measurable; `undofile` adds 0.12 s.

| config (3 MB vmlinux.h)        | open   | switch back |
|--------------------------------|--------|-------------|
| full vimrc                     | 102 s  | 20 s        |
| Tagbar auto-open removed       | 0.26 s | 0 s         |
| ALE disabled, Tagbar kept      | 86 s   | —           |
| both removed                   | 0.23 s | 0 s         |

`:profile` over one buffer switch named the cost directly:

```
count     total (s)      self (s)  function
103431  26.885739025  20.844805500  <SNR>159_PrintTag()
    10  17.563466823   0.001159982  <SNR>159_AutoUpdate()
     2  17.514635736   0.085219126  <SNR>159_RenderContent()
     2  17.424942964   0.403639682  <SNR>159_PrintKinds()
```

`ctags` itself is cheap (0.39 s on 3 MB, 3.97 s on 30 MB) and ran exactly once.
The cost is Tagbar re-printing all 103431 tags into its sidebar — one vimscript
function call per tag — every time the current buffer changes.

Second, independent cost: vim maps `*.h` to filetype `cpp` (`dist#ft#FTheader`,
no `g:c_syntax_for_h` set), so ALE ran the C++ linters. On 3 MB, `cpplint`
takes 23.2 s and `cppcheck` had not finished at 900 s. `g:ale_lint_on_enter`
defaults to true and was never overridden, and ALE registers
`autocmd BufWinEnter * call ale#events#LintOnEnter()`, so both restart on every
buffer switch. Verified with a shim: 3 buffer switches produced 3 cpplint runs.

YCM was not a factor — `g:ycm_disable_for_files_larger_than_kb` defaults to
1000 KB, so it already skips these files.

### Change

`.vimrc`, two additions, both with documented escape hatches:

```vim
let g:tagbar_file_size_limit = 1024 * 1024      " :TagbarForceUpdate overrides

augroup ale_skip_huge_files
  autocmd!
  autocmd BufReadPre * if getfsize(expand('<afile>')) > 1024 * 1024
        \ | let b:ale_enabled = 0
        \ | endif
augroup END
```

`ale#Var()` reads `b:ale_enabled` before `g:ale_enabled`, so the buffer-local
flag is honoured; `:ALEToggleBuffer` re-enables linting for that buffer.

### After

| file                | open  | switch back | ctags | cpplint |
|---------------------|-------|-------------|-------|---------|
| vmlinux.h (3 MB)    | 1 s   | 0 s         | 0     | 0       |
| vmlinux30.h (30 MB) | 0 s   | 0 s         | 0     | 0       |

Regression check: a normal `.cpp` file still gets its Tagbar tree rendered and
still runs cpplint.

## 2026-10-04 — `~/Applications` as the home for hand-installed programs

### Question

Does keeping binaries and runnables in `~/Applications` interfere with
AppImageLauncher, and does the dotfiles baseline install anything that has to
move?

### Findings

AppImageLauncher 3.0.0-beta-2 (upstream release RPM, installed by hand on
2026-08-13; `init.sh` does not install it) already uses `~/Applications`:

- Default integration destination is `~/Applications`. No
  `~/.config/appimagelauncher.cfg` exists, and the config template embedded in
  all three binaries reads `# destination = ~/Applications`.
- Both integrated AppImages (GIMP 3.2.4, qBittorrent 5.2.3) live there; their
  `~/.local/share/applications/appimagekit_*.desktop` entries point `Exec=`
  at `~/Applications/...`.
- `appimagelauncherd` (user service) holds exactly one inotify watch, on inode
  273 = `~/Applications`. `~/Downloads` is not watched.
- Non-AppImage files are ignored: `antigravity/` has sat there since
  2026-08-16 with no entry, and a probe (`cp /usr/bin/true
  ~/Applications/ail-probe-true`, 4 s wait) produced no desktop entry. The
  probe was removed afterwards.
- Moving AppImageLauncher itself would break it: binfmt_misc registers
  `/opt/appimagelauncher.AppDir//usr/lib/x86_64-linux-gnu/appimagelauncher/binfmt-interpreter`
  (flag `F`), `/usr/bin/appimagelauncherd` is a wrapper that execs into
  `/opt/appimagelauncher.AppDir`, and the desktop entries' remove/update
  actions hardcode the same path.

Baseline (`init.sh`) installs nothing into `~/Applications` or `~/bin`: dnf
(`/usr`), rustup (`~/.cargo/bin`), pipx (`~/.local/bin`), vim-plug and TPM
(plugin dirs). PATH from `.bashrc`: `~/.local/bin`, `~/.npm-global/bin`,
`~/.cargo/bin`. `~/bin` is on no PATH (absent from `.bashrc`,
`.bash_profile`, `/etc/profile`), so `~/bin/{helm,kind,kubectl}` are
unreachable; `helm` and `kubectl` resolve to `/usr/local/bin` and `/usr/bin`.

Already following the convention: `~/Applications/antigravity/` exposed by
`~/.local/bin/antigravity -> ~/Applications/antigravity/antigravity`.

### Change

- `CLAUDE.md` (synced to `~/CLAUDE.md` and `~/AGENTS.md`): new section
  "Where programs live".
- `.bashrc`: the comment on the `~/.local/bin` PATH line states the convention.
- `init.sh`: `mkdir -p "$HOME/Applications"` before the dotfiles step.
- `README.md`: "Where programs live" section.
- `./sync.sh` applied.

Left alone: `~/bin/{helm,kind,kubectl}` (dead copies; delete or adopt by
hand), `~/.local/bin/agy` (placed by the Antigravity CLI installer, which also
wrote the PATH lines in `~/.bash_profile` and `~/.profile`).

### Follow-up, same day: refinement, consolidation, commits

- Refined the rule after review: `~/Downloads` keeps the download itself;
  `~/Applications` keeps what it unpacks or installs into. Self-installing
  tools may keep landing in `~/.local/bin`, which is on PATH via `.bashrc`
  (and again via the lines the Antigravity installer added to
  `~/.bash_profile` and `~/.profile`).
- Drift audit: every tracked item matched `$HOME` except
  `.claude/settings.json`, where the home copy carried `model` and an
  `autoMode` block written by Claude Code. Merged the home copy into the
  repo, then ran `./sync.sh`; the audit is clean.
- `cantux/dotfiles` is public (GitHub API answers 200 unauthenticated). The
  `autoMode` block names a private repo and its secret-file layout, so the
  merged `.claude/settings.json` stays uncommitted in the working tree for a
  human to review and commit.
- Commits split by topic: vim large-file guards (2026-09-18 work), one
  `.clang-format` source, clangd check removal, `lll` alias, effort-rule
  wording, `~/Applications` convention.
- calibre (next install): the upstream installer takes `install_dir`,
  `bin_dir`, `share_dir`, caches the tarball under
  `$TMPDIR/calibre-installer-cache`, and creates `<install_dir>/calibre`.
  Command recorded in README.

## 2026-10-08 — helm, kind, kubectl: provenance and package audit

### Question

Why were `~/bin/{helm,kind,kubectl}` installed as loose binaries, do the
trials under `~/Projects/<project>` reference them, and can a package manager
replace them?

### Findings

1. Provenance. `~/bin/kubectl` (v1.36.0) and `~/bin/kind` (v0.24.0) carry
   mtimes 2026-04-27 16:52:41 and 16:52:43: one manual download step. One
   hour later, dnf transaction 17 (begin 2026-04-27 17:44:02, command line
   `-y install --disableexcludes=kubernetes kubelet-1.31.0 kubeadm-1.31.0
   kubectl-1.31.0`) matches `<project>`
   lines 56-60, and `/usr/local/bin/helm` (v3.20.2, mtime 17:44:12) matches
   its lines 67-75. `~/bin/helm` (v3.16.3) carries a 2024-11-13 mtime, which
   tar restores from the archive, so it is the archive's build time, not the
   installation time; v3.16.3 is the script's default `HELM_VERSION`. No
   PATH export on this host names `~/bin`, so the three copies never ran.
2. References. No file under `~/Projects` names `~/bin`, `$HOME/bin` or
   `/home/ctuk/bin`. The trials in `~/Projects/<project>` call
   `kubectl` and `helm` through PATH, mostly against Lima VMs
   (`--kube-context <context>`); none invokes `kind`, and neither does
   `~/Projects/<project>`.
3. Packages. kubectl: installed from the pkgs.k8s.io v1.31 repository
   (`kubectl-1.31.14-150500.1.1`), matching kubeadm/kubelet 1.31.14 on the
   laptop and the Pi workers' pinned `KUBERNETES_VERSION`. helm: EPEL 10
   ships `helm-4.1.1-1.el10_2` (built 2026-02-11); snap ships helm 4.3.0.
   The tarball step in `<script>` cites a sudo `secure_path` problem
   with the `get-helm-3` script, not package absence; its Helm 3 pin sits on
   a line whose bug-fix support ended 2026-07-08 and whose security support
   ends 2026-11-11. kind: no package in dnf (`dnf provides '*/bin/kind'`
   returns nothing), EPEL or snap; upstream lists pacman as the only Linux
   distribution package.

### Change

- Removed `~/bin/helm`, `~/bin/kind`, `~/bin/kubectl` and the empty `~/bin`.
  `helm` resolves to `/usr/local/bin/helm` (3.20.2), `kubectl` to
  `/usr/bin/kubectl` (1.31.14), `kind` to nothing.
- `CLAUDE.md` and `README.md`: "Where programs live" opens with the
  package-first rule and its two checks (`dnf provides`, `snap find`).

### Left for a decision

- Replace `/usr/local/bin/helm` with EPEL's Helm 4 (needs sudo; PATH puts
  `/usr/local/bin` before `/usr/bin`, so the tarball copy must go first) and
  switch `<script>` lines 64-75 to `dnf -y install helm`. Helm 4
  declares backward-incompatible CLI flags and output, kstatus-based
  waiting, a redesigned plugin system and post-renderers as plugins; the
  <project> helm scripts need one test run under it.

### Verification of the references, same day

1. Resolution. Every script under `~/Projects` reaches the tools through
   PATH: `helm` → `/usr/local/bin/helm` (3.20.2), `kubectl` →
   `/usr/bin/kubectl` (1.31.14), `kubeadm` 1.31.14. <project>'s
   `require_cmd` (`lib/common.sh:86-90`) uses `command -v`, so its 23
   `require_cmd` lines are satisfied for helm, kubectl and kubeadm. `bash -n`
   passes on every script invoking kubectl or helm under <project> and
   <project> (0 failures). The two hard-coded paths, `<script>:67,75`
   and `verify-hosts.sh:16`, name `/usr/local/bin/helm`, which exists;
   `verify-hosts.sh` also falls back to `command -v`.
2. <project> target. `~/.kube/config` and the kubelet point at
   `https://192.168.1.130:6443`. The laptop now holds 192.168.1.155/24 on
   `wlp0s20f3`; `ip neigh` reports 192.168.1.130 INCOMPLETE, so no host
   answers for that address. `control-plane-up.sh` lines 11-24 derive the
   advertise address and `controlPlaneEndpoint` (lines 42, 52) from the
   laptop's primary IPv4 at init time; `/etc/kubernetes` (admin.conf,
   manifests, pki) is dated 2026-04-27 21:43. Since kubelet started on
   2026-10-02 11:00, `etcd` has failed 151 times and `kube-apiserver` 137
   times (CrashLoopBackOff, 5 m back-off); nothing listens on 6443;
   `kube-controller-manager` and `kube-scheduler` run but cannot connect.
   Every `kubectl` and `helm` call against the farm fails with "no route to
   host" until the laptop regains 192.168.1.130 (DHCP reservation on the
   192.168.1.0/24 router) or the control plane is re-initialised on a stable
   endpoint; `<host>` resolves to 127.0.0.1 only (`/etc/hosts:8`).
3. <project> targets. 56 references use `--kube-context <context>`, 4 use
   `lima-dev`, and `distsys_sims/_infra/lib.sh:3` hard-codes `kubectl
   --context lima-dev`; neither context exists in `~/.kube/config`, and
   `limactl` is absent (27 scripts need it). Also absent: `aws` and `eksctl`
   (3 scripts each), `cilium` (14), `docker` (10), `hubble` (6), `yq` (3),
   `tinkerbell` (4). `distsys_sims/HANDOFF.md` lists the Linux migration
   options (kind, k3s, kubeadm) and is the only mention of `kind` as a
   command.
4. Helm 4 impact on the references. `<script>:67` re-downloads the
   tarball whenever `/usr/local/bin/helm` is missing, so a dnf Helm must be
   accompanied by editing lines 64-75; otherwise the next run restores the
   shadowing copy. The scripts use `--wait --timeout` (three places) and
   `--wait=false` (teardown), no plugins and no post-renderers.

## 2026-10-17 — agy: directory-confined autonomous execution wrapper (agy-project)

### Need

Enable autonomous Antigravity CLI execution with `--dangerously-skip-permissions --mode accept-edits` for project repositories while isolating the filesystem blast radius strictly to the working directory.

### Implementation

1. Created `containers/Containerfile.agy-dev` based on Red Hat Universal Base Image 9, installing developer toolchains (`git`, `python3`, `python3-pip`, `gcc`, `gcc-c++`, `make`, `which`, `findutils`). Built and verified `localhost/agy-dev:latest` under rootless Podman.
2. Added `agy-project()` shell function to `.bash_aliases`:
   - Executes `localhost/agy-dev:latest` with `--userns=keep-id` and `--net=host`.
   - Mounts `$PWD` read-write (`-v "$PWD:$PWD:Z" -w "$PWD"`).
   - Mounts `~/.gemini` read-write (`-v "$HOME/.gemini:$HOME/.gemini:Z"`) to preserve session state and authentication.
   - Mounts `~/.gitconfig` and host `/home/ctuk/.local/bin/agy` read-only.
   - Invokes `agy --dangerously-skip-permissions --mode accept-edits "$@"`.
3. Executed `./sync.sh` to synchronize `.bash_aliases` to `$HOME/.bash_aliases`.

## 2026-10-18, OpenClaw awareness and security audit

1. Added `bin/sync-openclaw-baseline` and a `sync.sh` hook: embeds `.claude/CLAUDE.md` into every `~/.openclaw/workspaces/*/AGENTS.md` between `baseline:begin`/`baseline:end` markers, idempotently; executed against 35 workspaces.
2. Added `bin/snapshot-openclaw` and `openclaw/NOTES.md`: reverse-direction redacted snapshot of `~/.openclaw/openclaw.json` into `openclaw/openclaw.json` (gateway auth token and any credential-shaped value replaced by REDACTED; the script refuses to write if a secret pattern survives). Forward `sync.sh` deliberately never writes the live OpenClaw config. First snapshot taken: 36 agent entries, one redaction (`gateway.auth.token`).
3. Security audit of this repository: working tree and full git history scanned for credential patterns (AIza, sk-, ghp_, gho_, xox, private-key blocks) — zero hits in any ref; word-level matches resolve to vim plugin documentation and this worklog; `.claude/settings.json` contains security-posture descriptions, no values. The repository is public (`cantux/dotfiles`); recommendation recorded in the session log to make it private.

## 2026-10-22 — install_llm_cluster_host.sh (<project> host)

### Need

`~/Projects/<project>` runs four KVM machines under libvirt `qemu:///system`, passes the RTX 2060 into one of them by VFIO, and is operated from this host with kubectl/cilium/hubble at the cluster's versions.

### Implementation

1. New `install_llm_cluster_host.sh` (run as the user; it calls sudo):
   - installs libvirt KVM daemons, `virt-install`, `policycoreutils-python-utils`; enables the modular sockets `virtqemud`, `virtnetworkd`, `virtstoraged`, `virtnodedevd`; adds the user to `libvirt`;
   - creates the storage pool directory `/home/mls-pool` with SELinux type `virt_image_t` (`/` has 30 GB free, `/home` 60 GB);
   - adds kernel arguments `intel_iommu=on iommu=pt` to every kernel with grubby (RHEL 10 GPU-assignment guide); no boot-time `vfio-pci ids=` binding, because libvirt managed hostdev detaches and reattaches the GPU around the machine's lifetime;
   - installs `nsight-systems-cli` from NVIDIA's rhel10 devtools repo, for `nsys stats` on reports pulled from the GPU machine;
   - resets the dead host kubeadm install (API server 192.168.1.130) and disables kubelet;
   - installs into `~/.local/bin`, each checked against its published sha256: kubectl v1.36.5 (the host's 1.31 is outside the skew of a 1.36 API server), cilium-cli v0.20.1, hubble v1.20.2.
2. `--undo` removes the kernel arguments, disables the libvirt sockets, drops the group membership and deletes the three binaries.
3. `shellcheck` clean. Not yet executed: it needs the user's sudo and a reboot afterwards.

### Run 1 (2026-10-26) and fix

1. The run stopped at `dnf install -y nsight-systems-cli` with `GPG check FAILED`: `dnf config-manager --add-repo` writes a repo file without `gpgkey`, `/etc/dnf/dnf.conf` sets `gpgcheck=1`, and the rpm database held no NVIDIA key. Every step before it took effect (libvirt 12.8.0, `libvirt` group, `/home/mls-pool`, kernel arguments in `/etc/kernel/cmdline`); every step after it did not run.
2. Evidence: the repository serves `nvidia.pub` (sha256 `f394a740…6515dde0`), RSA-4096 key `AE09FE4BBD223A84B2CCFCE3F60F4B3D7FA2AF80`, `cudatools <cudatools@nvidia.com>`, created 2016-06-24, SHA-256 self-signature. Both packages carry `RSA/SHA512` signatures by key ID `7fa2af80`. Imported into a temporary rpm database (`--dbpath`), the key verifies both packages under crypto policy DEFAULT (`rpmkeys --checksig`: OK); a second import returns 0.
3. Implementation: new pins `NVIDIA_DEVTOOLS_REPO` and `NVIDIA_DEVTOOLS_KEY_SHA256`; the script downloads `nvidia.pub`, checks its sha256 and runs `rpm --import` before `dnf install`. The `mktemp` work directory and its cleanup trap moved ahead of this step. The last line asks only for a reboot, because the login after the reboot has the `libvirt` group.
4. A repeated run is safe: grubby removes an argument of the same name before adding it (`/usr/sbin/grubby`, `update_args`). `--undo` leaves the key, the repository file and the installed packages in place, as it leaves libvirt installed.
5. `shellcheck` 0.11.0 clean.

## 2026-10-22 — Maximum reasoning effort as the default of every agent

### Need

The author wants every model to work at its maximum reasoning effort by default. The persisted Claude Code level was `xhigh`; `/effort max` sets `max` for the current session only.

### Evidence

1. `claude` 2.1.309 (`~/.local/share/claude/versions/2.1.309`): the settings schema declares `effortLevel` as the enumeration `["low","medium","high","xhigh"]` with `.catch(void 0)`, so a value `"max"` is discarded without an error; `modelSettings.<model>.effortLevel` uses the same enumeration.
2. The same binary reads `CLAUDE_CODE_EFFORT_LEVEL` through a parser that accepts `["low","medium","high","xhigh","max"]` (`auto` and `unset` mean no override), and `/effort` reports that the variable overrides the requested level.
3. `.codex/config.toml` already holds `model_reasoning_effort = "max"`. `agy --help` lists `--effort` with `low|medium|high|xhigh|max`; `bin/gemini` appended `--effort high` when the caller passed none.

### Implementation

1. `.claude/settings.json`: added `"env": {"CLAUDE_CODE_EFFORT_LEVEL": "max"}`; kept `"effortLevel": "xhigh"` as the highest persistable fallback. Carried over `"model": "sonnet"` and `modelSettings` from the deployed file, where `/model` had written them; a sync would otherwise have restored `"model": "fable"`.
2. `.claude/CLAUDE.md`: one line in the baseline register: every model, and every agent it delegates to, runs at its maximum reasoning effort. The `effort` parameter of the Agent tool is set only when an instruction such as `CLAUDE.md` asks for a specific level.
3. `bin/gemini`: the default `--effort high` became `--effort max`.
4. Executed `./sync.sh`.

### Consequences

1. `/effort` cannot lower the level of a Claude Code session while the variable is set. A session at another level starts with `CLAUDE_CODE_EFFORT_LEVEL=high claude`.
2. The binary treats claude-3-*, claude-opus-4-0, claude-opus-4-1, claude-sonnet-4-0, claude-sonnet-4-5 and claude-haiku-4-5 as models without an effort setting; they ignore the variable.
3. Every Claude Code session of this account, among them the persistent session of `<project>`, now runs at `max`.
4. The effect on a new session is read from the code, not observed. `/effort status` in a new session shows it.

## 2026-11-04 — Maximum output tokens per response for Claude Code

### Need

At `max` effort a single response can spend its whole output budget on reasoning. On 2026-11-04 between 18:27 and 19:08 UTC, in `~/Projects/<project>`, four consecutive attempts of one design response stopped with `stop_reason: max_tokens` at exactly 64000 output tokens, each attempt holding only a thinking block; the CLI gave up after its third recovery and the turn ended with no result. The first recorded occurrence on this machine was 2026-10-23 20:22–20:31 UTC in `~/Projects/<project>` (15 stops, all at 64000, model `claude-fable-5-1`), the day after the `max` effort default of 2026-10-22.

### Evidence

1. `claude` 2.1.318 (`~/.local/share/claude/versions/2.1.318`): the per-model table gives `max_output_tokens: {default: 64000, upper: 128000}` for `claude-fable-5`, `claude-opus-5-5`, `claude-mythos-5-1`, `claude-opus-4-5` through `claude-opus-4-8` and `claude-sonnet-4-6`; `claude-opus-5` and `claude-sonnet-5` hold `{default: 128000, upper: 128000}`. Models without an entry fall back to the constants `kA=32000` and `JG=128000`.
2. The same binary reads `CLAUDE_CODE_MAX_OUTPUT_TOKENS` through a parser that takes the default when the variable is unset or not a positive number, takes the value when it lies at or below the model's upper limit, and otherwise uses the upper limit with status `capped` and the log line `Capped from X to Y`. No value removes the ceiling; a request sent without streaming ignores the variable (the CLI's own error text states this).
3. The CLI's recovery loop allows three resumptions per turn (`ls=3`); each injects the message `Output token limit hit. Resume directly …`. Session transcripts under `~/.claude/projects/` record each stop with `output_tokens` and the model.

### Implementation

1. `.claude/settings.json`: added `"CLAUDE_CODE_MAX_OUTPUT_TOKENS": "128000"` to `env`, the ceiling of the current models. Carried over `"model": "claude-fable-5-1[1m]"` and `"switchModelsOnFlag": false` from the deployed file, where `/model` had written them, so that the sync restores nothing older.
2. Executed `./sync.sh`; the deployed file is byte-identical to the repository file.

### Consequences

1. Every Claude Code session of this account, subagents included, may now produce up to 128000 output tokens per response, twice the former default. A response that still exceeds it fails the same way.
2. A model whose table entry has a lower upper limit receives that limit with a `capped` status, not an error; the effective value is read from the binary, not observed in a new session.
3. Each attempt that reached 64000 tokens took about thirteen minutes; the new ceiling allows a single response to run for about twice that before it fails.

## 2026-11-06, OpenClaw model roster update

1. Moved every OpenAI-backed agent (`main` through `agents.defaults.model.primary`, `orchestrator`, `reviewer_openai`, `coolguy`, `mouse`, `hoddard`, the five `*_codex` pipeline workers) to `openai/gpt-6-astra` with thinking `max`; every Gemini-backed agent (`engineer_gemini`, `snake`, the five `*_gemini` workers) to `antigravity/gemini-4-argon-high`, the highest Antigravity effort; `engineer_claude` to `claude-cli/claude-opus-5-5`. The previous primary became the first fallback wherever a fallback list exists; allow-lists gained the new ids. 48 paths changed; `openclaw config validate` passes. Pre-change copy: `~/.openclaw/openclaw.json.bak.premodels-20261106`.
2. `openclaw config patch` and `openclaw config set --batch-file` hang indefinitely on this host, before and after a gateway restart; per-path `openclaw config set <path> <json> --strict-json [--replace]` completes in about 10 s each with a hot reload. The gateway's owner lease in `state/openclaw.sqlite` had not been renewed since 2026-11-01 while the process kept running; `openclaw gateway restart` renewed it.
3. Rewrote the Model and Fallbacks lines of the 18 affected `~/.openclaw/workspaces/*/IDENTITY.md` files by hand: `regen_souls.py` went away with `~/Projects/<project>` on 2026-10-27. Refreshed `openclaw/openclaw.json` with `bin/snapshot-openclaw`. Not committed.

## 2026-11-06, OpenClaw Fable on the design stage

1. `designer_fable_5_1`, `design_experimenter_evaluator_fable_5_1` and `implementation_merger_fable_5_1` moved to `claude-cli/claude-fable-5-1`; fallbacks `claude-cli/claude-opus-5-5`, `claude-cli/claude-sonnet-5-5`, `antigravity/claude-opus-5-5-high`, `antigravity/claude-sonnet-5-5-high`. Manager, researcher and implementor stay on Opus 5.5. Basis: the per-step usage in `~/Projects/<project>` (phase 4 holds 45% of run-004's output tokens, phase 3 holds 3%). Six per-path `config set` writes; the three IDENTITY.md files rewritten; snapshot refreshed. Not committed.

## 2026-11-06, OpenClaw role files under dotfiles

1. Need: the pipeline's role files existed only in `~/.openclaw/workspaces/`, and the generators that produced them were deleted on 2026-10-27 with `~/Projects/<project>`; the findings of the pipeline review had no file at all.
2. `bin/sync-openclaw-workspaces` (new): copies `SOUL.md` and `IDENTITY.md` per workspace between `openclaw/workspaces/<agent>/` and `~/.openclaw/workspaces/<agent>/`. Modes: `apply` (repository to live, the default), `import` (live to repository), `diff` (unified diff per file, then every live workspace the repository lacks). It copies only files whose content differs and deletes nothing. `sync.sh` runs it before `bin/sync-openclaw-baseline` whenever `~/.openclaw` exists (the guard was `~/.openclaw/workspaces`, which a restore does not have yet) and copies the script to `~/bin`.
3. Executed `import`: 70 files from 35 workspaces (35 `SOUL.md`, 35 `IDENTITY.md`; the secret regex of `bin/snapshot-openclaw` matches nothing in them). `diff` reports identical, `apply` wrote 0 of 70, and `cmp` per file confirms byte identity. `bash -n` passes on the script and on `sync.sh`. `shellcheck` is not installed on this host at present, and this session was not permitted to fetch `shellcheck-py` through pipx; the script is unlinted.
4. `openclaw/ISSUES.md` (new): the ten findings of the pipeline review, with every term introduced before it is used. Two coined names of the previous draft are gone: the fourth round of phase 4 is called "round 4 of phase 4", and the plan step that opens phases 4 and 5 is called "the planning step of phase 4" and "of phase 5". Two reviewer subagents checked the file, one for "every term introduced before it is used" and one for "every sentence adds a fact"; their first reports gave six findings each (title and preamble, terms 6, 7, 16, 17 and 25, finding 2, finding 9), one rebuild answered all twelve, and both re-checks pass with zero findings.
5. `openclaw/NOTES.md`: the tracked set, the sync direction (the repository overwrites the live role files; run `import` after `openclaw agents add` or after an agent rewrites its own file), and restore step 5 is now `./sync.sh`. `README.md`, "What's tracked": one paragraph on the two OpenClaw hooks. Not committed.

## 2026-11-06, OpenClaw second pipeline

1. Need: the author asked for a parallel pipeline that implements the fixes of `openclaw/ISSUES.md`, section C, with the first pipeline left as it is.
2. `openclaw/gen_roles.py` (new): one table of sixteen agents (`pipeline_manager_v2` and fifteen `*_v2` workers; the model profiles of the first pipeline) and one template per role; it writes `openclaw/workspaces/<agent>/SOUL.md` and `IDENTITY.md` and prints the configuration entries with `--config`. The templates derive from the first pipeline's role files (identical across families after normalising the family name) with the fixes applied; they name no technology and take task specifics from the clarified task. Sixteen workspaces, 32 files; `yapf` clean.
3. Configuration: sixteen `agents.entries.*` written with per-path `config set --replace`. The first pass accepted the five codex entries and refused eleven: every `antigravity/` model reference was reported unresolvable while the gateway slowed from 41 s to 161 s per write and `openclaw models list` timed out. After `openclaw gateway restart` the eleven were accepted unchanged (194 s). `openclaw config validate` passes; the live entries equal the generator's output; `openclaw agents list` shows all sixteen. Snapshot refreshed with `bin/snapshot-openclaw`.
4. Workspaces: `bin/sync-openclaw-workspaces apply` created the sixteen live workspaces (32 files written, 102 tracked); `bin/sync-openclaw-baseline` embedded the baseline into 51 `AGENTS.md` files. OpenClaw seeded `USER.md` into `pipeline_manager_v2` on its first session.
5. `~/Projects/<project>` (new, its own git repository, nothing committed): `tools/probe_host.sh`, `tools/verify_phase.sh`, `tools/closure_ledger.py` with `tools/test_closure_ledger.py`, `tools/run_pipeline.sh`, `runs/` (ignored), and README, MAP, ARCH, INSTR, WORKLOG and evidence files. The probe ran in 17 s on this host and records the refused BPF mount; the verifier detects missing files and changed markers; the ledger's two tests pass; the driver is syntax-checked only.
6. Smoke test: `openclaw agent --agent pipeline_manager_v2 --session-key agent:pipeline_manager_v2:smoke-20261106 -m "identity probe: ..."` answered `pipeline_manager_v2: claude-cli/claude-opus-5-5 claude-cli`.
7. `openclaw/ISSUES.md` gained sections C (the suggested fixes) and D (this implementation); `openclaw/NOTES.md` describes the generator and the second pipeline. Not done: the gemini family's route change (fix 8) and the OpenAI login (fix 10), both the author's decisions; no run started. `shellcheck` remains unavailable. Not committed.

## OpenClaw gateway drop-in and the dry run of the second pipeline (2026-11-06)

1. `.config/systemd/user/openclaw-gateway.service.d/override.conf` (new, in `sync.sh`): `Environment=CLAUDE_CODE_DISABLE_AUTO_MEMORY=1`. Reason: the manager of the second pipeline, on the Claude runtime, wrote notes into Claude Code's auto-memory of its working folder `~/Projects/<project>`, which every Claude-runtime agent with that folder loads at session start, across roles and runs. Applied by `./sync.sh`, then `systemctl --user daemon-reload && openclaw gateway restart`.
2. `openclaw/NOTES.md` restore steps 8 and 9: the Antigravity project roots the plugin requires (the gemini family failed every probe of the dry run because `~/Projects/<project>` lies outside them), and the drop-in. `openclaw/ISSUES.md` section D records both findings.
3. Not applied by the assistant: the edit of `~/.gemini/config/projects/749a726c-e771-4b76-a646-3e0171617650.json` (the classifier denies a widening of a trust boundary); the operator applies it from the prepared copy.

## Memory flush disabled for the OpenClaw gateway (2026-11-07)

1. Finding: the pre-compaction memory flush of OpenClaw ran a hidden turn on `openai/gpt-6-astra` over 262 528 uncached context tokens when the `codex` evaluator of the second pipeline reached 265 278 of its 272k context tokens; it cost 9 points of the OpenAI 5-hour window and tried to write a memory file outside the run directory (`openclaw/ISSUES.md`, section D).
2. Change: `openclaw config set agents.defaults.compaction.memoryFlush.enabled false --strict-json` on the live gateway (hot reload), `bin/snapshot-openclaw` refreshed `openclaw/openclaw.json`, restore step 10 added to `openclaw/NOTES.md`.
3. Not committed; the user decides on the commit.

## Unsupervised operation of the second pipeline (2026-11-07)

1. `openclaw/gen_roles.py`: the manager template gained limits rules, operator levers, the `# WAITING` heading and the phase-5 rule for a family without a design; the worker contract gained item 14 (resume from partial outputs). Regenerated 16 role files under `openclaw/workspaces/` and applied them with `./sync.sh` at 12:35 PST.
2. `openclaw/ISSUES.md` section F records the observed stops, the measurements and the mechanisms; the tools live in `~/Projects/<project>`.
3. Not committed; the user decides on the commit.
4. Found the eighteen OpenClaw automations on OpenAI-backed agents (ISSUES.md section F item 4); the pipeline's `tools/openai_automations.sh` disables and re-enables them, run by the user.
5. `skills.workshop.autonomous.mode` set to `propose` on the live gateway (18:20 PST) after `cron disable` proved ineffective on system-owned jobs; snapshot refreshed; restore step 11 in `openclaw/NOTES.md`.

## OpenClaw gateway on demand (2026-11-10)

1. Finding: idle, the gateway (`openclaw-gateway.service`, running since 2026-11-06 23:10 PST) held 3.4 GiB PSS, the largest share of the 13.1 GiB in use; systemd reported a 14.4 GiB memory peak (cgroup `memory.peak`, file cache included) and 8 h 32 min of CPU time.
2. Decision (user): the gateway runs only while OpenClaw work is in progress.
3. `openclaw/NOTES.md`: new section "Gateway on demand" (start, stop and restart through `systemctl --user`); restore step 12 (autostart off); steps 8 and 9 restart through `systemctl --user`, because OpenClaw's `gateway stop|restart` treat a disabled unit as not loaded.
4. Applied at 13:30 PST, after a guard found no client connection on port 18789 and no agent process in the unit's cgroup: `systemctl --user disable --now openclaw-gateway.service` removed the `default.target.wants` link; the gateway logged a clean shutdown and stopped in 2 s. Verified: `is-enabled` disabled, `is-active` inactive, no listener on 18789, no reverse dependency, no gateway process; MemAvailable rose from 15.8 to 19.2 GiB.
5. Not committed; the user decides on the commit.

## sync.sh enforces the gateway's autostart policy (2026-11-10)

1. Dry run of `sync.sh` (`cmp` per file, `rsync -a --delete -n -i -c` per directory, `bin/sync-openclaw-workspaces diff`, a simulation of `bin/sync-openclaw-baseline`): 24 of 25 targets equal, role files identical, 0 of 51 `AGENTS.md` changed. The single difference: `~/.claude/settings.json`, changed live on 2026-11-10 at 13:32, while the repository copy dates from 2026-11-04; as parsed JSON the two differ only in `model` (repository `claude-fable-5-1[1m]`, live `opus`). A run copies the repository value over the live one, so the assistant did not run `./sync.sh`.
2. `sync.sh`: when `~/.config/systemd/user/openclaw-gateway.service` exists, the OpenClaw block runs `systemctl --user disable openclaw-gateway.service`, so every sync reverts the autostart that `openclaw gateway install` turns on.
3. `openclaw/NOTES.md` (restore step 12, section "Gateway on demand") and `README.md` (OpenClaw paragraph) describe the step.
4. Verified: `bash -n sync.sh`; the step, cut from `sync.sh`, ran after `systemctl --user enable openclaw-gateway.service`: run 1 removed the `default.target.wants` link (exit 0), run 2 changed nothing (exit 0); the gateway stayed inactive. `shellcheck` is not installed.
5. Open: the `model` value in `.claude/settings.json`, the user's decision. Not committed.

## Claude Code default model: Fable 5.2 (2026-11-10)

1. Decision (user): the default model is Claude Fable 5.2.
2. `.claude/settings.json`: `model` changed from `claude-fable-5-1[1m]` to `claude-fable-5-2[1m]`. Anthropic's model table (claude-api skill, cached 2026-11-03) lists `claude-fable-5-2` with a 1M context window, which is also its default. The Claude Code 2.1.322 binary contains the ID and the help text "append [1m] to the model name for 1M", so the suffix keeps the earlier choice of a 1M window explicit.
3. Dry run before the sync: only `.claude/settings.json` differed (the live file held `opus`, set at 13:32 outside the repository). `./sync.sh` exited 0: 0 of 102 role files written, 51 `AGENTS.md` rewritten with identical content, the gateway step found the unit already disabled. Dry run after the sync: every target equal; the live `model` reads `claude-fable-5-2[1m]`.
4. Not committed; the user decides on the commit.

## Claude Code effort: `max` as the starting level, changeable with `/effort` (2026-11-11)

1. Need (user): `max` stays the default effort, and `/effort` changes the level of a running session without a restart. `/effort xhigh` had answered `CLAUDE_CODE_EFFORT_LEVEL=max overrides this session — clear it and xhigh takes over`; a restart with `claude --resume` (22:17:30 PST) changed nothing.
2. Finding: no bash file sets the variable. `.claude/settings.json` set it through `env` (entry of 2026-10-22); the start environment of the session process (`/proc/<pid>/environ`) does not contain it, so every restart read it again from the settings.
3. Evidence from the 2.1.322 binary (`EVIDENCE_INSPIRATION_REFERENCE.md`, 2026-11-11): the variable ranks above the session level; `--effort <level>` initializes the session level, the state that `/effort` replaces; the settings schema still limits `effortLevel` to `low`, `medium`, `high`, `xhigh`.
4. Change:
   - `.claude/settings.json`: removed `env.CLAUDE_CODE_EFFORT_LEVEL`; carried over `modelSettings.claude-fable-5-2.effortLevel = "xhigh"`, which `/effort xhigh` had written to the live file at 22:16.
   - `.bash_aliases`: `claude() { command claude --effort max "$@"; }`. A function and not an alias: `cmax` and `ccw` call `claude` at execution time, whereas bash expands an alias inside `ccw` only when the alias precedes the function definition.
5. Dry run before the sync: of the `sync.sh` targets only `.claude/settings.json` differed from `$HOME`, as parsed JSON in `modelSettings.claude-fable-5-2.effortLevel` alone. `./sync.sh` exited 0 in each of three runs between 22:24 and 22:27 PST (0 of 102 role files written, 51 `AGENTS.md` rewritten, gateway unit already disabled).
6. Sessions already running: the settings watcher assigns `env` values to the process and does not remove a deleted key; at 22:26:27, after the first sync, the tool shell of the running session still held `CLAUDE_CODE_EFFORT_LEVEL=max`. A second sync with `"CLAUDE_CODE_EFFORT_LEVEL": ""` (22:27:02) released the override within 3 s: the tool shell held the empty value and `CLAUDE_EFFORT=xhigh`. The binary treats the empty string as no override. A third sync (22:27:22) removed the key; the running session stayed released. Three sessions ran at that time (pids 3538518, 4118726, 4124369); the assistant observed 4124369 only.
7. Verified with `claude -p "/effort <argument>"` in shells started by `env -i … bash -ic`. The command answers without a model request and, in print mode, writes no settings: the md5 of the live settings file was equal before and after each group of probes.

   | Probe | Before | After |
   |---|---|---|
   | `claude`, `/effort status` | `max` | `max` (through the function) |
   | `claude --effort low`, `/effort status` | `max` | `low` |
   | `claude`, `/effort xhigh` | the override message | `Set effort level to xhigh (this session only)` |
   | `command claude`, `/effort status` | `max` | `xhigh` (persisted level) |
   | `CLAUDE_CODE_EFFORT_LEVEL= command claude`, `/effort high` | not measured | `Set effort level to high (this session only)` |

8. Consequences:
   - A session that does not start through the function (script, systemd unit, `command claude`) starts at the persisted level, at most `xhigh`. This reverses consequence 3 of 2026-10-22 for such sessions.
   - In an interactive session `/effort <level>` other than `max` also saves the level as the persisted default (`modelSettings.<model>.effortLevel` in the live `settings.json`), so the live file then differs from the repository copy; sessions started through the function are not affected.
   - A subagent without its own `effort` inherits the session level, so it follows `/effort`.
   - `CLAUDE_CODE_EFFORT_LEVEL=<level> claude` still pins one session, as before.
9. Not committed; the user decides on the commit.

## clangd: C files get `-std=gnu11` (2026-11-11)

1. Finding: the user configuration added `-std=c++20` to every file. For `~/Projects/<project>`, `clangd --check` (22.1.8) reported `invalid argument '-std=c++20' not allowed with 'C'` and, after it, `cannot initialize a variable of type 'Node *' with an rvalue of type 'void *'`.
2. Change: `.config/clangd/config.yaml` keeps `-Wall -Wextra` and the clang-tidy set for every file. A second fragment adds `-std=c++20` to every path except `.*\.c`; a third adds `-std=gnu11` to `.*\.c`.
3. Verified with `clangd --check`, first against a candidate under a scratch `XDG_CONFIG_HOME`, then live after `./sync.sh` (exit 0; a dry run before it found every other target equal to `$HOME`): `linked_list.c` parses with `-std=gnu11` and no error; five `.cpp` files and a probe header that includes `<span>` keep `-std=c++20` and their earlier results.
4. The change does not depend on the machine, so it belongs on branch `centos` at commit time. Not committed; the user decides on the commit.

## 2026-11-25 — vim: check targets in the C++ Makefile template

### Need

The author wants the C++ Makefile template (`,mk`) to run AddressSanitizer, ThreadSanitizer, several warning levels and clang-tidy, plus the further checks that the installed toolchain supports.

### Evidence

A scratchpad test bed held one directory per defect class; GCC 14.4.1, Clang 23.1.3, cppcheck 2.18.2, Valgrind 3.28.0 and gtest 1.14 ran it.

1. Each defect class fails exactly the targets meant to detect it: a heap overflow fails `asan` and `valgrind`; a leak fails `asan` (LeakSanitizer) and `valgrind`; a signed overflow fails `asan` (UndefinedBehaviorSanitizer); `v[i]` with `size() <= i < capacity()` fails every build through `_GLIBCXX_ASSERTIONS`, while ASan alone stays silent; a data race fails `tsan` and `helgrind`; an uninitialized heap read fails only `valgrind`; a leak on a path that no test executes fails only `clang-tidy` (`clang-analyzer-cplusplus.NewDeleteLeaks`) and `cppcheck` (`memleak`). The formatted gtest skeleton and a `solution.h`/`solution.cpp`/`solution_test.cpp` layout pass `make check`.
2. GCC reports `-Wmaybe-uninitialized` for a loop-assigned variable only at `-O2`, not under `-fsyntax-only` or `-O0`; `warnings` therefore compiles at `-O2` and links to `/dev/null`.
3. Clang rejects `-Wduplicated-cond`, `-Wduplicated-branches`, `-Wlogical-op` and `-Wuseless-cast` under `-Werror`; the warning levels omit them, so `CXX=clang++` works at every level.
4. GCC 14 and Clang 23 both refuse `-fsanitize=address,thread`; the template builds `main.asan` and `main.tsan` as separate binaries.
5. GCC 14.4 leaves `_GLIBCXX_ASSERTIONS` undefined at `-O0`; `rpm --eval '%{optflags}'` shows that RHEL defines it for every package.
6. clang-tidy 23 without a `.clang-tidy` file enables only `clang-diagnostic-*`. `TIDY_CHECKS` carries the clangd set of `.config/clangd/config.yaml` plus `clang-analyzer-*` and `misc-include-cleaner`: 371 checks. A Language Server Protocol probe showed that clangd 23.1.3 publishes no `clang-analyzer-*` and no `misc-include-cleaner` finding, so the template target is the only place where those checks run.
7. The Clang Static Analyzer analyzes a function only inside the gtest `TEST` that inlines it: `-analyzer-display-progress` lists the test body as the only entry point. With the solution in its own translation unit, the analyzer reports the leak.
8. DRD skips stack variables by default (`--check-stack-var=no`) and missed the race on a stack counter; Helgrind reported it. The template carries Helgrind.

### Implementation

1. `.vim/templates/Makefile`: `CXXFLAGS` gains `-D_GLIBCXX_ASSERTIONS`; the binaries also depend on `$(HDRS)`; new variant binaries `main.asan` (ASan with UBSan and `-fno-sanitize-recover=all`) and `main.tsan`; new targets `asan`, `tsan`, `valgrind`, `helgrind`, `format-check`, `warnings` (`WARN_LEVEL` 1 to 3), `clang-tidy` (`TIDY_CHECKS`), `cppcheck`, `cpplint`, and `check`, which runs `format-check warnings clang-tidy cppcheck cpplint test asan tsan valgrind`.
2. Merged `centos` into `centos_xps_9700` (`15be722`) with `git merge-tree --write-tree` and `git commit-tree`, because a porcelain merge refuses to change `WORKLOG.md` and `EVIDENCE_INSPIRATION_REFERENCE.md` while they carry uncommitted edits. The script overwrote only files without local edits and appended the new text to the two edited files. Each edited file now equals its pre-merge working copy followed by the appended text, the remainder reproduces the pre-merge diff line for line, and `git status` is unchanged.
3. Deployed `.vim` with the `rsync` command and excludes that `sync.sh` uses for that item; the dry run listed only `templates/Makefile`. Skipped the full `sync.sh`, because the deployed `~/.claude/settings.json` (`model`, `modelSettings.claude-opus-5-5.effortLevel`) and `~/.codex/config.toml` (`model`, trusted projects) hold runtime edits newer than the repo copies. `~/.vim/templates/Makefile` equals the repo template, and the deployed template passes `test`, `asan` and `clang-tidy` in a fresh directory.

### Consequences

1. `make check` runs `format-check`, `warnings` (level 1), `clang-tidy`, `cppcheck`, `cpplint`, `test`, `asan`, `tsan` and `valgrind`, and stops at the first failure; `make -k check` reports every failure.
2. The clang-tidy check list exists in three copies: `.config/clangd/config.yaml`, the tidy command in `.claude/CLAUDE.md`, and `TIDY_CHECKS` in the template, which adds `clang-analyzer-*` and `misc-include-cleaner`.
3. `format-check` fails on the gtest skeleton `.vim/templates/gtest.cpp`, which uses 4-space indentation, until vim formats the buffer on save.
4. cpplint requires header guards derived from the path relative to the repository root.
5. The runtime edits in `~/.claude/settings.json` and `~/.codex/config.toml` remain outside the repo; the next full `sync.sh` reverts them unless the repo copies take them over first.

## 2026-11-25 — 2-space indentation in templates, generators and configuration

### Need

The author wants every indentation to use 2 spaces; the gtest skeleton failed `make format-check` because of its 4-space indentation.

### Evidence

1. A scan classified every tracked file by its indent widths: a width of 2 modulo 4 marks 2-space indentation, while nested 2-space code also reaches width 4. Five files used 4-space indentation only: `.vim/templates/gtest.cpp`, `.gitconfig`, `containers/Containerfile.agy-dev`, and two EasyEffects presets under `.var/app/com.github.wwmm.easyeffects/`.
2. Two generators in `.vimrc` emit 4-space text: `py_template`, which Ctrl-T inserts, and `:FormatJson`, because `python3 -m json.tool` indents by 4 by default.
3. vim already indents by 2 (`expandtab`, `tabstop=2`, `softtabstop=2`, `shiftwidth=2`), and `.config/yapf/style` sets `indent_width = 2`.
4. clang-format in the Google style also joins the one-statement `TEST(AddTest, Negatives)` onto one line (`AllowShortFunctionsOnASingleLine`), the layout that vim's format-on-save produces from the skeleton.

### Implementation

1. `.vim/templates/gtest.cpp` takes the output of `clang-format --style=file`; `py_template` in `.vimrc` indents by 2; `:FormatJson` passes `--indent 2`; `.gitconfig`, including the tab under `[user]`, and the Containerfile indent by 2. Checks: `clang-format --dry-run --Werror` accepts `gtest.cpp`, and `make check` passes on the unmodified skeleton; the evaluated `py_template` has indent width 2 and runs; `:FormatJson` writes widths 2, 4 and 6 for three levels; `git config --list` of `.gitconfig` (17 entries) and the joined Containerfile instructions are unchanged. The two EasyEffects presets remain unchanged: they are EasyEffects data files, not authored text.
2. Merged `centos` into `centos_xps_9700` (`918cdbd`) with the script of the previous entry, which leaves the uncommitted edits of the working tree in place: `git status` and the uncommitted diff are byte-identical before and after the merge.
3. Deployed `.vim` with the `rsync` command of `sync.sh`, whose dry run listed only `templates/gtest.cpp`, and copied `.vimrc` and `.gitconfig` as `sync.sh` does, after confirming that the deployed copies equalled the pre-change repo versions. The deployed files equal the repo; git reads the deployed `.gitconfig`, and vim with the deployed `.vimrc` defines the 2-space `py_template`. Skipped the full `sync.sh` for the reason that the previous entry records.

### Consequences

1. A skeleton that `,ut` inserts passes `make format-check` without a reformat.
2. Ctrl-T inserts a 2-space Python skeleton, and `:FormatJson` writes 2-space JSON.
3. The two EasyEffects presets keep their 4-space indentation.

## 2026-11-26 — Consolidation of system drift and uncommitted work

1. Request: "find changes from the system, consolidate and push". Of the 22 paths that `sync.sh` deploys and the three copies of the agent instructions, only `.claude/settings.json` and `.codex/config.toml` differed from the repository: Claude Code rewrote the first on 2026-11-23 (model `opus`, effort `xhigh` for `claude-opus-5-5`, keys reordered), Codex the second on 2026-11-24 (model `gpt-6.1-sol`, trusted projects `ai`, `ai/kubernetes` and `forum`). The repository now holds the system's copies, so a later `./sync.sh` keeps them.
2. The working tree of `centos_xps_9700` held work since October that had been deployed but not committed. Placement rule: a file identical on `centos` and `centos_xps_9700` goes to `centos`, then `centos` merges into `centos_xps_9700`. Four commits on `centos`, made in a separate worktree: the two settings files; `.bash_aliases`, the clangd configuration and `install_llm_cluster_host.sh`; the OpenClaw role files, `bin/sync-openclaw-workspaces`, the gateway override and the OpenClaw parts of `sync.sh` and `README.md`; this log and the evidence file. `heroic/` and its README section serve this machine's games and went to `centos_xps_9700`.
3. Checks before the commits: no credential in any committed file (pattern scan; the OpenClaw gateway token is the placeholder `REDACTED` that `bin/snapshot-openclaw` writes). After the merge, every path that `sync.sh` deploys equals its copy under `$HOME`, so no `./sync.sh` run was needed.
4. `centos` and `centos_xps_9700` pushed to `origin` over HTTPS, because SSH to github.com stalls on this machine.

## 2026-12-06 — OpenWrt One router notes

1. Request: keep what is needed to reach the OpenWrt One router again in this repository, under `openwrt/`.
2. Placement: branch `centos_xps_9700`, because the notes name this machine's dock interface (`enp115s0u2u4`).
3. Content: `openwrt/openwrt.sh` (`up`, `down`, `ssh`, `console`, `backup`), the router's public host key under the alias `openwrt-one`, the router-side rollback timer, and the topic documents. Nothing is deployed into `$HOME`, so `sync.sh` is unchanged and no `./sync.sh` run is needed.
4. Exclusions, because the remote is on GitHub: no passphrase, no configuration backup, no home SSID, no MAC address, no public IPv6 prefix. The full record of the setup stays in `~/Downloads/openwrt_uplink/`.
5. Checks: every subcommand ran against the router; a scan of the committed paths found none of the excluded items.

## 2026-12-07 — OpenWrt One management link saved

1. Request: make the management link permanent and start it on every cable or dock connection.
2. `openwrt/openwrt.sh up` now saves the NetworkManager profile `openwrt-mgmt`, with `connection.autoconnect yes`, to `/etc/NetworkManager/system-connections/`. It gets no default route and no DNS server, so Wi-Fi keeps both. `openwrt/WORKLOG.md` holds the details.

## 2026-12-07 — OpenWrt One: backups and archive outside git

1. `openwrt/openwrt.sh backup` writes owner-only archives to `~/.local/share/openwrt/backup` by default.
2. The first setup's project directory, `~/Downloads/openwrt_uplink`, is archived as `~/.local/share/openwrt/openwrt_uplink-2026-12-07.tar.gz`. Its full record now lives there instead of in `~/Downloads/openwrt_uplink/`.

## 2026-12-07 — encrypted OpenWrt backups; sync.sh --decrypt

1. Decision (owner): commit gpg-encrypted copies of the OpenWrt configuration backups and keep the plaintext local. The 2026-12-06 exclusion still holds for plaintext.
2. `sync.sh --decrypt` restores missing plaintext through `openwrt/openwrt.sh decrypt`. Under sudo it runs as the invoking user, whose GNOME keyring supplies the passphrase.
3. Details and tests: `openwrt/WORKLOG.md`. Pending on the owner: the keyring entry (`openwrt/INSTR.md` §4 item 1).

## 2026-12-07 — OpenWrt backup passphrase sealed with the TPM

1. The backup passphrase is now read from a user-scoped systemd credential sealed with the TPM2 (`openwrt.sh seal`), so `sync.sh --decrypt` works over SSH and before any desktop login. The GNOME keyring entry stays for viewing.
2. The three existing backups are committed in encrypted form under `openwrt/backup/`. Details: `openwrt/WORKLOG.md`.

## 2026-12-07 — MikroTik L009: design

1. New topic `mikrotik/`: the plan, facts and Netinstall procedure for the L009UiGS-2HaxD-IN as a routed repeater of the AT&T gateway with a wired LAN for Raspberry Pis.
2. Placement: branch `centos_xps_9700`, because the notes name this machine's USB adapter (`enp115s0u2u1u3`). Nothing deploys into `$HOME`, so `sync.sh` is unchanged. Details: `mikrotik/WORKLOG.md`.

## 2026-12-07 — push to GitHub held

1. Request (owner): push `centos_xps_9700`, so that the `mac` branch can later take these changes through `centos`.
2. Audit of the 12 unpushed commits: no Wi-Fi name, MAC address, global IPv6 address, public IPv4 address, private key or token appears in clear text. The three OpenWrt backups in `80700ae` are gpg-encrypted.
3. Held: the passphrase that encrypts those backups is too weak for a public repository. They stay unpublished until the owner replaces the passphrase (`openwrt/INSTR.md` §4 item 1) and they are re-encrypted.
4. The router's configuration is identical to the 13:35 backup, so no new backup was needed.
5. No script depends on a Wi-Fi network name. `openwrt-one` in `openwrt/openwrt.sh` names the router's host key and backup files, not its network.

## 2026-12-07 — push done by the owner

1. Decision (owner): the backup passphrase stays as it is, because this network is not a production system.
2. The owner pushed `centos_xps_9700` to GitHub up to `a9bf6ae`.

## 2026-12-07 — MikroTik: Netinstall prepared

1. `mikrotik/mikrotik.sh` fetches RouterOS 7.25.2 and `netinstall-cli` into `~/.local/share/mikrotik/7.25.2/`, manages the laptop's in-memory link, and runs Netinstall through `sudo`. Nothing deploys into `$HOME`. Details: `mikrotik/WORKLOG.md`.

## 2026-12-07 — MikroTik: RouterOS 7.25.2 installed

1. Netinstall put RouterOS 7.25.2 with the default configuration on the L009. The check waits for the laptop's cable in ether2. Details: `mikrotik/WORKLOG.md`.

## 2026-12-09 — Consolidation onto the mac: the preferences of centos on every machine

1. Request: move every change of `centos_xps_9700` that is not specific to the Dell XPS 17 9700 to `centos`, then from `centos` to the mac, mainly the agent prompt and the style preferences. Where `centos` and the mac differ, `centos` wins.
2. `centos` takes two rules of `.claude/CLAUDE.md` from `centos_xps_9700` by `git cherry-pick -x`: the PLAN.md item of Deliverables and the section Agentic Work Logistics. The rest of `centos_xps_9700` (windows_partition, dns and the VPN, heroic, io_uring, openwrt, mikrotik) belongs to that machine; this work leaves `centos_xps_9700` unchanged.
3. `centos` takes the sections "Working standard" and "Security" from the mac prompt, where they existed uncommitted since 2026-09-29.
4. No tracked file names another project. `.claude/settings.json` drops its `autoMode` block. The repository stops tracking `.codex/config.toml`, into which Codex writes the trust of each project directory, and `.vim/.netrwhist`. The work log and the evidence replace every path under `~/Projects` other than this repository with `~/Projects/<project>`. In OpenClaw, every role file names the `cwd` of its agent in the live `~/.openclaw/openclaw.json` as its working directory; both pipeline managers address `runs/` and `tools/` of that directory; `gen_roles.py --config` takes the directory as its argument; `bin/snapshot-openclaw` redacts every `cwd` and refuses to write while a path under `~/Projects` other than this repository survives. The history keeps its old commits.
5. `master` merges `centos`. The content of `centos` wins; an `$OS` switch keeps the macOS side only where macOS needs another mechanism; the Linux-only additions (kitty, OpenClaw, EasyEffects, `bin/gemini`, the node PATH entry, `agy-project`, `~/Applications`) run only on Linux. `mac` merges `master` and drops every switch.
6. Checks: no tracked file of `centos`, `master` or `mac` matches a project rule; every shell, JSON and Python file parses; on Linux, `sync.sh` of `master` deploys the item set of `centos`; `sync.sh` of `mac`, run into an empty `$HOME`, writes only the shared files and the five copies of the prompts; no commit published for the first time carries a credential, an e-mail address or a new IP address.

## 2026-12-09 — Four settings of the mac on every machine; the attribution rule leaves the prompt

1. Request: add to `centos`, then to `centos_xps_9700`, the four general settings that only `master` and `mac` held, and remove the rule on authoring from the agent prompt. `centos` never held the four settings: `git log -S` finds no `centos` commit that removed one.
2. `centos` takes `.claude/settings.json` and `.claude/keybindings.json` of `master`. They add `attribution` with empty `commit` and `pr` strings (from `e5d4d2c`); `autoCompactWindow` 1000000 for ten models and an effort entry for `claude-fable-5-1` (from the live file of the mac, through `6b47eb5`); and `ctrl+e` → `footer:openSelected` (from `7588999`). `.vimrc` takes the fold hunk of `1c79aeb`: `set foldmethod=syntax` and its two comment lines. The clipboard line of that commit serves macOS only and stays out.
3. Evidence: Claude Code 2.1.340 describes the commit string as "Attribution text for git commits, including any trailers. Empty string hides attribution." and the pull-request string in the same terms. On a synthetic C header of 3 MB and 247,275 lines, vim 9.2 opens the file and closes every fold in 1.69 s with syntax folding and in 0.02 s with manual folding; one edit adds no measurable time.
4. `.claude/CLAUDE.md` drops rule 0 of "Git & GitHub", which forbade AI attribution in commit messages, pull-request descriptions, changelogs and other artifacts. The `attribution` setting keeps the attribution of Claude Code out of commits and pull requests. Codex and Antigravity read the same prompt but not `~/.claude/settings.json`; no rule or setting of this repository now covers their attribution.
5. `centos_xps_9700` merges `centos`, which also brings it the consolidation of the previous entry. `WORKLOG.md` conflicts, because both branches append after the entry of 2026-11-26; the resolution keeps the entries of `centos_xps_9700` (2026-12-06 and 2026-12-07) and then those of `centos` (2026-12-09). `master` merges `centos` and `mac` merges `master` without conflicts. GitHub receives the four branches as fast-forwards, and `./sync.sh` deploys the result on the mac.
6. Checks: `.claude/settings.json` and `.claude/keybindings.json` are byte-identical on the four branches; no prompt holds rule 0; `git diff-tree --cc` of the three merges shows no hunk other than the joined `WORKLOG.md`; the merge into `centos_xps_9700` changes exactly the 61 paths that `centos` changed since their merge base `154a7c6`; no tracked file of `centos`, `master` or `mac` matches a project rule, and on `centos_xps_9700` the merge reduces the matching files from 61 to 6, all in its own topics (`dns`, `io_uring`, `mikrotik`); every deployed file on the mac equals its repository copy.

## 2026-12-11 — EFI System Partition: fwupd free-space error, diagnosis

1. New topic `efi_system_partition/`: fwupd refuses to stage the Dell BIOS update 1.40.0, because the 150 MiB ESP has 51,986,432 bytes free and fwupd requires 59,238,532. Kernel images live on `/boot`, not on the ESP, so removing kernels frees no ESP space. The listing of the ESP waits for one read-only `sudo` command from the owner.
2. Placement: branch `centos_xps_9700`, because the facts belong to this machine's disk. Nothing deploys into `$HOME`, so `sync.sh` is unchanged. Details: `efi_system_partition/WORKLOG.md`.

## 2026-12-11 — EFI System Partition: inventory

1. The root listing accounts for every byte of the ESP: Dell BIOS recovery files 62.4 MB, other Dell files 2.6 MB, Windows 26.7 MB, CentOS 9.4 MB; no kernel image. `efi_system_partition/ARCH.md` §7 recommends removing four Windows CJK boot fonts (11.9 MB); the owner decides. Details: `efi_system_partition/WORKLOG.md`.

## 2026-12-11 — EFI System Partition: space freed

1. Option A: after a verified image backup of the ESP, the owner removed the four Windows CJK boot fonts (11,943,936 bytes in clusters). The ESP has 63,930,368 bytes free; fwupd requires 59,238,532. The BIOS update 1.40.0 remains. Details: `efi_system_partition/WORKLOG.md`.

## 2026-12-11 — AppIndicator: tray icons for GNOME Shell

1. New topic `appindicator/`. Steam's window close button hides the Steam client and leaves it running, and GNOME Shell 49.10 here runs no tray host, so the hidden client shows nothing on screen. `appindicator/install.sh` installs the EPEL package `gnome-shell-extension-appindicator` 61-1.el10_2 and enables the extension. Placement: branch `centos_xps_9700`, because the need comes from Steam on this machine. Nothing deploys into `$HOME`, so `sync.sh` is unchanged. Details: `appindicator/WORKLOG.md`.

## 2026-12-13 — Base prompt: credible sources for research

1. Request: the operator's paragraph on credible research sources, appended to the end of the base prompt of every agent. At the operator's choice, two typos are corrected ("has" to "have", "How ever" to "However,"); the rest is verbatim.
2. Branches: commits 95ed0e1 and dcfa7c3 (2026-12-03) had changed the end of `.claude/CLAUDE.md` on `centos_xps_9700` only, so a change on `centos` conflicted in the merge. At the operator's choice: 1746cbb applies their eight general lines on `centos`, which keeps its own line 52; merge 054d1b5 leaves the file of `centos_xps_9700` unchanged; 8aeccca appends the paragraph on `centos`; merge 054d1b5.
3. Settings: `~/.claude/settings.json` held ten keys `modelSettings.<model>.autoCompactWindow` (value 1000000) that Claude Code wrote on 2026-12-03 and the repository lacked, so a sync would have deleted them. At the operator's choice, 8282777 copies them on `centos`; merge 054d1b5.
4. `./sync.sh` exited with 0. Checks: `~/.claude/CLAUDE.md`, `~/.codex/AGENTS.md` and `~/.gemini/config/rules/GEMINI.md` equal `.claude/CLAUDE.md`; the baseline block of all 51 OpenClaw workspace `AGENTS.md` files equals it too, and since these blocks held the c25b804 version, the OpenClaw agents receive 95ed0e1 and dcfa7c3 for the first time; `~/.claude/settings.json` is unchanged; checksums of the 238 sync targets before and after show no other change of content.
5. Open: `~/.openclaw/workspace/AGENTS.md` (agent `main`) is untracked and carries no baseline. Not pushed: `centos` is 3 commits and `centos_xps_9700` 16 commits ahead of `origin`.
6. The operator: "openclaw agents should get the prompt as well of course". 348f487 on `centos` (merge 054d1b5) extends `bin/sync-openclaw-baseline` to the `main` agent's workspace `~/.openclaw/workspace/`, which stays untracked (`openclaw/NOTES.md`, item 4). Test on copies under a temporary `HOME`: the block is appended after the 257 original lines, and a second run changes nothing. `./sync.sh` exited with 0 and embedded the baseline in 52 `AGENTS.md` files; the `main` block equals `.claude/CLAUDE.md`, the other 51 files and `~/.claude/settings.json` are unchanged.

## 2026-12-13 — Vim: dual line-length column guides (80, 120) and visible gray ColorColumn

1. Verified maximum line lengths in two C++ coding standards: Google C++ Style Guide specifies 80 characters (matching `.clang-format` `BasedOnStyle: Google` and `cpplint` default `--linelength=80`), and JSF Air Vehicle C++ Coding Standards (Lockheed Martin 2RDU00001, Rev C, AV Rule 41) specifies 120 characters.
2. Diagnosed the invisible column line: `.vimrc` line 188 applied `highlight ColorColumn ctermbg=0 guibg=lightgrey`. Terminal Vim ignored `guibg` and rendered `ctermbg=0` (`#000000`) against `dichromatic`'s `Normal ctermbg=232` (`#080808`).
3. At the operator's selection (`80,120`), updated `.vimrc` lines 187–188 to `set colorcolumn=80,120` and `highlight ColorColumn ctermbg=236 ctermfg=NONE guibg=#303030 guifg=NONE` (matching `dichromatic`'s `CursorLine` gray `#303030` while preserving syntax foreground colors).
4. Executed `./sync.sh` (exit 0). Verification: `cmp -s .vimrc ~/.vimrc` exited 0; `TERM=xterm-256color vim -N -es -u ~/.vimrc` reported `&colorcolumn = 80,120`, `ColorColumn` `ctermbg = 236`, `ctermfg = NONE`, `guibg = #303030`, `guifg = NONE`.

## 2026-12-13 — OpenClaw: no scheduled work

1. The operator: "there is nothing I expect to be run periodically, they should all be running on demand to completion." Read-only queries of `~/.openclaw/state/openclaw.sqlite` found 54 system-owned jobs, 42 of them enabled: a weekly `skill-collection-review-<agent>` for each of the 52 agents (40 enabled; source: `skills.workshop.autonomous.mode` `auto`), the nightly `Memory Dreaming Promotion` of memory-core and the 30-minute `heartbeat-main`. From 2026-10-17 to 2026-11-11 they ran 110 skill reviews (49 failed), 25 memory promotions and 64 skipped heartbeats.
2. With the gateway stopped, the OpenClaw CLI set four keys in `~/.openclaw/openclaw.json`, each after a dry run: `cron.enabled` `false`, `skills.workshop.autonomous.mode` `"off"`, `plugins.entries.memory-core.config.dreaming.enabled` `false`, `agents.defaults.heartbeat.every` `"0m"`. A diff against the backup shows no other change.
3. da565d8 on `centos`: the redacted snapshot (`bin/snapshot-openclaw`; it redacted `gateway.auth.token`) and `openclaw/NOTES.md` item 11; merge 054d1b5 into `centos_xps_9700`. The commit went through a separate worktree of `centos`, because another session had committed to `centos_xps_9700` at 18:18. Not pushed.
4. Open: the agent roster. 27 agents belong to the first pipeline, whose project `~/Projects/llm_serving` no longer exists; 9 agents have no project; 16 agents use OpenAI models, which the operator no longer uses.

## 2026-12-13 — tmux: copy-mode viewer of the current pane (prefix + S)

1. Request: the operator reads Claude Code answers in tmux and types replies that address several points; scrolling up puts the pane into copy mode, which takes the keyboard from Claude Code. Goal: a scrolled view of a pane's history while the pane keeps receiving input.
2. Finding: every duplicate view of a pane (a second client, a session group of `new-session -t`, `link-window`) shows the same pane and therefore its copy mode. Test on a private server with two grouped sessions: both report pane `%0`; after `copy-mode` through one, the other reports `pane_in_mode=1`; text sent through it does not reach the shell.
3. Change: 9f782f3 on `centos`, merge 054d1b5 into `centos_xps_9700`. `.tmux.conf` binds `prefix + S` to `split-window -v -b`, `copy-mode -s '{last}'`, a hook `pane-mode-changed` on the new pane only that kills it once it leaves copy mode, and `last-pane`. It also drops `select-pane` from the copy-mode-vi `WheelUpPane` and `WheelDownPane` defaults, so the wheel scrolls a pane in copy mode without moving the keyboard to it. The split is vertical because the operator's Claude Code pane measured 106x51: the viewer keeps the full width, and Claude Code's lines keep their layout.
4. Tests on a private socket, one client attached through `script(1)`: after `prefix + S` the source pane holds the keyboard and no mode, and the viewer holds a copy of its history (top line `1` of `seq 1 100`); keys typed through the client reach the source; `refresh-from-pane` (`r`) re-copies the source; one wheel-up scrolls the viewer from 0 to 5 lines and moves the keyboard with the default binding, and from 5 to 10 lines without moving it with the new binding; `q` in the viewer removes it. Both split directions pass. The parse check of the file with `source-file -n` prints nothing. Sources and method: `EVIDENCE_INSPIRATION_REFERENCE.md`.
5. `./sync.sh` exited with 0; `~/.tmux.conf` equals `.tmux.conf`. The live server loads it on `prefix + r`.
6. Incident: the same `./sync.sh` ran `bin/sync-openclaw-workspaces` and `bin/sync-openclaw-baseline`, which deployed the roster of fb23411 and bd8291f (PLAN R2) into `~/.openclaw/workspaces` ahead of R3: they overwrote 16 `SOUL.md` and `IDENTITY.md` files and created 36 files in 12 new role directories, `research_merger_claude` among them, which the R2 target roster does not list. The dry run before the sync covered the 22 sync items only. The same session reverted the deployment: it restored the 16 files from git blobs whose SHA-256 equals the pre-sync checksum (12 at 5db9635, 4 under the earlier names `engineer_claude_sonnet_5_5_1` and `reviewer_openai`), writing each file only where its checksum still equaled the deployed one, and it removed the 36 files and the 12 then-empty directories. A checksum comparison of the 154 snapshot files (sync targets and OpenClaw workspace `*.md`) shows `~/.tmux.conf` as the only difference from the pre-sync state.
7. Consequence for R3: until R3 runs, every `./sync.sh` deploys the R2 roster files; `bin/sync-openclaw-workspaces diff` previews them.
8. Not pushed.

## 2026-12-13 — OpenClaw roster for two pipelines: units R2 and R4

1. Decisions of the operator (PLAN.md): the `codex` family leaves `openclaw_pipeline`; current model versions only; no version in agent identifiers; the current roles take the plain identifiers and replace the 21 first-pipeline agents that held their older versions; the other 15 old agents stay, on current models.
2. R2, fb23411 on `centos`: an executor changed `openclaw/gen_roles.py` (families `claude` and `gemini`, plain identifiers, `gemini` on `antigravity/gemini-4-neon-xhigh` with fallback `gemini-4-neon-high`, Fable 5.1 to 5.2, `codex` profile removed), regenerated the role files, removed 26 role directories (16 `*_v2`, 10 `codex` and `fable_5_1`) and renamed `engineer_claude_sonnet_5_5_1` to `engineer_claude_sonnet` and `reviewer_openai` to `reviewer_claude`. The manager then added `research_merger_claude` as the alternate of `research_merger_gemini` and restored the substitute sentence of fault rule 4, because the executor's text left the one-worker merger role without a substitute. Checks: `--config` prints 12 entries; no old identifier, family or model in the generator or the 12 role directories; yapf leaves no diff.
3. R4, live: one batch of 21 `config set` operations moved the kept agents and the defaults to current models (Opus 4.7 and `openai/gpt-6-astra` to `claude-cli/claude-opus-5-5`, Fable 5 to `claude-cli/claude-fable-5-2`, Argon to `antigravity/gemini-4-neon-xhigh`; `agents.defaults.modelPolicy.allow` holds only current Claude and Gemini models); six `config unset` removed old entries of `agents.defaults.models`; the two renamed agents received new entries with copies of their workspaces, and `openclaw agents delete` moved the old ones to the trash; `openclaw models auth logout --agent main --yes` removed the OpenAI login. The Antigravity CLI no longer lists `gemini-4-argon-high` or `gemini-3.8-flash` (`agy models`). bd8291f on `centos`: the identity files of the kept agents name their new models. Merge 054d1b5 into `centos_xps_9700`. Not pushed.

## 2026-12-13 — OpenClaw roster for two pipelines: units R3, R5, R6 and R7

1. R3: `openclaw agents delete --force` moved the 37 agents to the trash (21 first-pipeline agents of the current roles, 16 `*_v2` agents); `openclaw config set agents.entries.<id> ... --replace` created the 12 generated agents. Two obstacles, recorded in `openclaw/NOTES.md` restore item 7: OpenClaw validates an `antigravity/*` model in the target agent's workspace ("AGY inventory acquisition failed" until `./sync.sh` created the workspaces; the sync wrote 40 of 52 role files and the baseline into 27 `AGENTS.md`); and a completed row of `agent_deletion_journal` fenced the 11 reused identifiers ("agent database is unavailable while agent researcher_claude is deleted") until `openclaw agents add` consumed each row. Checks: 27 agents, no `*_v2`; the live entries equal `gen_roles.py --config`; `openclaw config validate` passes.
2. R5: one `openclaw agent --local` turn per model, without starting the gateway: `researcher_claude` and `main` replied as `claude-cli/claude-opus-5-5`, `designer_claude` as `claude-cli/claude-fable-5-2` (absent from the catalogs of OpenClaw 2026.10.4 and 2026.12.10; the Claude CLI accepts the identifier) and `researcher_gemini` as `antigravity/gemini-4-neon-xhigh`.
3. R6, in `~/Projects/openclaw_pipeline` (a repository without commits): an executor moved the tools and documents to two families and the 12 identifiers, deleted `tools/openai_automations.sh` and the skill-review toggle of `tools/run_pipeline.sh`, removed the two OpenAI checks of `tools/preflight.sh` and the OpenAI window logic of `tools/window_status.py`, and kept the evidence of the former `codex` family in the past tense. Checks: 2 unit tests pass; `bash -n` passes; yapf leaves no diff; no `_v2`, `fable_5_1`, `codex` or `openai` under `tools/`.
4. R7: efe9d60 on `centos` (redacted snapshot without secret-like strings; `openclaw/NOTES.md` items on the roster and restore item 7), merge 054d1b5 into `centos_xps_9700`. Two disabled skill entries, `openai-whisper` and `openai-whisper-api`, remain in the configuration. Not pushed.
5. Open, for the operator: no preflight check guards `cron.enabled`; `tools/preflight.sh` line 27 and `INSTR.md` readiness item 1 advise `openclaw gateway restart`, which `openclaw/NOTES.md` forbids on this host; `tools/token_spend.py` matches no `plan_critique` step. The last two predate this work.

## 2026-12-13 — Rebase onto GitHub: the consolidation of 2026-12-09 enters both branches

1. Request (owner): "pull, rebase and fix conflicts please then push". GitHub held 13 commits on `centos` and 15 on `centos_xps_9700` from the mac (the two entries of 2026-12-09); this clone held 9 and 35 (8 of them merges) that GitHub lacked. The session of the OpenClaw roster made no commit during the rebase. The local branches `backup/2026-12-13-pre-rebase/centos` (b751eba) and `backup/2026-12-13-pre-rebase/centos_xps_9700` (3c43fd8) keep the former heads and stay unpushed.
2. `centos` on GitHub's c7b28fb. Two commits drop out, because GitHub's branch already holds their content: 1746cbb (8044d09 and d44ecdb) and 8282777 (39ab73f). The resolutions follow f8d2ea5, under which each agent's `cwd` comes from `~/.openclaw/openclaw.json` and the snapshot redacts every `cwd`: the merged `gen_roles.py` regenerates the 12 generated role directories; the 27 files of deleted roles go; `engineer_claude_sonnet`, `engineer_claude`, `engineer_gemini` and `reviewer_claude` keep their new names and models with the generic working-directory line; `openclaw/openclaw.json` equals the snapshot of b751eba with every `cwd` redacted, byte for byte the output of the merged `bin/snapshot-openclaw` on the live configuration; `openclaw/NOTES.md` takes GitHub's lines for the snapshot and for restore items 6 and 8, and the local lines for the workspaces, the generator and restore item 7, each with `--config <working directory>`.
3. `centos_xps_9700` on GitHub's 032dc3e: one merge of the new `centos` (054d1b5) replaces the 8 local merges, which held no manual resolution, and the 18 commits of this branch alone follow in their order. `WORKLOG.md` and `EVIDENCE_INSPIRATION_REFERENCE.md` conflicted where both sides appended; the resolution orders the entries by date. `PLAN.md` keeps the AppIndicator plan of 2026-12-11, because GitHub's four-settings plan is complete and recorded above.
4. Checks: no conflict marker; `.claude/settings.json`, `.claude/keybindings.json` and `openclaw/openclaw.json` parse; every tracked shell script passes `bash -n`; `gen_roles.py` regenerates without a difference, and `--config <directory>` prints 12 entries; each section of `.claude/CLAUDE.md` appears once; `WORKLOG.md` holds its entries once each, in date order; each new head differs from its former head only in the paths of GitHub's commits (16 for `centos`, 15 for `centos_xps_9700`, outside `openclaw/workspaces`).
5. Scan of the content that each branch publishes for the first time: no credential pattern, MAC address or personal name; e-mail patterns only in two GNOME extension identifiers; IPv4 addresses only in the private range of MikroTik's default network and in a snap version string. Eight mentions of local project names in `WORKLOG.md` and `PLAN.md` of `centos_xps_9700` stay, because the rule of 2026-12-09 covers `centos`, `master` and `mac`.
6. The fourth encrypted OpenWrt backup (2f69e21) becomes public under the owner's decision of 2026-12-07 that the passphrase stays.
7. Commit references in this file and in `PLAN.md` name the rebased commits: 1f27c6a → 348f487, d3ed142 → 8aeccca, 74a4c24 → da565d8, b2f94f9 → fb23411, 5c246a5 → bd8291f, b2b77a8 → 9f782f3, b751eba → efe9d60, 5951ec0 → 5db9635, and the merges 6ebf34d, 522344d, a25083f, 4a93561, 9d8d4ef, c6054ba, 1084bcc and 7cdacbb → 054d1b5. The references to 1746cbb and 8282777 stay; item 2 names their counterparts.
8. Pushed: `centos` c7b28fb..efe9d60, and `centos_xps_9700` up to the commit that adds this entry.
9. The next `./sync.sh` on this machine changes three deployed files: `~/.claude/settings.json` loses the `autoMode` block (51566bc) and gains `attribution`; `~/.claude/CLAUDE.md` loses rule 0 and gains the sections "Working standard" and "Security"; `~/.codex/config.toml` leaves the sync set and keeps its content.

## 2026-12-14 — The prompt without the Working standard, maximum effort for every session, the sync after live-1

1. Requests (owner): "ask me first" must not reach headless agents, and the section "Working standard" is no longer necessary; the section "Security" stays, because the prompt holds no similar rule; rule 0 stays removed; "max for all agents, use opus5-5 as default, best coding agent for agy"; the scrapped project of a Slack bot leaves no residue.
2. ea1e562 on `centos` removes the section "Working standard" from `.claude/CLAUDE.md`.
3. d96983b on `centos`: `.claude/settings.json` sets `CLAUDE_CODE_EFFORT_LEVEL` to `max` in `env` and drops the top-level `effortLevel` and the per-model `xhigh` levels of `claude-opus-5-5`, `claude-fable-5-2` and `claude-fable-5-1`; `"model": "opus"` stays and resolves to Opus 5.5. The documentation admits `max` only through the variable, which precedes every other effort source, subagents included (`EVIDENCE_INSPIRATION_REFERENCE.md`).
4. agy keeps `Gemini 4 Neon (XHigh)` in `~/.gemini/antigravity-cli/settings.json`, which the repository does not track. agy 1.5.30 lists Gemini 4 Neon and Gemini 4 Hydrogen up to XHigh, Gemini 4 Carbon up to High, and Claude Opus 5.5 and Sonnet 5.5 up to High; no model offers Max. Secondary reports place Neon above Carbon on FrontierCode 2.0 (46.2 % against 40 %); none covers Hydrogen.
5. Residues of the Slack bot: its directory, systemd unit, processes, transcripts, crontab entry, GitHub repository and every mention in both branches were already gone. The session removed the project record (no MCP server, allowed tool or secret) and the `githubRepoPaths` entry from `~/.claude.json`, which the repository does not track, and verified that the rest of that file kept its content; the sync removed the `autoMode` block from `~/.claude/settings.json`. Commits before 51566bc keep the block in public history: a repository name, paths and the names of two token variables, no token.
6. Merge 0564112 into `centos_xps_9700`. Preconditions: live-1 finished (owner), and no `claude -p` or `agy` process ran. `./sync.sh` exited with 0 and changed 52 of 192 checked files: `~/.claude/CLAUDE.md`, `~/.claude/settings.json`, `~/.claude/keybindings.json`, `~/.codex/AGENTS.md`, `~/.gemini/config/rules/GEMINI.md`, `~/.vimrc`, 19 OpenClaw role files and the baseline in 27 workspace `AGENTS.md` files; no file vanished.
7. Checks: every sync target equals its repository copy; the deployed settings hold `CLAUDE_CODE_EFFORT_LEVEL` `max`, no `autoMode` and no `effortLevel`; the deployed prompt holds "Security" and neither "Working standard" nor rule 0; no OpenClaw `AGENTS.md` holds "Working standard"; `bin/sync-openclaw-workspaces diff` reports no difference; no deployed file names the Slack bot.
8. Pushed (owner): `centos` efe9d60..d96983b, and `centos_xps_9700` up to the commit that adds this entry.

## 2026-12-14 — OpenVPN plugin for NetworkManager

1. Request (owner): add an OpenVPN profile (`.ovpn`) to the VPN list of GNOME Settings and to the system menu of the top bar.
2. Finding: NetworkManager 1.58.0 held one VPN plugin, libreswan (`/usr/lib/NetworkManager/VPN/`). `nmcli connection import` and the "Import from file…" entry of GNOME Settings both delegate to the plugin of the profile's type (nmcli(1)).
3. Change: `init.sh` installs `NetworkManager-openvpn-gnome` (EPEL, 1:1.12.5-1.el10_2). It requires `NetworkManager-openvpn`, which requires `openvpn`, and it ships `libnm-gtk4-vpn-plugin-openvpn-editor.so`, the editor that GNOME Settings 47, a GTK 4 program, loads. `README.md` lists the package. Branch `centos_xps_9700`, under the rule for changes of this box; `centos` takes the line if every CentOS machine needs it.
4. Check: `bash -n init.sh` passes. Not pushed.
5. Open, for the owner: `sudo dnf install -y NetworkManager-openvpn-gnome` (sudo asks for a password), one logout, the import and the credentials. The running GNOME Shell holds no inotify watch on `/usr/lib/NetworkManager/VPN`, so the logout of the provider's guide stays in the procedure. The profile and its credentials stay out of the repository; NetworkManager stores the profile under `/etc/NetworkManager/system-connections/`. Under the design of `dns/README.md`, DNS stays on DNS over TLS to Cloudflare while the VPN connection runs.

## 2026-12-14 — OpenVPN profile: the missing username

1. Report (owner): the connection asked for a password and failed with the OpenVPN password from the provider's account page.
2. Finding: the import set `connection-type=password` and `password-flags=1` and wrote no `username`; the password prompt of GNOME Shell asks for no username. The server completed the TLS handshake (`Peer Connection Initiated`) and answered `AUTH: Received control message: AUTH_FAILED`. The import wrote the inline CA certificate and tls-crypt key to `~/.local/share/networkmanagement/certificates/nm-openvpn/`.
3. Change, outside the repository: `nmcli connection modify` sets `username` and stores the password in the profile (`password-flags=0`), as the profile `wg-US-CA-515-ipv4` stores its private key (`wireguard.private-key-flags` 0).
4. Check: `nmcli connection up` succeeded in 1.7 s, and OpenVPN logged `Initialization Sequence Completed`. The route to 1.1.1.1 led through `tun0`, name resolution worked, and Cloudflare's trace endpoint reported `loc=DE`. `nmcli connection down` restored the previous state.
5. OpenVPN 2.7.10 logs `DCO version: N/A`: kernel 6.12.0-292.el10 ships `wireguard.ko` and no `ovpn` module, so OpenVPN's data channel runs in user space.

## 2026-12-15 — WireGuard DE-523 and OpenVPN TCP US-NY-546: file check

1. Request (owner): commands to import `wg-DE-523.conf` and `us-ny-546.protonvpn.tcp.ovpn`, and a check of both files. The owner had deleted the profile `de-523.protonvpn.udp`; its CA certificate and tls-crypt key stay in `~/.local/share/networkmanagement/certificates/nm-openvpn/`.
2. `wg-DE-523.conf` needs no edit. Its active `Endpoint` is IPv4, and its IPv6 `Endpoint` line is commented out, unlike `wg-US-CA-515.conf`, which `dns/INSTR.md` step 12 corrects. `AllowedIPs = 0.0.0.0/0, ::/0` with an IPv6 tunnel address carries IPv6 through the tunnel. `net.ipv4.conf.all.src_valid_mark` is 1. The file holds the private key with mode 0644.
3. `us-ny-546.protonvpn.tcp.ovpn` needs no edit. An in-memory import of a renamed copy (`nmcli connection import --temporary`, deleted afterwards with its two certificate files) succeeded without a warning, set `proto-tcp=yes` and three remotes, and dropped `script-security 2` and the `up` and `down` lines, whose script `/etc/openvpn/update-resolv-conf` does not exist on this machine. The import again wrote no `username`.
4. The OpenVPN tunnel of 2026-12-14 received IPv4 only: the helper configured `tun0` with an IPv4 address alone, and NetworkManager made it the default for IPv4 routing alone. On a network with IPv6 internet access, IPv6 traffic bypasses such a tunnel. The current Wi-Fi network has no global IPv6 address, and `curl -6` fails.
5. Commands handed to the owner: `chmod 600` on the WireGuard files; `nmcli connection import` of both files; `connection.autoconnect no` on `wg-DE-523`; `username`, `password-flags=0` and the password on `us-ny-546.protonvpn.tcp`; removal of the two leftover certificate files.

## 2026-12-15 — Port forwarding after reconnects; Secure Core

1. Questions (owner): whether a forwarded port that changes at every reconnect loses its benefit; whether to add Secure Core meanwhile; whether Secure Core is open source.
2. Provider statements: the port "usually changes when you reconnect", and the torrent client needs the new port each time; a mapping lasts 60 seconds unless `natpmpc` renews it every 45 seconds through 10.2.0.1; port forwarding needs a P2P server, a WireGuard file generated with NAT-PMP, and no Moderate NAT.
3. State of this machine: `natpmpc` is not installed (EPEL offers `libnatpmp` 20230423, the version the provider requires); qBittorrent listens on the fixed port 51820, binds to `wg-US-CA-515`, has the Web UI disabled, and its logs record no NAT-PMP mapping.
4. Secure Core routes through a provider-owned server in Iceland, Switzerland or Sweden. No fetched provider page states support for P2P, port forwarding or manual configuration files on Secure Core. The provider publishes the source code of its apps; its GitHub organization shows no server or Secure Core repository.
5. Open, for the owner: a new Germany file from a P2P server with NAT-PMP on; on request, a renewal service that sets qBittorrent's listening port through its Web API.

## 2026-12-15 — Profile wg-DE-472; libnatpmp in the package set

1. Request (owner): the owner replaced the Germany file by `wg-DE-472.conf`, generated with NAT-PMP on and Moderate NAT off, and asked for libnatpmp.
2. File check: the active `Endpoint` is IPv4 and the IPv6 `Endpoint` line is commented out; `chmod 600` closed the mode 0644 of the private key.
3. `nmcli connection import` created the profile `wg-DE-472` (interface `wg-DE-472`); `connection.autoconnect no` follows `wg-US-CA-515-ipv4`; the profile is inactive.
4. `init.sh` and `README.md` list `libnatpmp` (EPEL 20230423-6.el10_0, the natpmpc version the provider requires). The install waits for the owner (sudo asks for a password).
5. Open: a measurement of the forwarded port across renewals through `wg-DE-472`; qBittorrent still binds to `wg-US-CA-515`.

## 2026-12-15 — wg-DE-472: no traffic through the tunnel

1. Report (owner): the internet connection stopped while `wg-DE-472` was active. qBittorrent's interface list lacked `wg-DE-472`, because that interface exists only while its tunnel runs.
2. Test 1, 8 seconds each: `wg-DE-472` answered no ping to 10.2.0.1, received 30 packets and sent 164; `wg-US-CA-515-ipv4` answered 7 of 8 pings and received 11 MB, because qBittorrent, bound to `wg-US-CA-515`, resumed transfers during the test.
3. Test 2 on `wg-DE-472`: ICMP to 1.1.1.1, HTTPS over IPv4 and over IPv6, DNS, and NAT-PMP to 10.2.0.1 all timed out; the tunnel received 0 bytes.
4. Conclusion: the fault lies with the server DE#472 or the key of the new file, not with this machine or its network. The provider's server list API refused the request without an `x-pm-appversion` header; the session sent none.
5. Each test ended with `nmcli connection down`; the route to 1.1.1.1 leads through `wlp0s20f3` again. `libnatpmp` 20230423-6.el10_0 is installed.

## 2026-12-15 — wg-DE-391: tunnel and port forwarding work

1. The owner downloaded `wg-DE-391.conf`: IPv4 endpoint, IPv4 tunnel address only, NAT-PMP on, Moderate NAT off. `chmod 600`; import as `wg-DE-391`; `connection.autoconnect no`.
2. Test of about 30 seconds: 5 of 5 pings to 10.2.0.1; HTTPS over IPv4 exits with `loc=DE`; DNS answers while the resolver keeps only Cloudflare over TLS; the tunnel received 4.2 MB.
3. NAT-PMP: `natpmpc -a 1 0 udp|tcp 60 -g 10.2.0.1` mapped public port 42802 for UDP and TCP at 08:20:35, and again 42802 at 08:20:40: a renewal keeps the port.
4. IPv6: the import set `ipv6.method disabled` and routes no IPv6 into the tunnel, so on a network with IPv6 internet access IPv6 traffic bypasses it. A file with an IPv6 tunnel address, as `wg-DE-472.conf` had, routes `::/0` through the tunnel.
5. The test ended with `nmcli connection down`. `wg-DE-472` stays inactive and unusable.

## 2026-12-15 — wg-DE-772: IPv4 and port forwarding work, IPv6 gets no answer

1. The owner deleted `wg-DE-472` and downloaded `wg-DE-772.conf`: IPv4 endpoint, IPv4 and IPv6 tunnel addresses, NAT-PMP on, Moderate NAT off. `chmod 600`; import as `wg-DE-772`; `connection.autoconnect no`.
2. The gateway 10.2.0.1 answered first after 6.1 seconds (after 7 attempts in a second run). HTTPS over IPv4 exits with `loc=DE`. NAT-PMP mapped port 60612 for UDP and TCP at 08:25:58, and again at 08:26:04.
3. IPv6: `ipv6.method manual` with `2a07:b944::2:2/128`; the route to 2606:4700:4700::1111 leads into the tunnel (table 52030). Neither the provider's IPv6 DNS server 2a07:b944::2:1 nor 2606:4700:4700::1111 answered ping or HTTPS. IPv6 traffic therefore stays in the tunnel and fails; it does not bypass the tunnel. firewalld is active.
4. Open: whether IPv6 fails at the server or on this machine. The same test through `wg-US-CA-515-ipv4` separates the two.

## 2026-12-15 — wg-DE-772-ipv4 replaces wg-DE-391

1. Request (owner): a DE-772 profile named like `wg-US-CA-515-ipv4`, instead of keeping `wg-DE-391`.
2. The suffix `-ipv4` of `wg-US-CA-515-ipv4` denotes its IPv4 endpoint (`dns/INSTR.md` step 12); that profile carries IPv6 inside the tunnel (`ipv6.method manual`, `2a07:b944::2:2/128`). `wg-DE-772` already matched it: IPv4 endpoint, IPv6 inside.
3. `nmcli connection modify` renamed `wg-DE-772` to `wg-DE-772-ipv4`. The interface keeps the name `wg-DE-772`, as `wg-US-CA-515-ipv4` keeps `wg-US-CA-515`. `nmcli connection delete` removed `wg-DE-391`; `~/Downloads/wg-DE-391.conf` and its key at the provider remain.
4. Functions of `wg-DE-772-ipv4`, measured on 2026-12-15: IPv4 traffic; port forwarding with the port kept across renewals, which the provider offers on P2P servers only; IPv6 routed into the tunnel without an answer.

## 2026-12-15 — wg-DE-772: profile with the IPv6 endpoint

1. Request (owner): an IPv6 counterpart of `wg-DE-772-ipv4`, named without the suffix, as `wg-US-CA-515` stands beside `wg-US-CA-515-ipv4`.
2. `~/Downloads/wg-DE-772-ipv6/wg-DE-772.conf` (directory mode 700, file mode 600) is a copy of `wg-DE-772.conf` with the IPv4 `Endpoint` commented out and the IPv6 `Endpoint` active. A check before the import required one active IPv6 `Endpoint` line and no active IPv4 one.
3. `nmcli connection import` created `wg-DE-772` (interface `wg-DE-772`, IPv6 endpoint); `connection.autoconnect no`. The import activated the tunnel, and `nmcli connection down` ended it at once.
4. Untested: the current Wi-Fi network has no IPv6 internet access, so `wg-DE-772` cannot reach its endpoint here, the failure that `dns/README.md` records for `wg-US-CA-515`.

## 2026-12-15 — Port forwarding: state of the parts

1. Question (owner): how port forwarding works on this machine.
2. In place: `wg-DE-772-ipv4` connected; `libnatpmp` installed; qBittorrent binds to `wg-DE-772` (`Session\Interface`), and its UPnP / NAT-PMP option is off (`PortForwardingEnabled=false`).
3. Missing: no process renews the mapping, and qBittorrent listens on 51820 (`Session\Port`) instead of the mapped port, so no incoming connection reaches qBittorrent.
4. Measurement: the mapping of 08:26:04 (port 60612) lapsed without renewal; a request at 09:20:20 received port 56259. Earlier renewals 5 to 6 seconds apart kept the port.

## 2026-12-15 — Push of centos_xps_9700

1. Request (owner): push `centos_xps_9700`; `centos` stays unpushed.
2. Checks before the push: a fetch of origin; `centos_xps_9700` 13 commits ahead and 0 behind; no uncommitted change; no active hook. The scan of the 256 added lines found no credential, private key, token, e-mail address, MAC address, LAN address or personal name; IPv4 addresses only 10.2.0.1, 1.1.1.1 and 0.0.0.0/0; 8 home paths, all in e7f2ce9.
3. `centos` keeps e7f2ce9 unpushed: `openclaw/workspaces/pair_manager/SOUL.md` names the path of another project twice, against the rule of 2026-12-09 for `centos`, `master` and `mac`. `centos_xps_9700` holds the commit through the merge afdd00e, which that rule permits.
4. Pushed (owner): `centos_xps_9700` up to the commit that adds this entry.
