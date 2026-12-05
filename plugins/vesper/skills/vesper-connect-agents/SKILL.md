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
the key into a command or config. Example `.mcp.json`:

```json
{ "mcpServers": { "vesper": { "type": "http", "url": "https://mcp.calapi.ai/mcp",
  "headers": { "Authorization": "Bearer ${VESPER_API_KEY}" } } } }
```

Keys are `vsp_mcp_*` or `vsp_live_*`. Use a key made just for the agent so it
can be revoked alone. Restart the client after adding the server, then check
its MCP server list.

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
