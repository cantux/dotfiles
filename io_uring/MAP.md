# MAP

Root of this work: `~/Projects/dotfiles`, branch `centos_xps_9700`, derived
from `centos`. This directory holds the sysctl file, its installer, and the
documentation.

## Components

| Path (repo-relative) | Role |
|---|---|
| `io_uring/90-dotfiles-io-uring.conf` | The two sysctl lines: ring group 1000, value 1. |
| `io_uring/install.sh` | Copies the file to `/etc/sysctl.d/`, loads it, prints both values; `--undo` removes the file and restores 2 and -1. |
| `io_uring/README.md` | Entry point. |
| `io_uring/ARCH.md` | Terms, mechanism, setting, invariants, trade-offs, limits. |
| `io_uring/INSTR.md` | Install, verify, undo, debug. |
| `io_uring/WORKLOG.md` | Chronological record. |
| `io_uring/EVIDENCE_INSPIRATION_REFERENCE.md` | Sources and method. |
| `README.md`, section "Dell XPS 17 9700: io_uring" | Points here. |

## Live locations

| Path | Created by |
|---|---|
| `/etc/sysctl.d/90-dotfiles-io-uring.conf` | `install.sh` (copy of the file) |
| `/proc/sys/kernel/io_uring_disabled`, `/proc/sys/kernel/io_uring_group` | the kernel; `install.sh` writes them through `sysctl -p` |

## Consumer

`~/Projects/VCLN/beejxx/ping_pong_learning_claude/`, lecture L6, which builds
a transport on `io_uring_setup(2)` and `io_uring_enter(2)`.

## Branch relation

The setting names group 1000 of this machine and serves labs that run on it,
so it lives on `centos_xps_9700` only. A change for every CentOS machine goes
to `centos`; `centos_xps_9700` then merges `centos`.
