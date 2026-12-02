# ARCH

## Terms

- *Ring*: an io_uring instance, which `io_uring_setup(2)` creates.
- *Admission check*: the kernel function `io_uring_allowed()`, which
  `io_uring_setup(2)` calls before it creates a ring.
- *Ring group*: the group whose numeric id `kernel.io_uring_group` holds.
- *Source tree*: `~/src/linux`, CentOS Stream 10 kernel 6.12.0-264.el10. The
  running kernel on 2026-12-02 is 6.12.0-284.el10.

## Mechanism

1. The kernel holds two integers, `sysctl_io_uring_disabled` and
   `sysctl_io_uring_group`. The source tree compiles them as 2 and -1
   (`io_uring/io_uring.c:158-159`). The running kernel showed 2 and -1 on
   2026-12-02, and no file under `/etc/sysctl.d`, `/usr/lib/sysctl.d`,
   `/run/sysctl.d`, or `/etc/sysctl.conf` names either key.
2. `Documentation/admin-guide/sysctl/kernel.rst:503-504` of the same tree
   names 0 as the default. The compiled value of this distribution differs
   from that text.
3. `io_uring_setup(2)` returns `-EPERM` when the admission check fails
   (`io_uring.c:3851-3858`). The admission check (`io_uring.c:3829-3848`)
   decides in this order:
   1. value 2: deny;
   2. value 0, or the caller holds `CAP_SYS_ADMIN`: admit;
   3. value 1: admit when the ring group is a valid id and
      `in_group_p()` holds for it.
4. `in_group_p()` (`kernel/groups.c:227-235`) holds when the group equals the
   caller's file-system group id or occurs in its supplementary groups.
5. The check guards creation only: "Existing io_uring instances can still be
   used" (`kernel.rst:507`, `:510-511`).
6. `proc_dointvec_minmax` bounds `io_uring_disabled` to 0–2
   (`io_uring.c:163-171`).

## Setting

1. `kernel.io_uring_group = 1000` and `kernel.io_uring_disabled = 1`. The
   owner's processes carry group 1000 (`id -g` prints 1000, group `ctuk`) and
   create rings. Every other unprivileged process still receives `EPERM`.
2. The file `/etc/sysctl.d/90-dotfiles-io-uring.conf` holds both lines.
   `systemd-sysctl` loads it at boot; `install.sh` loads it at once with
   `sysctl -p`. sysctl.d(5) applies files in lexicographic order of their
   names, and no other file names these keys, so the order is immaterial
   here.

## Invariants

1. A process outside group 1000 and without `CAP_SYS_ADMIN` cannot create a
   ring.
2. `install.sh --undo` removes the file and restores 2 and -1, the state at
   boot.
3. A repeated `install.sh` run leaves the system as the first run left it.

## Trade-offs

| Alternative | Effect | Reason against it |
|---|---|---|
| Value 0 | Every process of every user creates rings | The consumer needs rings in the owner's processes only; `kernel.rst:499-500` states that disabling "shrinks the kernel's attack surface" |
| Value 1 with a dedicated group, no membership | Only a process started under that group creates rings | Each lab command would need `sg`; a supplementary membership would give the group to every process of the owner, which equals this setting |
| `sysctl -w` in each session | No file; the value returns to 2 at reboot | The owner chose a persistent setting on 2026-12-02 |

## Limits

1. The setting admits every process of group 1000, not only the lab
   programs.
2. The kernel resolves the ring group in the initial user namespace
   (`make_kgid(&init_user_ns, …)`, `io_uring.c:3840`). A process whose
   group id in that namespace is not 1000 receives `EPERM`.
3. The cited lines come from release 264 of the source tree; the running
   kernel is release 284. INSTR.md verifies the behaviour on the running
   kernel with a probe.
