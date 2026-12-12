# Visual rules you can check

Read this when you build or restyle screens, and as the criteria list when you audit an existing
app (`audit.md`). Each rule can be checked on a screenshot, in the code or with a script.
`impeccable` decides the look; these rules keep any look readable and consistent. A project's
own design system wins where it is stricter.

They come from a full UI overhaul of a live workforce app (2026-12) and its sources: NN/g on
alignment and scanning, A List Apart on tables, Material 3 and Apple HIG on type and dark
themes, WCAG 2.2 on contrast and target size.

## 1. Alignment

1. **Centred**: empty, error, offline, loading and success states; single-focus hero content (a
   big number, a clock-in button, a confirmation after saving); dialog and sheet confirmations.
2. **Right-aligned**: numbers only, and only when they form a column (a table column, or a list
   where every row ends with an amount). Use tabular figures; the column header aligns with its
   numbers.
3. **Left, the reading edge**: everything else. Titles, list rows, labels and fields, detail
   rows, helper and error text, menus and navigation.
4. **Never right-align words.** A name, status or sentence at the far right of a row moves to
   the left edge or under the title.
5. **One edge per block.** A card does not mix a left title with a centred body.
6. **Desktop content has a bounded width.** Page content sits in one column of about 960-1200 px
   beside the sidebar, not stretched to the window edge. Toolbars (search, period, main button)
   get their own row under the page title.

## 2. One pattern per state

Loading, empty, error, offline and no-permission each use **one shared component** across the
whole app, never a per-screen variant:

- Error, empty and offline: centred icon or illustration, a short title, one line of
  explanation, one clear primary button ("Coba lagi" for errors). Never a grey line of text with
  a small button in a corner.
- Loading: skeletons shaped like the content, fading into it. A spinner only for actions under a
  second.
- A first-use empty state ("Belum ada kasbon. Tambah kasbon pertama.") differs from a filtered
  one ("Tidak ada hasil untuk filter ini.").

## 3. Type

1. **Six sizes at most, three weights at most**, each size with a named role: `display` (the one
   hero number), `title` (page title), `heading` (section and card titles), `body`, `small`
   (second lines, labels, helper text, timestamps), `tiny` (tab labels, badges; never sentences).
2. **No other sizes.** A screen that seems to need one uses a weight or colour step instead.
3. **Size follows the role, not the content.** Money takes the role of its place (`body` in a
   row, `display` as the hero); a long amount wraps to a second line instead of shrinking.
4. **At most one `display` and one `title` per screen.**
5. Body text at least 15-16 px on phones; nothing that people must read below 11 px.

## 4. Colour

1. **Every colour has a job.** List each token with its job (in the design system doc); a colour
   without a job is removed, and a new one needs a job before it lands in code.
2. **One brand hue**, with a few named roles (filled button, selected background, link text).
3. **A neutral ramp** does all other work: canvas, surface, sunken, line, field border, three
   text levels.
4. **Status colours only where the app needs them** (success, warning, danger), each as a text or
   icon colour plus one soft background. Red means wrong or destructive, never decoration.
5. **Contrast passes, checked by script**: text at least 4.5:1 against every surface it sits on,
   controls and field borders at least 3:1 (WCAG 1.4.3, 1.4.11). Touch targets at least 44-48 px
   (WCAG 2.5.8 sets 24 px as the floor; platform guidelines ask for 44 pt / 48 dp).

```python
def lum(hex_):  # WCAG relative luminance
    r, g, b = (int(hex_.lstrip("#")[i:i + 2], 16) / 255 for i in (0, 2, 4))
    f = lambda c: c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
    return 0.2126 * f(r) + 0.7152 * f(g) + 0.0722 * f(b)

def ratio(a, b):
    hi, lo = sorted((lum(a), lum(b)), reverse=True)
    return (hi + 0.05) / (lo + 0.05)

print(round(ratio("#71717A", "#151517"), 2))  # field border on a dark surface
```

## 5. Dark theme

Build it from its own rules; never invert the light theme.

1. **Neutral dark surfaces**, each elevation step lighter (canvas darkest, then surface, sunken,
   raised). No shadows in dark; elevation is lightness. A tinted navy usually looks dated.
2. **Borders only where rows meet**, plus text fields, which keep a 3:1 border so they can be
   found.
3. **Off-white text in three levels**, never pure white on pure black, every level at least
   4.5:1.
4. **Accents and status colours lighter and less saturated** than in light, so they pass contrast
   without glowing; soft backgrounds stay dark and low in colour.
5. **Check both themes together**: every screen in the design and every browser pass in light and
   dark, with the contrast script for each new pair.
