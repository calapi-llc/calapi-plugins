---
name: vesper-sharing-access
description: Share Vesper channels safely - grant subscriber or publisher access to a user, revoke it, create invite links, issue read-only guest view tokens for one channel, organize channels into groups, and create scoped API keys. Use when the user wants to give someone access to a channel, embed a live value in a page, or lock down who can publish.
---

# Sharing and access in Vesper

Channels are private by default. Grant the least access that works.

## Routes

| Goal | Route |
|---|---|
| Grant a user access | `POST /api/channels/{slug}/grants` |
| List or revoke grants | `GET /api/channels/{slug}/grants`, `DELETE /api/channels/{slug}/grants/{grantee_id}` |
| Invite someone by link | `POST /api/channels/{slug}/invites`; recipient claims with `POST /api/invites/{token}/claim` |
| Read-only guest view of one channel | `POST /api/channels/{slug}/view-token` (list: `GET .../view-tokens`, revoke: `DELETE .../view-tokens/{token_id}`) |
| Groups of channels | `GET/POST /api/groups`, `PATCH/DELETE /api/groups/{group_id}` |
| API keys | `POST /api/account/keys` with `{"name": "...", "scopes": ["publish"]}`, `GET /account/keys`, `DELETE /api/account/keys/{key_id}` |

With the Vesper MCP server connected, the matching tools are `grant_access`,
`revoke_access`, `list_grants`, `create_view_token`, `create_group`,
`assign_channel_to_group`, and `update_channel`. Prefer the tools over raw HTTP.

## Rules

- Use a guest view token (`vsp_guest_*`) for anything public-facing such as an
  embedded page. It is scoped to one channel and read-only. Never put a full
  API key in a web page or a repository.
- Give publishers a key scoped to `publish` only. Keep `manage` for the owner.
- Show the user what you are about to grant (channel, person, role) and
  confirm before granting or revoking access on a shared channel.
- The full key is returned once at creation; tell the user to store it, and
  do not echo it back into chat or files afterwards.
- Visibility values on a channel are private, semiprivate and public. Do not
  change a channel to public without an explicit request.
