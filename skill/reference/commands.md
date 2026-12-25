# Scholia command reference (Typst)

```typ
#import "@preview/scholia:0.2.0": *
#show: scholia   // .with(prose: "book", layout: "workbook", paper: "us-letter", fonts: (…))
```

Options on `scholia`: `theme: "light"|"dark"` (default light; dark = slate, swapping the
whole colour card), `prose: "notes"|"book"` (default notes: no indent + para spacing;
book: first-line indent + tight), `layout: "marginalia"|"wide"|"workbook"`, `margin`,
`header`, `paper`, and `fonts:` (overrides the per-role fallback lists via `active-fonts`
state). 中文 works out of the box (Songti SC fallback). Body/math default to STIX Two
(Libertinus / New CM Math fallback).

## Cover & structure
- `cover(title, subtitle: …, author: …, date: …, kicker: …)`: pure-typographic title page (centred).
- `=`, `==`, `===`: section / subsection / subsubsection. Top-level section numbers + titles
  sit over a coloured rule (`1.1` numbering); `==` and `===` are true run-in headings before
  inline paragraphs and fall back to standalone sticky headings before blocks.

## Knots (theorem-likes, built on frame-it; shared, section-tied numbering)
- `theorem`, `lemma`, `proposition`, `corollary`, `conjecture`, `claim` -> **blue** (thm) knot.
- `definition`, `axiom`, `assumption`, `notation` -> **teal** (def) knot.
- `example` -> **amber** (eg) knot.
- `remark[…]` -> unboxed, teal italic head.
- `proof[…]` -> ends on a small solid square (qed).
- Call as `theorem[title][body]`; omit the title with `theorem[body]`, e.g.
  `definition[sheaf][…]`. An optional middle slot is a **tag** (source / claim-ID),
  styled by `label-it`: `theorem[Bézout][GSM 211, Thm. 2.16][…]`.
- **Cross-reference (native):** label a knot with `<thm:soa>` after it, refer with
  `@thm:soa` -> renders "Theorem 2.1", clickable. Use native labels for every
  cross-reference.

## The intuition voice
- `note[…]`: the informal "what's really going on", on a soft wash. Read-only layer.
- `whisper[…]`: a short inline aside in the note voice.
- `keyword[…]`: bold, in the theme's keyword colour, for a term being introduced.
- `label-it[…]`: a small bold sans badge in the theme's tag colour (the theorem tag style); usable inline anywhere.

## Pedagogy (fill-in study notes)
- `block-head[…]`: a quiet sub-heading inside a section.
- `trigger[…]`: a "when you'd reach for this" cue (**Trigger.** label).
- `TODO[hint]`: a gap to fill inside a proof/derivation (`[ fill in: hint ]`, amber).
- `fillin(width: 2.2cm)`: an empty ruled blank to write the answer in (default 2.2cm).
- `yourturn(body, title: [Your turn.])`: the amber active-input box (`answer[…]` and `solution[…]` are semantic aliases).
- `workspace(n: 3)`: `n` faint ruled lines to write on (for print; delete if typing).

## Margin notes
- `sidenote[…]`: one Tufte-style margin note (unnumbered; degrades to a bordered aside in `wide`/`workbook` layout). Optional `symbol:` marker.
- `recall[question]`: preset `sidenote` marked with `?` (active-recall prompt).
- For cross-references, use native labels (`<lbl>` … `@lbl`), not a bespoke mechanism.

## Tables
Use Typst's native `table` (Scholia defaults table cells to ragged-right). Pattern for a cheat-sheet / dictionary:
```typ
#table(
  columns: (auto, auto, 1fr),     // last column wraps
  stroke: none,
  table.header[*Tool*][*Setting*][*When to use*],
  [A], [a setting], [a wrapping description that flows if long],
)
```
Colour a header cell with a theme role (see below). Add rules with `table.hline()`.

## Theme & palette
Two colour cards switch via `theme: "light"|"dark"` (dark = slate). Roles per card:
`bg ink muted hairline thm def eg rule tag keyword`. To use a colour yourself,
`import "@preview/scholia:0.2.0": palettes, active`, then `palettes.light.thm` (a fixed value) or, inside
`context`, `active.get().thm` (the current theme). Retune the cards in `src/colors.typ`.
