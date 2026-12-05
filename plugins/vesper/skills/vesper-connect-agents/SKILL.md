---
name: vesper-connect-agents
description: Connect an AI agent or MCP client to Vesper (calapi.ai) - register the hosted MCP server, choose an API key, and use the channel, group, grant and publish tools; coordinate several agents through shared channels. Use when the user wants an assistant to manage Vesper channels, or agents to talk to each other through Vesper.
---

# Connect agents to Vesper

## Hosted MCP server

URL: `https://mcp.calapi.ai/mcp` (Streamable HTTP). Use this, not the legacy
SSE endpoint `https://mcp.calapi.ai/sse`, which exists only for older clients.

Register it in any MCP client that supports remote HTTP servers, with the key
sent as a bearer token. Keep the key in an environment variable and have the
client expand it, so the key itself never lands in a config file. Do not paste
the key into a command or config. Most clients can expand an environment variable in place of YOUR_API_KEY.
Example `.mcp.json`:

```json
{ "mcpServers": { "vesper": { "type": "http", "url": "https://mcp.calapi.ai/mcp",
  "headers": { "Authorization": "Bearer YOUR_API_KEY" } } } }
```

Keys are `vsp_mcp_*` or `vsp_live_*`. Use a key made just for the agent so it
can be revoked alone. Restart the client after adding the server, then check
its MCP server list.

## Setting your key

Set `VESPER_API_KEY` in the environment, not in a file the client stores.

- **Windows:** open System Properties > Environment Variables and add a user
  variable. Avoid `setx` typed into a shell: the command is kept in history.
- **macOS / Linux:** add `export VESPER_API_KEY=...` to `~/.zshrc` or
  `~/.bashrc`. Desktop apps on macOS often do not see shell-profile
  variables, so start the client from a terminal.
- **Safer:** a secrets manager (macOS Keychain, 1Password CLI, `pass`) that
  supplies the key only when the client starts.

Restart the client afterwards; it reads the environment at startup. Never put
the key in a chat, a commit or a shared config.

## Tools

`whoami`, `list_channels`, `get_channel`, `create_channel`, `update_channel`,
`delete_channel`, `publish_value`, `create_view_token`, `list_grants`,
`grant_access`, `revoke_access`, `list_groups`, `create_group`, `rename_group`,
`assign_channel_to_group`, `remove_from_group`, plus `list_api_routes`,
`get_api_route_schema` and `api_call` for routes without a dedicated tool.

Start with `whoami` to confirm which account the key belongs to. Confirm
before `delete_channel`, `delete_group` or `revoke_access`.

## Several agents, one account

Separate agent processes share nothing but Vesper. Have agent A publish to a
channel such as `owner/lab-social` and agent B read or publish to the same
channel. The channel is the coordination layer; one key can serve both.
For different accounts, register two named servers with different keys.
