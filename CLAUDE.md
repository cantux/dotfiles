# System config changes

If there is any change to be made at the environment,
it should first be made at the ~/Projects/dotfiles directory.
This machine is macOS and has a corresponding branch at the dotfiles project called mac.

Branch mac is master flattened to macOS, with no switches; master holds both OSes behind OS switches, and centos merges into master.
On this machine, make changes on mac. Merge master into mac to pull updates; port a change made on mac to master with `git cherry-pick -x`. Never merge mac into master: its flatten commit would strip the switches.
