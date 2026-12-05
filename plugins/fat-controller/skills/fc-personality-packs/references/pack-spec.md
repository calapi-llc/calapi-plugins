# Pack spec

## pack.yaml

```yaml
persona_id: grace_hopper            # stable; never put a version in it
display_name: Grace Hopper
tagline: Find the Bug. Ship the Fix.
motif: moth_and_terminal            # short label for the header motif
likeness_basis: public-domain references, sources in sources.md
rendering_register: period_engraving  # monumental_rubbing | period_engraving | editorial_hedcut
recognition_cues:                   # visible facts, not adjectives
  - short swept-back hair
  - naval uniform
  - alert, direct expression
portrait_crop: head and upper torso
poster_family: heritage             # heritage | minimal_character
footer_triptych:
  - icon: clock
    caption: START NOW. DEBUG FORWARD.
  - icon: top_hat
    caption: PRECISION. CURIOSITY. GRIT.
  - icon: terminal
    caption: FIND THE BUG. SHIP THE FIX.
ready_lines:                        # 3-6; one is shown at the end of the boot log
  - READY -- the compiler is listening
  - READY -- bugs logged, moths removed
  - READY -- it's easier to ask forgiveness
quote_region: {x: 575, y: 250, width: 550, height: 190}  # in template.png pixels
rights_review: <who checked, and the result>
```

## Files

| File | Rules |
|---|---|
| `portrait.png` | Exactly 660 x 565. Pure black background reaching the edges. White and gray marks only. No text, frame, logo or watermark. Recognizable at 220 px wide. |
| `template.png` | Exactly 1200 x 680. Black ground. The quote area (inside `quote_region`) completely empty. |
| `quotes.txt` | 5-10 quotes, one per line, plain text. Keep attribution and source for each in `sources.md`. |
| `sources.md` | For each likeness reference: page URL, creator or collection, date, rights statement, date retrieved. |

## Poster grid (starting proportions)

- Frame inset 2-3% of width; masthead 17-21% of height; body 60-64%; footer
  12-15% when present.
- Body split about 40% portrait bay / 60% quote module.
- Quote well padding at least 6% of its width each side.
- A typical `quote_region` is `{x: 575, y: 250, width: 550,
  height: 190}`; reuse it unless the layout needs a new one.

## Palette (FC Terminal Drafting)

| Use | Color |
|---|---|
| Ground | `#000000` |
| Primary marks (masthead, focal edges) | `#f0f0f0` |
| Structural rules | `#d4d4d4` |
| Secondary (attribution, minor rules) | `#888888` |

Thin, consistent dashed rules; uppercase monospace system labels with wide
tracking; sentence case only for quotes. No glow, bevel, gradient, shadow or
noise.
