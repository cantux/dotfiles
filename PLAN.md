# PLAN

## Goal

Every machine holds the four general settings that only `master` and `mac`
held: no Claude Code attribution in commits and pull requests, an auto-compact
window of 1,000,000 tokens, `ctrl+e` on the footer, and syntax folding in vim.
The agent prompt drops its rule against AI attribution, because the
`attribution` setting enforces that rule for Claude Code.

## Units

| # | Unit | Check that shows it done | State |
|---|---|---|---|
| 1 | The four settings, committed on `centos` | `.claude/settings.json` and `.claude/keybindings.json` equal those of `master`; the `.vimrc` hunk equals the fold hunk of `1c79aeb`; both JSON files parse | done |
| 2 | Rule 0 of "Git & GitHub" out of `.claude/CLAUDE.md`, committed on `centos` | The diff removes that line only; no line of the prompt mentions attribution | open |
| 3 | `centos_xps_9700` and `master` merge `centos`, `mac` merges `master`, the four branches reach GitHub, and `./sync.sh` runs on the mac | Only `WORKLOG.md` conflicts, on `centos_xps_9700`, and its resolution keeps both appended blocks in date order; the merge changes no path that `centos` left unchanged; each remote tip equals its local tip; `cmp` of every deployed file succeeds | open |
