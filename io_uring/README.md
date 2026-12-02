# io_uring

The CentOS Stream 10 kernel denies `io_uring_setup(2)` to every process:
`kernel.io_uring_disabled` is 2 at boot. This directory installs
`/etc/sysctl.d/90-dotfiles-io-uring.conf`, which sets the value to 1 and
`kernel.io_uring_group` to 1000, the group `ctuk`. Processes of that group
create rings; all other unprivileged processes still receive `EPERM`.

Install once:

    ~/Projects/dotfiles/io_uring/install.sh

The script asks for the sudo password.

Check: `sysctl kernel.io_uring_disabled kernel.io_uring_group` prints 1 and
1000.
Remove: `install.sh --undo` restores 2 and -1.

Consumer: `~/Projects/VCLN/beejxx/ping_pong_learning_claude/`, lecture L6.

INSTR.md lists the checks and the debugging steps; ARCH.md describes the
mechanism, the alternatives, and the limits.
