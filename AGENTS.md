# Maintenance notes

## Author metadata

Use `EY2234 <@Eryc123Y>` in the `authors` field of `typst.toml` for every
release. The same name is used by the author's other Typst packages
(`unofficial-monash-touying`, `unofficial-monash-report`).

Versions already on Typst Universe keep the name they were published with and
cannot be edited: `scholia:0.1.0` shows `Eric Yang <@Eryc123Y>`. The unified
name reaches Universe with the next release pull request to `typst/packages`;
no separate pull request is needed for it.

## Future directions (backlog, low priority)

Recorded 2026-12-05 for whenever the package is revisited for a `0.1.1` or `1.0`
release (current `0.1.0` works well in daily use):

1. **Inline-fraction line spacing and table alignment (`src/lib.typ`) (done)**
   - Implemented in `src/lib.typ`: inline `math.equation.where(block: false)`
     elements whose AST contains `math.frac` automatically set
     `text(top-edge: "bounds", bottom-edge: "bounds")` when the active text
     edges are still at Typst's defaults (`"cap-height"` / `"baseline"`),
     leaving display math (`block: true`) and user edge overrides intact.
   - Added `show table: set par(justify: false)` as a default so justified body
     prose does not stretch narrow table cells while keeping user overrides
     straightforward.
   - Added regression example [`examples/inline-frac-table.typ`](examples/inline-frac-table.typ).

2. **Complete font theming (`src/fonts.typ`, `src/lib.typ`, `src/theorems.typ`, `src/visual.typ`) (done)**
   - Added `active-fonts` state in `src/fonts.typ` and updated `resolve-fonts`
     to validate role keys/types and accept font strings, Typst font descriptor
     dicts `(name: ..., covers: ...)`, or arrays of them while preserving defaults.
   - Propagated `active-fonts` across every component (`note`, `whisper`,
     `sidenote`, `recall`, `TODO`, `cover`, `knot-style`, `label-it`, `proof`,
     `block-head`, `trigger`, `yourturn`, `answer`, `solution`, headers,
     footers, and headings) so no component reads `default-fonts` directly.
   - Added regression example [`examples/font-theming.typ`](examples/font-theming.typ).

3. **Run-in subheadings (`src/lib.typ`) (done)**
   - Implemented true run-in level-2 and level-3 headings via `_apply-runin`
     signalling the outer default `heading` show rules through `_runin-active`
     without wrapping the following paragraph body (using a zero-height sticky
     spacer block for spacing and book-mode first-line-indent reset), so
     mid-paragraph inline nodes (`counter.step()`, `state.update()`,
     `quote(block: false)`, `metadata`, styled spans) never split a paragraph
     mid-line, downstream `#show heading.where(level: 2/3)` rules keep priority,
     and no `metadata(...)` is injected into `query(metadata)`.
   - Preserves labels on all `styled` nodes, sequences, and child elements
     (never unwrapping or reconstructing labelled wrappers), plus numbering,
     `outline()` visibility, native `@label` cross-references, `#include`
     streams, multi-paragraph `#set` `styled` scopes, leading transparent nodes
     and inline quotes, `heading.offset` effective levels, terminal punctuation
     checks (including `raw.text`, fullwidth `；`, and empty unnumbered
     headings), flush-left run-in alignment in `prose: "book"` mode, and
     sticky-block fallbacks before non-paragraph blocks (consecutive headings,
     lists, enums, tables, figures/knots, callouts, block quotes, display math,
     raw blocks, or end of document).
   - Made `figure.where(kind: "frame")` breakable in `src/theorems.typ` so long
     `Remark` and boxed knots paginate cleanly across pages.
   - Added regression example [`examples/runin-headings.typ`](examples/runin-headings.typ).

4. **Optional workbook ergonomics (`src/lib.typ`) (done)**
   - Added `layout: "marginalia" | "wide" | "workbook"` (default `"marginalia"`),
     `margin: auto` (applied in wide/workbook mode, defaulting to symmetric
     `(x: 2cm, top: 2.2cm, bottom: 2.2cm)`, and asserted as `auto` under
     `"marginalia"`), and `header: auto` (default,
     preserving any inherited outer `#set page(header: ...)`), `header: none`
     (explicit suppression), or custom content/string/`(palette, fonts) => content`
     callback (always hidden on `cover`), with explicit `assert` validation on
     `theme`, `prose`, `layout`, `margin`, `header`, and `fonts`.
   - Added `active-layout` state so `sidenote` and `recall` degrade gracefully to
     quiet bordered aside blocks when `marginalia` is disabled.
   - Evaluated `answer` / `solution` aliases and implemented them as thin wrappers
     over `yourturn(body, title: ...)` (`Answer.` / `Solution.`). Rationale:
     downstream `#let answer(body) = yourturn(body)` kept a hardcoded `"Your turn."`
     label, whereas exposing `title:` on `yourturn` adds minimal surface area,
     reuses the exact active-layer box and theme state, and remains safely
     shadowable by downstream files.
   - Added regression example [`examples/workbook-wide.typ`](examples/workbook-wide.typ).

5. **Next Typst Universe release (`0.2.0`)**
   - `0.2.0` manifest, `CHANGELOG.md`, CI workflow, and all package imports are
     prepared on `main`, bundling the `37e167f` metadata update (`EY2234 <@Eryc123Y>`
     in `typst.toml`, cleaned `LICENSE`) together with all completed backlog items
     (new theorem knots, inline-fraction bounds and table defaults, complete font
     theming, true run-in subheadings, and wide/workbook ergonomics) for the
     `typst/packages` release PR.
