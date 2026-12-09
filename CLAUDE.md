# System config changes

If there is any change to be made at the environment,
it should first be made at the ~/Projects/dotfiles directory.
Each machine has a corresponding branch at the dotfiles project: macOS uses mac, CentOS Stream 10 uses centos.

Branch centos_xps_9700 derives from centos and holds the configuration specific to the Dell XPS 17 9700 (`cat /sys/class/dmi/id/product_name` prints `XPS 17 9700`).
On that machine, make changes on centos_xps_9700; make a change that every CentOS machine needs on centos, then merge centos into centos_xps_9700.

Branch master holds both OSes behind OS switches: bash `$OS` (`mac`|`linux`, set at the top of `.bashrc`, `sync.sh`, `init.sh`), vim `has('mac')`, tmux `if-shell` on `uname`.
Branch mac is master flattened to macOS, with no switches.
Merge centos into master to bring CentOS changes over; port a change made on mac to master with `git cherry-pick -x`; merge master into mac to pull. Never merge mac into master: its flatten commit would strip the switches.
