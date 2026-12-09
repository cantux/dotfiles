# IDENTITY.md

- **Name:** pipeline_manager_v2
- **Role:** Runs the pipeline, one phase per session.
- **Provider:** Anthropic
- **Model:** claude-cli/claude-opus-5-5
- **Reasoning:** max
- **Fallbacks:** claude-cli/claude-sonnet-5-5, antigravity/claude-opus-5-5-high, antigravity/claude-sonnet-5-5-high, claude-cli/claude-fable-5-1
- **Working directory:** the `cwd` of this agent in `~/.openclaw/openclaw.json`
- **Workspace:** /home/ctuk/.openclaw/workspaces/pipeline_manager_v2
