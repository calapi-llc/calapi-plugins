---
name: fat-controller-setup
description: >-
  Use when the user wants to create, change, inspect, or troubleshoot a Fat Controller
  job (fatcontroller.app) — "make a fat controller job", "schedule this script",
  "add a watcher to fat controller", "why won't this job run" — or wants Fat Controller
  installed and set up on a machine. Covers the local daemon REST API on 127.0.0.1:7654,
  the fat-controller-cli, installation, and runner/organization enrolment.
---

# Fat Controller

Fat Controller turns scripts, services, watchers, and automations into managed jobs
that run on the machines where they belong, with team-wide visibility. This skill lets
you set one up from zero.

## Mental model — there are two layers

1. **Hosted control plane** — `fatcontroller.app` / `repl.fatcontroller.app`.
   Browser + Clerk auth. Owns **organizations**, **runners** (enrolled machines),
   **org-shared jobs**, and **secrets**. There is a web "Engineer" assistant here.
   This skill has no client for it — for agent/programmatic access to this layer
   (list machines across an org, dispatch start/stop/restart/trigger actions, manage
   org secrets) use [`fat-controller-mcp`](https://github.com/calapi-llc/fat-controller-mcp),
   a separate MCP server. This skill only drives layer 2.
2. **Local daemon** — one per machine, binds `127.0.0.1:7654` **loopback only**,
   lives in the system tray. This is where you do real work: it holds the job
   definitions, runs them, and records run history. It talks to the hosted plane on
   the machine's behalf once you `/login`.

You drive layer 2. Layer 1 (attaching a runner to an org, sharing a job org-wide) is
a console step unless the user has a pre-provisioned runner token.

## Decision tree

```
User wants a job set up
│
├─ Is the daemon installed and running?  → run scripts/fc-doctor.ps1
│   ├─ no  → run scripts/fc-install.ps1   (see references/install.md)
│   └─ yes → continue
│
├─ Is the daemon signed in?  (fc-doctor shows "auth: <email>")
│   ├─ no  → tell the user to run:  fat-controller-cli -c "/login"
│   │        (interactive browser step, one time — you cannot do it headless
│   │         without a provisioned runner token; see references/install.md)
│   └─ yes → continue
│
├─ Write the job definition as JSON  → references/job-recipes.md + schema/fc-job.schema.json
├─ Validate it against the schema
├─ Create it:  POST http://127.0.0.1:7654/api/jobs  with  curl --data-binary @file.json
│              (never hand-build the JSON inline — see "Gotchas")
├─ Confirm:  fat-controller-cli -c "/jobs"   or   GET /api/jobs
└─ Do NOT trigger it unless the user asked you to run it now.
```

## The one recipe you need most: create a job

1. Write the definition to a **file** (see `references/job-recipes.md` for a template
   that matches the user's case). Minimum fields: `name`, `trigger_type`,
   `schedule_type`, plus `command` (for `trigger_type: "command"`).
2. Validate: check it against `schema/fc-job.schema.json`.
3. `curl -sS -X POST http://127.0.0.1:7654/api/jobs -H "Content-Type: application/json" --data-binary @job.json`
   → `201` with the full job object including its `id`.
4. `enabled` defaults to `true`; the job is now scheduled. It has **not** run.

Full field reference, enums, and status codes: `references/daemon-api.md`.
CLI commands: `references/cli.md`.

## Gotchas that will bite an agent (full list in references/troubleshooting.md)

- **Build the request body in a file, not a shell string.** The daemon's JSON parser
  rejects invalid `\` escape sequences with `invalid character 'X' in string escape
  code`. Writing `job.json` with a real file tool and using `curl --data-binary @job.json`
  is reliable; hand-assembled inline JSON with Windows paths is not.
- **Windows command jobs use the PowerShell call operator:**
  `"command": "& 'C:\\Path\\With Spaces\\thing.exe' --flag"`. In JSON that's `\\` per
  backslash.
- **`POST /api/jobs/{id}/trigger` returns a 307 redirect.** Use `curl -L` or a client
  that follows redirects; then you get `{"run_id": "...", "status": "triggered"}`.
- **Running the CLI from Git Bash mangles `-c "/jobs"` into a path.** Run it from
  PowerShell, or set `MSYS_NO_PATHCONV=1`.
- **A job with an in-flight run can't be modified or deleted** — `DELETE` returns 409.
  Wait for its runs to settle first.
- **The daemon is loopback-only.** From another machine you need an SSH tunnel:
  `ssh -L 7654:127.0.0.1:7654 user@runner-host`.
- **`/import` and `/export` are not implemented by the daemon.** Create jobs one at a
  time via the API (that's what `scripts/fc-apply-jobs.ps1` does).
- **Auto-update can change behaviour under you.** Pin it: see `references/install.md`.

## Scripts in this bundle

| Script | Use |
|---|---|
| `scripts/fc-doctor.ps1` | First thing to run. Prints daemon health, version, signed-in identity, runner + org, job/run counts, and any orphaned runs. Exit 0 = daemon healthy. |
| `scripts/fc-install.ps1` | Download + SHA-256 verify + install daemon and CLI, create autostart, start the daemon, wait for health. |
| `scripts/fc-apply-jobs.ps1` | Idempotent upsert of a directory of job JSON files by `name`. Never triggers. `-WhatIf` supported. |
| `scripts/fc-contract-test.ps1` | Verify the live API still matches this skill's docs. Run after any daemon upgrade. |

Prefer these over ad-hoc `curl` when they fit — they encode the gotchas above.
