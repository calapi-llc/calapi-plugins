# Remote pages

Show a web page that lives on a machine inside your network - an internal
report, a small service's status page - inside Fat Controller, from anywhere,
with no tunnel, certificate or firewall change. A Fat Controller machine on
that network fetches the page when someone views it.

## 1. Allow it on the machine

Each FC machine has an allowlist file, `sources.json`, in its FC settings
folder. `GET http://127.0.0.1:7654/api/sources` on that machine shows the exact
path and what is currently allowed. No file means nothing is allowed.

```json
{"sources": [
  {"id": "reports",
   "base_url": "http://127.0.0.1:8080",
   "allow_paths": ["/reports/", "/status"],
   "content_types": ["text/html"]}
]}
```

- `id`: lowercase letters, digits, `-` (up to 64).
- `base_url`: scheme, host and port only.
- `allow_paths`: path prefixes, each starting with `/`, no `?` or `#`.
- `content_types`: defaults to HTML, CSV and JSON.
- Optional `link_base`: where links in the page should point when opened.
- One bad entry rejects the whole file (fail closed); the error shows in
  `/api/sources`.

The page can never add a source or widen a path - the machine's file is the
root of trust.

## 2. Make the page

```json
{"mnemonic": "WEEKLY", "title": "Weekly report", "kind": "remote", "visibility": "org",
 "definition": {"machine": "office-server", "source": "reports", "path": "/reports/weekly", "refresh_seconds": 300}}
```

- `machine`: the FC machine's registered name in your organization.
- `refresh_seconds`: 0 (load on open, refresh by hand) or 60-86400.
- The machine must be online and registered to the organization.

The page shows static HTML with scripts off. Pair it with Vesper for live
numbers: the service can also publish its headline figures to channels that
a data page streams.
