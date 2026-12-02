# EVIDENCE, INSPIRATION, REFERENCE

## Primary sources (checked on this machine, 2026-12-02)

1. CentOS Stream 10 kernel source, release 6.12.0-264.el10, at `~/src/linux`
   (`Makefile.rhelver:15`, `RHEL_RELEASE = 264`):
   - `io_uring/io_uring.c:158-159`: `sysctl_io_uring_disabled = 2`,
     `sysctl_io_uring_group = -1`;
   - `io_uring/io_uring.c:162-179`: the sysctl table; `io_uring_disabled`
     uses `proc_dointvec_minmax` with bounds 0 and 2;
   - `io_uring/io_uring.c:3829-3848`: `io_uring_allowed()`;
   - `io_uring/io_uring.c:3851-3858`: `io_uring_setup` returns `-EPERM` when
     `io_uring_allowed()` fails;
   - `kernel/groups.c:227-235`: `in_group_p()` compares the file-system group
     id, then searches the supplementary groups.
2. The same tree, `Documentation/admin-guide/sysctl/kernel.rst:496-523`: the
   meaning of the values 0, 1, and 2 of `io_uring_disabled`, and of
   `io_uring_group` ("If io_uring_group is set to -1 (the default), only
   processes with the CAP_SYS_ADMIN capability may create io_uring
   instances").
3. sysctl.d(5), systemd 257-35.el10: "All configuration files are sorted by
   their filename in lexicographic order"; the file with the
   lexicographically latest name takes precedence.
4. `/usr/include/asm/unistd_64.h:341`: `__NR_io_uring_setup` is 425.
5. `/usr/include/linux/io_uring.h`, kernel-headers 6.12.0-284.el10:
   `sizeof(struct io_uring_params)` is 120 (a C program that prints the size,
   compiled with gcc 14.4.1).

## Method

1. Running values: `sysctl kernel.io_uring_disabled kernel.io_uring_group`.
2. Behaviour: the probe of INSTR.md, Verify step 2, which calls system call
   425 with 4 entries and a zeroed parameter block and prints the descriptor
   or the error text.
3. Absence of another source of the setting: `grep -rl` for both key names
   over `/etc/sysctl.d`, `/usr/lib/sysctl.d`, `/run/sysctl.d`, and
   `/etc/sysctl.conf` listed no file; `/proc/cmdline` holds no sysctl
   parameter.
4. Release drift: the cited lines come from release 264; the running kernel
   is release 284 (`uname -r`). The probe measures the running kernel, so the
   conclusion does not rest on the line numbers.

## Inspirations

1. `windows_partition/` of this repository: a feature directory with an
   install script, an `--undo` path, and its own document set on
   `centos_xps_9700`.
2. `dns/` of this repository: the file name pattern
   `/etc/sysctl.d/90-dotfiles-<name>.conf`.

## Not examined

1. The distribution's reason for the compiled value 2. No source for it was
   read; ARCH.md states only what the source tree and the running kernel
   show.
2. SELinux policy for io_uring. `getenforce` printed `Permissive` on
   2026-12-02.
