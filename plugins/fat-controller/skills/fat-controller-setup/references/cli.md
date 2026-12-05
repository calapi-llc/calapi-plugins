# fat-controller-cli

Terminal client for the local daemon. Verified against **CLI v0.2.x / daemon v0.3.1**.

Installed alongside the daemon (see `install.md`) as `fat-controller-cli.exe`. On
Windows it is usually launched through `launch-fat-controller-cli.cmd`, which opens it
inside Windows Terminal for correct rendering.

## Non-interactive mode (this is what agents use)

```
fat-controller-cli.exe -c "/jobs"
fat-controller-cli.exe -c "/status" -c "/history 5"     # several, in order
echo /jobs | fat-controller-cli.exe                      # piped stdin
```

- `-c` (or piped/redirected stdin) runs the commands and exits.
- Exit code `0` if every command succeeded, `1` if any printed an error.
- This mode never starts the interactive prompt — safe from a script or an agent.

### Gotcha: path mangling under Git Bash / MSYS

`-c "/jobs"` becomes `-c "C:/Program Files/Git/jobs"` and you get
`Unknown command: c:/program`. Fixes:

- Run it from **PowerShell** (recommended), or
- `MSYS_NO_PATHCONV=1 fat-controller-cli.exe -c "/jobs"`, or
- `fat-controller-cli.exe -c "//jobs"` (double slash survives the conversion on some setups).

## Commands supported by the daemon

| Command | Args | What it does |
|---|---|---|
| `/help` | `[command]` | List commands, or detail one. |
| `/jobs` | — | All job definitions (table). |
| `/status` | — | Scheduler state and active runs. |
| `/run` | `<name>` | Trigger a job by name (partial match). Equivalent to `POST /jobs/{id}/trigger`. |
| `/history` | `[n]` | Recent run history (default 20). |
| `/version` | — | This CLI's version/build and the daemon's. No update check. |
| `/edit` | `<name> <field> <value>` | Set **one** field on a job. Fields: `command`, `description`, `http_method`, `http_url`, `name`, `overlap_policy`, `run_on_startup`, `schedule_config`, `schedule_type`, `secrets_org_slug`, `windowed`. |
| `/enable` | `<name>` | Enable a job (partial match). |
| `/disable` | `<name>` | Disable a job. |
| `/kill` | `<name>` | Kill a job's running process (top-level shell only for windowed jobs). |
| `/connect` | `[host] [port]` | Switch target daemon, or show the current target. |
| `/open` | — | Open the dashboard in a browser. |
| `/login` | — | Sign in to your Fat Controller account (session held by the daemon). Interactive. |
| `/logout` | — | Sign out. |
| `/options` | `[key] [value]` | CLI preferences (`max_menu_items`, default host/port, `check_for_updates`, `auto_update`). Persisted to `%AppData%\FatController\cli_config.json`. Works in `-c` mode. |
| `/update` | — | Check for a newer CLI release and install it. |

### Not supported by this daemon

`/import`, `/export`, `/personality`, `/engineer` — the CLI lists them but the daemon
answers "not yet supported". To move a set of jobs between machines, apply them through
the API (`scripts/fc-apply-jobs.ps1`), not `/export`.

### There is no "create job" command

The CLI can `/edit` an existing job but cannot create one. Create via
`POST /api/jobs` (see `daemon-api.md`), then use `/edit` / `/enable` for follow-up
tweaks.

## Targeting a remote daemon

`--host` / `--port` (or `FATCONTROLLER_HOST` / `FATCONTROLLER_PORT`) only work if
something forwards that daemon's loopback port to you — e.g.
`ssh -L 7654:127.0.0.1:7654 user@runner-host`, then `--host 127.0.0.1 --port 7654`.
The flags do **not** reach the hosted `repl.fatcontroller.app` service.
