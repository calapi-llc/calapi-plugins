---
name: fc-personality-packs
description: Create and use Fat Controller Personality Packs - the persona (portrait, poster, quotes, tagline, boot-log lines) that greets you in Fat Controller. Covers picking and rotating packs, writing a pack brief, generating monochrome engraving portraits with image generation, building the 1200x680 poster template, quotes and ready lines, review, and packaging a pack for submission. Use when the user wants to make a persona or pack, design a poster or portrait in the FC style, or change which personality FC shows.
---

# Personality Packs

Every Fat Controller session opens with a personality: a monochrome engraved
portrait on the boot screen, a tagline, a boot log that ends in the persona's
own "READY" line, and a Session Poster with a fresh quote of the day. Packs
make a tool people live in all day feel like theirs - and making one is one
of the most fun things you can do with an image-capable agent.

Ideas people run with:

- A pack for a historical figure who embodies how your team works
  (an aviator for "never interrupt a job in flight", a computing pioneer for
  "find the bug, ship the fix").
- A team-mascot pack with in-jokes in the ready lines and footer maxims.
- A seasonal or event pack for a launch, a trading desk milestone or a
  conference.

<!-- shared:connect:start -->
## The Calapi platform in one minute

- **Fat Controller (FC)** runs your work: scripts, scheduled tasks, always-on
  services, and HTTP calls, on your own computers. A small FC daemon runs on
  each machine; the hosted app at https://repl.fatcontroller.app gives you
  pages, charts, team sharing and a view across all your machines.
- **Vesper** is the live data fabric. Anything can publish a value to a
  channel, and every subscriber (an Excel cell, an FC page, a chart, another
  script) sees it update in real time. It is the easiest way to get a number
  from where it is made to everyone who needs it.
- **FinCal API** knows market calendars: whether a date is open, a holiday or
  an early close on a given calendar (NYSE, NASDAQ, SIFMA-US and more),
  upcoming holidays and settlement dates. https://fincalapi.com
- **Vesper** lives at https://app.calapi.ai; inside FC you use it from the
  **VESPER** page.

They are built to work together: an FC job computes something, publishes it
to Vesper, and it shows up live in Excel, on a page and on a chart, on the
days FinCal says the market is open.

## Reaching Fat Controller

| Surface | Where | Use it for |
|---|---|---|
| Local daemon API | `http://127.0.0.1:7654` on the machine running FC | Creating, testing and running jobs on that machine. No login; only reachable from that machine. |
| Local dashboard | `http://127.0.0.1:7654/` in a browser on that machine | Seeing and clicking the same things. |
| Hosted app | https://repl.fatcontroller.app (sign in) | Pages, charts, the Vesper page, team and settings, and all your machines in one place. |

If you are an agent: check you can reach the daemon first with
`GET http://127.0.0.1:7654/api/health`. If that fails, you are not on the
machine running FC (or FC is not running) - say so and work through the
hosted app or ask the user to start FC.

On Windows the examples use PowerShell's `Invoke-RestMethod`, which works the
same on Windows PowerShell 5.1 and PowerShell 7. Build JSON bodies with
`ConvertTo-Json -Depth 10` rather than hand-quoting strings: quoting JSON for
`curl.exe` breaks on Windows PowerShell 5.1.
<!-- shared:connect:end -->

## Use packs today

In the FC app command bar:

| Command | Does |
|---|---|
| `/personality` | Show the current pack |
| `/personality list` | List available packs |
| `/personality use <pack-id>` | Pin one pack |
| `/personality auto` | Go back to daily rotation |

Packs rotate daily in `auto`; quotes rotate on their own cycle. The **HOME**
page and `/home` choose whether Home shows the quote poster and which personas
rotate.

## Make a pack

A pack is one folder named by a stable `persona_id` (lowercase, underscores).
Exact file names are in `references/pack-spec.md`:

```text
grace_hopper/
  pack.yaml        brief + metadata (see references/pack-spec.md)
  portrait         PNG, 660 x 565, monochrome engraving on pure black, no text
  template         PNG, 1200 x 680 poster with an EMPTY quote area
  quotes.txt       5-10 quotes, one per line
  sources.md       where every likeness reference came from, and its rights
```

Work in this order - each step is locked before the next:

1. **Brief first.** Fill in `pack.yaml`: who, why, recognition cues, rendering
   register, motif, footer maxims, tagline, ready lines. Get the user's OK.
2. **Portraits.** Find a real, reusable reference image (public domain or
   licensed; record it in `sources.md`). Use image generation with the
   reference as identity/composition input and an existing FC portrait as the
   style input; generate 3-5 candidates as separate runs. Prompts:
   `references/creation-process.md`.
3. **Normalize.** Crop to exactly 660 x 565 without stretching; pure black
   edges; no stray text or frames; still recognizable at 220 px wide.
4. **Poster template.** Build the 1200 x 680 template on the standard grid -
   masthead, portrait bay, quote module, optional footer triptych - with the
   quote area left empty and black. Measure the `quote_region` rectangle.
   Anatomy: the labeled poster diagram in `assets/`.
5. **Words.** 5-10 quotes with attribution and source, 3-6 ready lines
   ("READY -- ..."), a tagline, three short footer maxims.
6. **Review** at real sizes with the checklist in `references/review.md`.
7. **Package** the folder as a zip.

Pass shorthand when iterating: identity drift, style drift, crop failure,
edge-boxing, quote contamination, template drift, downscale failure, copy
failure. "Pass on identity; fail on edge-boxing" beats "it feels off".

## Getting a pack into Fat Controller

Packs ship inside Fat Controller releases today, so the last step is to send
the finished zip to the Fat Controller team at contactus@calapi.ai for review
and inclusion.
Self-service publishing is planned. Do not edit files inside an FC install
directory - they are replaced on every update.

## Make it live

A pack's quote of the day is a natural thing to publish. Pair packs with the
Vesper skill: a job can publish today's quote or a team "word of the day" to
a Vesper channel, and it appears on pages, in Excel and on wall screens
through a view link.

## Guardrails

- Use only likeness references you have the right to use, record their
  sources, and never imply endorsement by a real person.
- Monochrome only: black, white and grays. No color, gradients, glow or
  watermarks in poster art.
- Never bake quote text into the template image; FC draws it live.
- Keep `FAT CONTROLLER`, `QUOTE OF THE DAY` and the `FC` insignia exactly as
  the system shows them.
