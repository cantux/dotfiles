# MAP

Root of this work: `~/Projects/dotfiles`, branch `centos_xps_9700`, derived
from `centos`. This directory holds the installer, its test and the
documentation of the GNOME Shell tray extension.

## Components

| Path (repo-relative) | Role |
|---|---|
| `appindicator/install.sh` | Installs the EPEL package `gnome-shell-extension-appindicator` when `rpm -q` reports it missing, and appends the extension's UUID to the GSettings key `org.gnome.shell enabled-extensions`; `--undo` removes the UUID and the package. |
| `appindicator/test_install.sh` | Runs `install.sh` against stub `gsettings`, `rpm` and `sudo` commands and checks eight edits of the key. |
| `appindicator/README.md` | Entry point. |
| `appindicator/ARCH.md` | Terms, components, invariants, trade-offs. |
| `appindicator/INSTR.md` | Install, verify, test, debug, undo. |
| `appindicator/WORKLOG.md` | Chronological record, including the Steam observations that started the work. |
| `appindicator/EVIDENCE_INSPIRATION_REFERENCE.md` | Sources. |
| `README.md`, section "Dell XPS 17 9700: tray icons (AppIndicator)" | Points here. |
| `PLAN.md` | Units of this work and their states. |

## Live locations

| Path | Created by |
|---|---|
| `/usr/share/gnome-shell/extensions/appindicatorsupport@rgcjonas.gmail.com/` | dnf, package `gnome-shell-extension-appindicator` |
| `/usr/share/glib-2.0/schemas/org.gnome.shell.extensions.appindicator.gschema.xml` | dnf, same package |
| `~/.config/dconf/user`, key `/org/gnome/shell/enabled-extensions` | `install.sh` through `gsettings` |

## Branch relation

`centos` does not contain this topic. A change for every CentOS machine goes to
`centos`; `centos_xps_9700` then merges `centos`.
