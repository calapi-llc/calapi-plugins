# Creation process and prompts

These prompts work with ChatGPT's image generation and other image models.
Label every input image's role explicitly: an identity/composition reference
is not a style reference.

## Rendering registers

Pick one for the whole pack and paste its phrase into the portrait prompt's
Style/medium line.

- **Monumental Rubbing** - brass rubbings, early woodcuts; for medieval,
  ancient, legendary or deliberately archaic characters.
- **Period Engraving** - steel engraving, illustrated newspapers, banknote
  portraits; for 18th to early 20th century figures.
- **Editorial Hedcut** - dense stipple editorial headshot; for modern figures
  and warm, conversational personas.

```text
Rendering register: Monumental Rubbing - emblematic likeness, cathedral brass-
rubbing and early woodcut character, flattened period composition, broad incised
contours, coarse directional hatch, few tonal steps, worn-but-controlled relief
texture, pure monochrome on black; preserve recognizable face and period objects.
```

```text
Rendering register: Period Engraving - recognizable archival likeness, steel-
engraved illustrated-newspaper character, controlled cross-hatching, modeled
facial planes, crisp period clothing, restrained tonal range, visible line
structure, pure monochrome on black; dignified rather than photographic.
```

```text
Rendering register: Editorial Hedcut - high-fidelity editorial likeness built
from dense hand-drawn stipple dots and short contour hatches, photographic facial
structure translated into crisp monochrome linework, simplified clothing and
pure black background; no smooth grayscale, no halftone screen, no color.
```

## Portrait (3-5 candidates, separate runs)

1. Find a strong real source image you may use (museum, archive, library,
   government, Wikimedia Commons). Record URL, creator, date, rights, date
   retrieved in `sources.md`. "Visible on the internet" is not permission.
2. Choose it for pose, silhouette, clothing and expression that survive a
   660 x 565 crop - not just resolution.
3. Give the model the source as Image 1 and an FC portrait (for example the
   portrait bay of an existing FC pack) as the style reference.

```text
Use case: stylized-concept
Asset type: Fat Controller Persona Portrait; source art for both the Pre-auth Boot Screen and a Poster Template
Primary request: Create a faithful, immediately recognizable monochrome terminal-engraving portrait of <PERSONA>.
Input images: Image 1: primary internet-sourced identity/composition reference whose person, pose, expression, clothing, and framing must be preserved; Image 2..N: optional supporting identity references; final image: Fat Controller rendering-register/style reference only
Scene/backdrop: pure solid black, with no scenery, frame, vignette, halo, or props
Subject: <PERSONA>, preserving <RECOGNITION CUES AND PERIOD-CORRECT WARDROBE>
Style/medium: <HISTORICAL RENDERING REGISTER PROMPT PHRASE>; then apply the FC translation layer with white and soft-gray marks on pure black, high contrast, and a deliberately limited tonal range
Composition/framing: compose for a final 660 x 565 landscape crop; head and upper torso; subject centered; complete recognizable silhouette; do not crop the top of the hair or essential wardrobe cues; allow a clean bottom crop into black
Lighting/mood: calm, capable, observant; frontal or slight three-quarter portrait lighting; facial features must remain readable at 220 px display width
Color palette: black, white, and neutral gray only
Text (verbatim): none
Constraints: change the rendering treatment, not the person; preserve the primary reference's identity, facial geometry, pose, expression, clothing, important period objects, and overall crop; one person only; historically plausible likeness and clothing; preserve the selected Historical Rendering Register across the whole 3-5 image set; crisp black background; no transparency required; no typography; no quote; no logo; no border; no motif icons; no watermark; do not imitate the style reference's identity or pose
Avoid: generic one-filter-fits-all stippling, photorealistic grayscale, smooth airbrushed shading, painterly brushwork, color tint, busy background, floating particles, duplicated facial features, malformed hands, modern accessories
```

## Restyle a portrait without changing the person

```text
Use case: style-transfer
Asset type: Fat Controller Persona Portrait
Input images: Image 1: edit target whose identity, pose, crop, expression, and wardrobe must be preserved; Image 2: Fat Controller portrait style reference only
Primary request: Change only the rendering treatment of Image 1 into the monochrome terminal-engraving language shown by Image 2.
Style/medium: pure black background; white and soft-gray scan lines, stippling, cross-hatching, and crisp contour marks
Constraints: preserve identity, facial geometry, expression, pose, silhouette, crop, and clothing exactly; one person; no text; no quote; no logo; no border; no icons; no watermark
Avoid: redesigning the subject, changing age or expression, adding props, smooth grayscale photography, color
```

## Poster template

Build the production template with code or a controlled design file, not as
one AI image: models are unreliable with exact typography, borders and pixel
coordinates. Start from the standard 1200 x 680 grid and change only the
portrait, header motif, identity plate, footer icons and captions. Use this
prompt only to explore a concept, then rebuild it precisely:

```text
Use case: ui-mockup
Asset type: concept for a Fat Controller Poster Template, not a production-ready asset
Primary request: Explore a <PERSONA>-specific variation of the supplied Fat Controller poster layout.
Input images: Image 1: canonical Poster Template layout reference; Image 2: approved Persona Portrait; Image 3..N: references for the approved Header Motif and Footer Triptych icons
Style/medium: monochrome terminal engraving; black field; white and soft-gray dashed technical linework
Composition/framing: exact 1200 x 680 landscape canvas; Double-rule Frame; full-width Masthead Rail; Body Deck split approximately <LEFT>% Portrait Bay and <RIGHT>% Quote Module by a Central Spine; <INCLUDE OR OMIT> Identity Plate; centered overlap Quote Tab; large empty Quote Well; <LOWER SIGNATURE RAIL CONTENT>; <INCLUDE OR OMIT> equal-width Footer Triptych
Visual hierarchy: Masthead first, persona face second, Quote Well third, supporting rails last; balanced breathing room; structural rules quieter than portrait linework
Line language: <SOLID / DASHED / SEGMENTED>; consistent rule weight; wide-tracked terminal lettering; restrained terminal imperfection
Text (verbatim): "FAT CONTROLLER", "QUOTE OF THE DAY", "FC", "<IDENTITY PLATE>", "<FOOTER CELL 1>", "<FOOTER CELL 2>", "<FOOTER CELL 3>"
Constraints: use the approved portrait without redesigning the identity; leave the entire Quote Well empty and pure black; preserve the canonical hierarchy and safe margins; no quote or attribution baked into the image; keep Product Chrome outside the poster; no color; no gradients; no watermark
Avoid: extra panels, mixed line languages, ornamental clutter, illegible lettering, fake quotes, photorealism, perspective mockups, identity drift, template drift
```

## The one-sentence poster brief

```text
Create a <POSTER FAMILY> for <PERSONA>. Use <MASTHEAD TREATMENT>;
show <PORTRAIT CROP/POSE> in the Portrait Bay; put <IDENTITY COPY> in the
Identity Plate; use <QUOTE TAB TREATMENT> over a <QUOTE WELL TREATMENT>;
place <SIGNATURE CONTENT> in the Lower Signature Rail; use <FOOTER PLAN>;
keep the <LINE LANGUAGE>, <INFORMATION DENSITY>, and <VISUAL GRAVITY>.
```

Families: **Heritage** (dense engraved treatment, motifs, FC signature mark,
three-cell footer) or **Minimal Character** (masthead, portrait, identity
plate, quiet quote module; footer optional). Put exact wording in a separate
`Text (verbatim)` block so the model cannot improvise copy.

## Five-pass loop

1. **Skeleton** - frame, rails, bays and proportions only.
2. **Character** - place the approved portrait; settle crop, scale, identity plate.
3. **Instrument** - line language, motif, insignia, footer icons; no quote.
4. **Content** - real system typography; test real quotes.
5. **Distance** - review at native size, 620 px and 220 px; fix one named
   failure at a time.

Save a candidate after each pass and say what is now locked.
