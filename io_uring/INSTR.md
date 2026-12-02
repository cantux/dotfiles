# INSTR

## Install

1. Run `~/Projects/dotfiles/io_uring/install.sh`. It asks for the sudo
   password, then:
   1. copies `90-dotfiles-io-uring.conf` to `/etc/sysctl.d/` with mode 0644;
   2. loads the file with `sysctl -p`;
   3. prints both values.

A repeated run leaves the system as the first run left it.

## Verify

1. `sysctl kernel.io_uring_disabled kernel.io_uring_group` prints 1 and 1000.
2. The probe below calls `io_uring_setup(2)` (system call 425 on x86-64) with
   4 entries and a zeroed 120-byte `struct io_uring_params`:

       python3 -c 'import ctypes, os; libc = ctypes.CDLL(None, use_errno=True); buf = ctypes.create_string_buffer(120); fd = libc.syscall(425, 4, buf); print("io_uring_setup:", ("descriptor %d" % fd) if fd >= 0 else os.strerror(ctypes.get_errno()))'

   Before the install it prints `io_uring_setup: Operation not permitted`
   (recorded 2026-12-02). After the install the expected line is
   `io_uring_setup: descriptor 3`, the first free descriptor of a process
   that holds the three standard ones; WORKLOG.md records the observed
   line.
3. After the next reboot, step 1 prints the same two values.

## Undo

1. Run `~/Projects/dotfiles/io_uring/install.sh --undo`. It removes the file
   and writes 2 and -1.
2. The probe of Verify step 2 prints `Operation not permitted` again.

## Debug

1. Values 1 and 1000, probe still prints `Operation not permitted`: `id -G`
   of the calling process must list 1000.
2. Values differ after a reboot: `ls /etc/sysctl.d/` must list
   `90-dotfiles-io-uring.conf`; `journalctl -b -u systemd-sysctl` shows load
   errors; `sudo sysctl --system` reloads every file.
3. Another file sets either key later in lexicographic order:
   `grep -rl io_uring_ /etc/sysctl.d /usr/lib/sysctl.d /run/sysctl.d /etc/sysctl.conf`
   lists every file that names one.

## Checks of the files in this directory

1. `bash -n io_uring/install.sh` prints nothing.
2. `git ls-files -s io_uring/install.sh` begins with `100755`.
