// Font roles as fallback lists: the "nice" face first, an embedded face last.
// Typst embeds Libertinus Serif, New Computer Modern (+ Math), and DejaVu Sans Mono,
// so every list degrades to something that exists everywhere with zero install.
// (A Typst package cannot ship fonts; downstream users only have embedded +
//  their own system fonts. Missing first choices just warn and fall back.)

#let default-fonts = (
  body: ("STIX Two Text", "Libertinus Serif"),
  math: ("STIX Two Math", "New Computer Modern Math"),
  heading: ("Optima", "Libertinus Serif"),
  sans: ("Avenir Next", "Libertinus Serif"), // the informal "intuition voice"
  mono: ("Menlo", "DejaVu Sans Mono"),
  cjk: ("Songti SC",), // appended after body/sans for 中文 glyph fallback
)

// The active resolved font map; the document wrapper updates it from `fonts`.
#let active-fonts = state("scholia-fonts", default-fonts)

// Shallow-merge user overrides over the defaults, normalizing single strings to tuples.
#let resolve-fonts(overrides) = {
  let f = default-fonts
  if overrides != none {
    for (k, v) in overrides {
      f.insert(k, if type(v) == str { (v,) } else { v })
    }
  }
  f
}
