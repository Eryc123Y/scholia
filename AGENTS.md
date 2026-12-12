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

2. **Complete font theming (`src/lib.typ`, `src/theorems.typ`, `src/visual.typ`)**
   - `scholia(fonts: ...)` currently only reaches body, math, headings, and the
     footer. Pass resolved font overrides via state to `note`, `whisper`,
     `sidenote`, `TODO`, `cover`, `knot-style`, and `label-it`, which still read
     `default-fonts` directly.

3. **Run-in subheadings (`src/lib.typ`)**
   - Level 2 and 3 headings are currently styled blocks rather than true run-in
     headings (see `README.md` known limitations).

4. **Optional workbook ergonomics (evaluate for `1.0`)**
   - Optional flag or margin preset for wider pages without `marginalia` side
     margins and with custom page headers.
   - Consider whether thin `answer` / `solution` helpers belong in the package
     or stay as downstream aliases to `yourturn`.

5. **Next Typst Universe release**
   - Bundle the `37e167f` metadata update (`EY2234 <@Eryc123Y>` in `typst.toml`,
     cleaned `LICENSE`) and the core inline-fraction / table defaults with the
     next substantive release PR to `typst/packages`.
