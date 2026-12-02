# WORKLOG

2026-12-02

1. Need: the lecture series under
   `~/Projects/VCLN/beejxx/ping_pong_learning_claude/` builds a transport on
   `io_uring_setup(2)`. The transports named `io_uring` in that tree run on
   epoll, because ring creation fails on this machine
   (`beejxx/EVIDENCE_INSPIRATION_REFERENCE.md:746-754`). The owner chose a
   persistent setting through this repository over a per-session `sysctl -w`.
2. Observed state before any change: `sysctl kernel.io_uring_disabled
   kernel.io_uring_group` printed 2 and -1; the probe of INSTR.md printed
   `io_uring_setup: Operation not permitted`; `id -g` printed 1000;
   `getenforce` printed `Permissive`; no file under `/etc/sysctl.d`,
   `/usr/lib/sysctl.d`, `/run/sysctl.d`, or `/etc/sysctl.conf` named either
   key.
3. Read the admission check in the source tree of release 264
   (`io_uring/io_uring.c:158-159`, `:3829-3858`; `kernel/groups.c:227-235`)
   and the two keys in `Documentation/admin-guide/sysctl/kernel.rst:496-523`.
   Outcome: value 1 with a ring group admits that group and nobody else
   without `CAP_SYS_ADMIN`.
4. Decision: value 1 with group 1000 (ARCH.md, sections Setting and
   Trade-offs).
5. Created `90-dotfiles-io-uring.conf`, `install.sh` (mode 0755) with
   `--undo`, and the six documents of this directory, in the form of
   `windows_partition/`. Added the section "Dell XPS 17 9700: io_uring" to
   the root `README.md`. The root `WORKLOG.md` and
   `EVIDENCE_INSPIRATION_REFERENCE.md` stay untouched: both are identical on
   `centos` and `centos_xps_9700`, and this change belongs to
   `centos_xps_9700` only.
6. Checks: `bash -n install.sh` printed nothing. `shellcheck` is not
   installed on 2026-12-02, so no shellcheck run exists for this script.
7. Committed on `centos_xps_9700`. No push.
8. Open: the owner runs `install.sh`, which needs the sudo password. The
   observed values and the observed probe line then enter this log.
