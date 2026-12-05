# Sharing channels

The owner manages access on **Channels** at https://app.calapi.ai, or with the
API below (owner's key).

## Visibility

- `private` - only the owner reads and writes.
- `semiprivate` - the owner plus people granted access.
- `public` - any signed-in Vesper user can subscribe.

## Grants

Roles: **subscriber** (see and receive updates) and **publisher** (also
publish). The person needs a Vesper account.

```text
POST /api/channels/alice/desk-risk/grants
{"grantee_email": "bob@example.com", "role": "subscriber"}
```

- A publisher grant lets that person publish whatever the visibility.
- A subscriber grant matters on `semiprivate` channels (private = owner only,
  public = everyone already).

## Invite links

Single-use link that grants a role to whoever claims it; can expire.

```text
POST /api/channels/alice/desk-risk/invites
{"role": "subscriber", "expires_in_hours": 48}
```

The response has an `invite_url`.

## View links

One channel's live value for anyone with the link - no account, read only.
Good for wall screens, QR codes and quick demos.

```text
POST /api/channels/alice/desk-risk/view-token
{"expires_in_hours": 24}
```

The response `url` is ready to share. List and revoke them on the channel's
page.

## New people

Vesper is invite-only: bring someone onto the platform from Account ->
Invites at https://app.calapi.ai.
