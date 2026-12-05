# Calapi LLC plugins

Three plugins for Claude Code and OpenAI Codex/ChatGPT, one shared set of `SKILL.md` skills each.

| Plugin | Skills | MCP |
|---|---|---|
| `fincalapi` | fincal-market-calendar, fincal-ops-guards | mcp.fincalapi.com (key: `FINCAL_API_KEY`) |
| `vesper` | vesper-publish-subscribe, vesper-sharing-access, vesper-connect-agents, fc-vesper-excel | mcp.calapi.ai (key: `VESPER_API_KEY`) |
| `fat-controller` | fat-controller-setup, fc-jobs, fc-pages, fc-charts, fc-personality-packs, fc-settings | none (local daemon) |

Layout per plugin: `.claude-plugin/plugin.json`, `.codex-plugin/plugin.json`, `skills/`, `assets/`, optional `.mcp.json` (Claude).

## Install (Claude Code)

    /plugin marketplace add <path-or-repo>
    /plugin install fincalapi@calapi
