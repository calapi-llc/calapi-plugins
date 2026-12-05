# Troubleshooting

## "invalid character 'X' in string escape code" on POST/PATCH

The daemon's JSON parser rejected the body. Almost always a hand-assembled request
string with a Windows path where `\W`, `\U`, `\P` etc. are being read as escape
sequences. Fix: write the body to a real file (every `\` doubled to `\\` in JSON) and
send it with `curl --data-binary @job.json`. Do not build the JSON inline in a shell.

## `POST /api/jobs/{id}/trigger` seems to do nothing / returns 307

It returns a `307` redirect. Follow it: `curl -L -X POST .../trigger`. A successful
trigger then returns `{"run_id":"...","status":"triggered"}`.

## `DELETE` / `PATCH` on a job returns 409

The job has an in-flight run (`running`, or `orphaned` — see below). Wait for its runs
to reach a terminal state, then retry. `GET /api/runs` and look for entries with your
`job_id` and `finished_at: null`.

## A job refuses to launch: "A durable running or orphaned run blocks a duplicate launch"

Seen on daemon v0.3.x. The job has one or more runs stuck in `running` or `orphaned`
from an unclean shutdown, and the daemon won't start a second instance.

`fc-doctor.ps1` reports the orphaned-run count. To clear it (last resort, back up
first):

```powershell
$db = "$env:APPDATA\FatController\fatcontroller.db"
Copy-Item $db "$db.bak.$(Get-Date -Format yyyyMMdd-HHmmss)"
# needs sqlite3 on PATH:
sqlite3 $db "UPDATE runs SET status='failed', finished_at=COALESCE(finished_at, datetime('now')) WHERE status IN ('orphaned','running');"
```

Then restart the daemon and re-trigger. This is a workaround, not a fix — it can recur
on the next hard kill. Prefer stopping the tray app cleanly.

## Windowed job "throws up a window then just sits there"

The script is blocked on `input()` / a prompt. Windowed jobs have **no interactive
stdin**; the read hits EOF and the script either raises `EOFError` or spins. Use a
non-interactive code path for anything run under Fat Controller.

## Windowed jobs don't share one tabbed terminal

Older (Python-era) Fat Controller opened one named window with a tab per job and a
`FATCONTROLLER_TERMINAL` env var to pick the terminal. The current daemon spawns each
windowed job in its own plain console and has no such env var. If you need the tabbed
behaviour, that's a feature request for Calapi.

## Port 7654 already in use / two daemons

Only one Fat Controller daemon can bind `127.0.0.1:7654`. A leftover
legacy/Python build or a second copy will collide. Check the tray, or
`Get-NetTCPConnection -LocalPort 7654 | Select OwningProcess`.

## Can't reach the daemon from CI / another host

By design — it's loopback only. Tunnel it:
`ssh -L 7654:127.0.0.1:7654 user@runner-host`, then talk to `127.0.0.1:7654` locally.

## Behaviour changed after an update

The daemon auto-updates unless pinned. Check `fat-controller-cli -c "/version"` against
`versions.json` in this repo. Pin updates (`install.md` → "Pinning auto-update"),
roll forward deliberately, and run `fc-contract-test.ps1` after every bump. Known past
regressions: the orphaned-run launch guard (v0.3.0), loss of the tabbed terminal, and
command jobs briefly failing when the body used the `& '...'` prefix.

## `/import` or `/export` says "not supported"

Correct — the daemon doesn't implement them. Use `scripts/fc-apply-jobs.ps1` to push a
directory of job JSON files via the API instead.

## CLI prints `Unknown command: c:/program`

You ran it from Git Bash and `-c "/jobs"` got path-converted. Run from PowerShell, or
`MSYS_NO_PATHCONV=1 fat-controller-cli.exe -c "/jobs"`.
