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
  assert(
    overrides == none or type(overrides) == dictionary,
    message: "scholia: `fonts` must be none or a dictionary overriding default-fonts",
  )
  let f = default-fonts
  if overrides != none {
    for (k, v) in overrides {
      assert(
        k in default-fonts,
        message: "scholia: unknown font role `" + k + "` (expected one of: body, math, heading, sans, mono, cjk)",
      )
      assert(
        type(v) == str or (type(v) == array and v.all(x => type(x) == str)),
        message: "scholia: font role `" + k + "` must be a string or an array of strings",
      )
      f.insert(k, if type(v) == str { (v,) } else { v })
    }
  }
  f
}
