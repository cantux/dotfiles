# PLAN

## OpenClaw roster for two pipelines (2026-12-13)

Goal. The operator runs two pipelines, `openclaw_pipeline` and `pair_pipeline`, on Claude and Gemini models only, with no OpenAI model and no scheduled work. Decisions of 2026-12-13: no job runs on a schedule; the `codex` family leaves `openclaw_pipeline`, so two families remain, `claude` and `gemini`; every agent runs a current model version and old versions leave the configuration; agent identifiers carry no version; the current roles take the plain identifiers, and the 21 first-pipeline agents that held those roles' older versions and the 16 `*_v2` agents are deleted; the other 15 old agents stay, on current models.

Target roster of `openclaw_pipeline` (12): `pipeline_manager`; `researcher_claude`, `researcher_gemini`; `research_merger_gemini` with the alternate `research_merger_claude`, which replaces the former `codex` merger so that the one-worker role keeps a substitute; `designer_claude`, `designer_gemini`; `design_experimenter_evaluator_claude`, `design_experimenter_evaluator_gemini`; `implementor_reviewer_claude`, `implementor_reviewer_gemini`; `implementation_merger_claude`. Models: `claude` on `claude-cli/claude-opus-5-5`, its design roles on `claude-cli/claude-fable-5-2`; `gemini` on `antigravity/gemini-4-neon-xhigh`.

| # | Unit | Check that shows it done | State |
|---|---|---|---|
| R1 | No scheduled work: `cron.enabled` false, skill workshop `off`, dreaming off, heartbeat `0m` | `openclaw config get cron.enabled` prints `false`; da565d8, 054d1b5 | done |
| R2 | `openclaw/gen_roles.py`: two families, plain identifiers, current models, templates without `codex`; regenerated `openclaw/workspaces/`; `*_v2` and old-version directories removed (branch `centos`) | `--config` prints 12 entries; no `_v2`, `fable_5_1`, `codex`, `openai`, `argon` or `3.8` in the generator or the 12 role directories; yapf leaves no diff; fb23411 | done |
| R3 | Live roster: 37 agents deleted, 12 created, `./sync.sh` | `openclaw agents list` holds 27 agents, the 12 identifiers among them, and no `*_v2`; the live entries equal the generated ones; `openclaw config validate` passes | done |
| R4 | The 15 kept agents and the defaults on current models; `engineer_claude_sonnet_5_5_1` becomes `engineer_claude_sonnet`, `reviewer_openai` becomes `reviewer_claude`; default model, model policy and alias without OpenAI or old versions; OpenAI login removed | no `openai`, `gpt-`, `argon`, `3.8`, `opus-4-` or `fable-5"` outside the 37 agents of R3 in `~/.openclaw/openclaw.json`; `openclaw models status --agent main` lists no OpenAI provider (the check reports Claude CLI readiness as indeterminate, so R5 tests it); bd8291f | done |
| R5 | One probe turn per model through the gateway (cron off), gateway stopped after | `openclaw agent --local` turns, gateway not started: Opus 5.5 (`researcher_claude`, `main`), Fable 5.2 (`designer_claude`) and Neon xhigh (`researcher_gemini`) reply | done |
| R6 | `~/Projects/openclaw_pipeline`: tools and documents on two families and plain identifiers | its unit tests pass; `bash -n` passes; no `_v2`, `fable_5_1`, `codex` or `openai` in `tools/`; in `ARCH.md`, `INSTR.md`, `README.md`, `MAP.md` only past evidence of the former `codex` family; 2 tests pass | done |
| R7 | Records: snapshot, `openclaw/NOTES.md`, `WORKLOG.md`; commits on `centos`, merge into `centos_xps_9700` | efe9d60 on `centos`, merge 054d1b5; not pushed | done |

## Goal

Steam's window close button hides the Steam client and leaves it running.
GNOME Shell 49.10 on this machine runs no tray host: no program owns
`org.kde.StatusNotifierWatcher` on the session bus, so the hidden client shows
no icon. Install and enable the GNOME Shell extension "AppIndicator and
KStatusNotifierItem Support" from EPEL (`gnome-shell-extension-appindicator`
61-1.el10_2), tracked on branch `centos_xps_9700` under `appindicator/`, so
that status icons appear in the top bar.

## Units

| # | Unit | Check that shows it done | State |
|---|---|---|---|
| 1 | `appindicator/install.sh` (install, enable, `--undo`) with `README.md` and `WORKLOG.md` | `bash -n appindicator/install.sh` passes | done |
| 2 | Package installed and extension enabled | `rpm -q gnome-shell-extension-appindicator` prints `gnome-shell-extension-appindicator-61-1.el10_2.noarch`; `gsettings get org.gnome.shell enabled-extensions` lists `appindicatorsupport@rgcjonas.gmail.com` | done |
| 3 | `MAP.md`, `ARCH.md`, `INSTR.md`, `EVIDENCE_INSPIRATION_REFERENCE.md`; root `README.md` section and `WORKLOG.md` entry | Every path that `appindicator/MAP.md` names exists | done |
| 4 | Extension active after the owner logs out and in | `gnome-extensions info appindicatorsupport@rgcjonas.gmail.com` prints `State: ACTIVE`; `org.kde.StatusNotifierWatcher` has an owner on the session bus; a hidden Steam shows its icon in the top bar | open |
