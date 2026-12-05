# Installing and enrolling Fat Controller

Two binaries:

| Binary | Role | Download (Windows) |
|---|---|---|
| `fatcontroller.exe` | The daemon. System-tray resident, binds `127.0.0.1:7654`. | `https://dl.fatcontroller.app/latest/fatcontroller.exe` |
| `fat-controller-cli.exe` | Terminal client for the daemon. | `https://dl.fatcontroller.app/latest/fat-controller-cli.exe` |

macOS builds are published by Calapi; the exact `dl.fatcontroller.app` paths differ
by platform. Linux is unverified. `scripts/fc-install.ps1` targets Windows by default
and takes `-DaemonUrl` / `-CliUrl` overrides.

## Locations (Windows)

| What | Path |
|---|---|
| Binaries | `%LOCALAPPDATA%\Programs\FatController\` |
| Data / state | `%APPDATA%\FatController\` |
| Job database | `%APPDATA%\FatController\fatcontroller.db` (SQLite) |
| Signed-in session | `%APPDATA%\FatController\clerk_session.json` — **secret** |
| Runner identity | `%APPDATA%\FatController\runner.json` — **secret** |
| Logs | `%APPDATA%\FatController\fatcontroller.log[.N]` |
| Update settings | `%APPDATA%\FatController\update_settings.json` |
| CLI prefs | `%APPDATA%\FatController\cli_config.json` |

## Install steps (what `fc-install.ps1` automates)

1. **Download** `fatcontroller.exe` and `fat-controller-cli.exe` from
   `dl.fatcontroller.app`.
2. **Verify SHA-256** against the pinned values in `versions.json` at the repo root.
   `dl.fatcontroller.app/latest/` is a moving target: if the hash doesn't match, either
   `versions.json` is stale (bump it per the CI version-check issue) or the download is
   suspect. Do not skip this silently.
3. **Place** both files in `%LOCALAPPDATA%\Programs\FatController\`.
4. **Autostart** (optional): a shortcut to `fatcontroller.exe` in the user's Startup
   folder is the least fragile option. A logon scheduled task also works but has bitten
   people when it pointed at a moved/renamed script — if you use one, make the action
   the `.exe` directly.
5. **Start** the daemon: run `fatcontroller.exe`. It goes to the tray.
6. **Wait for health**: poll `GET http://127.0.0.1:7654/api/health` until
   `{"status":"ok",...}`.

## Signing in and enrolling as a runner

```
fat-controller-cli.exe -c "/login"
```

This opens a **browser** for Clerk device authentication. It is interactive — there is
**no documented headless login**. Options for automation:

- **One-time human step.** Provision the machine, then a person runs `/login` once.
  The daemon keeps the session in `clerk_session.json` and refreshes it.
- **Pre-provisioned runner token.** If your plan issues runner tokens, follow the instructions
  that come with the token. Never paste a token into chat, a job definition or a repository.

After enrolment, `fc-doctor.ps1` shows the signed-in email, the runner name, and the
org slug. The local daemon runs and executes jobs **without** any of this; you only
need it for org-shared jobs, secrets, and cross-machine visibility in
`repl.fatcontroller.app`.

## Attaching a job or runner to an organization / team

Done in the web console at `repl.fatcontroller.app`. There is currently **no CLI or
local API** for creating org-shared jobs or moving a runner between orgs. The only
local hook is `fat-controller-cli -c "/edit <job> secrets_org_slug <slug>"`, which
binds an existing local job to an org's secret scope.

## Pinning auto-update (recommended for managed fleets)

The daemon and CLI self-update. A minor bump has changed job-launch behaviour in the
past, so gate upgrades through your own review:

`%APPDATA%\FatController\update_settings.json`:
```json
{ "check_automatically": true, "auto_install": false }
```
And/or environment variables:
```
FATCONTROLLER_AUTO_UPDATE=false
FATCONTROLLER_CHECK_FOR_UPDATES=false
```
Then upgrade deliberately with `fat-controller-cli -c "/update"` (or re-run
`fc-install.ps1` with a bumped `versions.json`) and re-run `fc-contract-test.ps1`
afterwards.

## Uninstall

Stop the tray app, delete `%LOCALAPPDATA%\Programs\FatController\` and
`%APPDATA%\FatController\`, and remove the Startup shortcut / scheduled task.
`fatcontroller.db` is in the data dir — back it up first if the jobs matter.
