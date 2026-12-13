// Scholia: fill-in study notes for STEM (AI & math).
// A Typst reimplementation inspired by the loom-notes design (MIT). No source reused.
//
//   knot     = a result (theorem box, via frame-it)
//   note     = the intuition voice
//   sidenote = a Tufte-style margin note (recall = the "?" active-recall preset)

#import "@preview/marginalia:0.3.1" as marginalia: note as _note
#import "colors.typ": *
#import "fonts.typ": *
#import "visual.typ": *
#import "theorems.typ": *

// Active page layout mode ("marginalia" | "wide"); updated by `scholia`.
#let active-layout = state("scholia-layout", "marginalia")

// ===========================================================================
//  THE INTUITION VOICE
// ===========================================================================
#let note(body) = block(width: 100%, breakable: true, above: 8pt, below: 8pt, context {
  let p = active.get()
  let f = active-fonts.get()
  block(
    width: 100%, breakable: true, fill: tint(p, p.thm),
    stroke: (left: 1.6pt + p.thm), above: 0pt, below: 0pt,
    inset: (left: 11pt, right: 9pt, top: 6pt, bottom: 6pt),
  )[
    #set text(font: (..f.sans, ..f.cjk), size: 0.92em, fill: p.ink)
    #body
  ]
})

#let whisper(body) = {
  h(0pt)
  context {
    let f = active-fonts.get()
    text(font: (..f.sans, ..f.cjk), size: 0.92em, fill: active.get().thm)[#body]
  }
}

#let keyword(body) = {
  h(0pt)
  context text(weight: "bold", fill: active.get().keyword)[#body]
}

// ===========================================================================
//  PEDAGOGY (fill-in study notes)
// ===========================================================================
#let block-head(body) = block(above: 1em, below: 0.5em, sticky: true, context {
  let f = active-fonts.get()
  text(font: (..f.heading, ..f.cjk), weight: "bold", fill: active.get().thm)[#body]
})

#let trigger(body) = block(above: 0.5em, below: 0.5em, breakable: true, context {
  let f = active-fonts.get()
  text(font: (..f.heading, ..f.cjk), weight: "bold", fill: active.get().def)[Trigger.]
  h(0.3em)
  body
})

#let TODO(hint) = {
  h(0pt)
  context {
    let f = active-fonts.get()
    text(font: (..f.sans, ..f.cjk), size: 0.92em, fill: active.get().eg)[[ fill in: #hint ]]
  }
}

#let fillin(width: 2.2cm) = box(
  width: width,
  height: 0.9em,
  context box(width: 100%, height: 100%, stroke: (bottom: 0.6pt + active.get().ink)),
)

#let yourturn(body, title: [Your turn.]) = block(
  width: 100%, breakable: true, above: 9pt, below: 9pt,
  context {
    let p = active.get()
    let f = active-fonts.get()
    block(
      width: 100%, breakable: true, fill: tint(p, p.eg),
      stroke: (left: 2pt + p.eg), above: 0pt, below: 0pt,
      inset: (left: 11pt, right: 10pt, top: 7pt, bottom: 8pt),
    )[#text(font: (..f.heading, ..f.cjk), weight: "bold", fill: p.eg)[#title] #h(0.3em)#body]
  },
)

// Thin semantic aliases over `yourturn` for workbook scaffolds; share the
// exact active-layer visual box and theme font/colour state.
#let answer(body, title: [Answer.]) = yourturn(body, title: title)
#let solution(body, title: [Solution.]) = yourturn(body, title: title)

#let workspace(n: 3) = block(width: 100%, breakable: true, above: 0pt, below: 0pt, context {
  let p = active.get()
  v(1pt)
  for _ in range(n) {
    line(length: 100%, stroke: 0.3pt + p.hairline)
    v(9pt)
  }
})

// ===========================================================================
//  MARGIN NOTES (right selvage via marginalia; aside fallback in wide layout)
// ===========================================================================
// One Tufte-style margin note (unnumbered). An optional leading `symbol` marks
// its intent; colour follows the theme accent. In wide/workbook layouts where
// the marginalia side column is disabled, falls back to a quiet aside block.
#let sidenote(body, symbol: none) = context {
  let p = active.get()
  let f = active-fonts.get()
  let sfont = (..f.sans, ..f.cjk)
  if active-layout.get() == "marginalia" {
    _note(counter: none, {
      set text(font: sfont, size: 0.82em, fill: p.muted)
      set par(leading: 0.5em, justify: false)
      if symbol != none { text(fill: p.thm, weight: "bold")[#symbol]; h(0.3em) }
      body
    })
  } else {
    block(
      width: 100%, breakable: true,
      stroke: (left: 1.2pt + p.hairline),
      inset: (left: 9pt, right: 8pt, top: 4pt, bottom: 4pt),
      above: 6pt, below: 6pt,
      {
        set text(font: sfont, size: 0.86em, fill: p.muted)
        set par(leading: 0.55em)
        if symbol != none { text(fill: p.thm, weight: "bold")[#symbol]; h(0.35em) }
        body
      },
    )
  }
}

// active-recall prompt: a margin note marked with "?"
#let recall(body) = sidenote(body, symbol: [?])

// (cross-references use Typst's native labels: put `<lbl>` after a knot, `@lbl` to refer.)

// ===========================================================================
//  THE COVER
// ===========================================================================
// A pure-typographic cover. Symmetric margins so it centres on the physical
// page (not the note-offset body box marginalia sets up). `kicker` is an
// optional small tracked line above the title (course code, series, ...).
#let cover(title, subtitle: none, author: none, date: none, kicker: none) = {
  context {
    let p = active.get()
    let f = active-fonts.get()
    let hfont = (..f.heading, ..f.cjk)
    let sfont = (..f.sans, ..f.cjk)
    page(fill: p.bg, background: none, footer: none, header: none, margin: (x: 2.5cm, top: 2cm, bottom: 2.3cm))[
      #set align(center)
      #v(1fr)
      #if kicker != none {
        text(font: hfont, size: 10pt, fill: p.muted, tracking: 3pt)[#upper(kicker)]
        v(0.9cm)
      }
      #text(font: hfont, weight: "bold", size: 30pt, fill: p.thm, tracking: 1.5pt)[#title]
      #v(0.5cm)
      #line(length: 32%, stroke: 1pt + p.rule)
      #if subtitle != none {
        v(0.5cm)
        text(font: sfont, size: 13pt, fill: p.muted)[#subtitle]
      }
      #v(1fr)
      #if author != none {
        text(font: sfont, size: 11pt, fill: p.ink, tracking: 0.5pt)[#author]
      }
      #if date != none {
        v(0.3em)
        text(font: sfont, size: 9pt, fill: p.muted, tracking: 0.5pt)[#date]
      }
      #v(1.6cm)
    ]
  }
  counter(page).update(1)
}

// ===========================================================================
//  INTERNAL HELPERS FOR TRUE RUN-IN HEADINGS (LEVELS 2 AND 3)
// ===========================================================================
#let _seq-func = [].func()
#let _space-func = [ ].func()
#let _parbreak-func = parbreak().func()
#let _styled-func = text(fill: black)[a].func()
#let _context-func = (context none).func()
#let _counter-update-func = counter("scholia-probe").step().func()
#let _state-update-func = state("scholia-probe").update(none).func()
#let _runin-active = state("scholia-runin-active", false)

#let _inline-funcs = (
  text, smartquote, emph, strong, underline, strike, highlight,
  overline, smallcaps, sub, super, ref, cite, link, footnote, box, h, linebreak,
)

#let _has-label(node) = type(node) == content and node.at("label", default: none) != none

#let _is-transparent(node) = (
  type(node) == content
    and node.func() in (metadata, _counter-update-func, _state-update-func)
)

#let _last-char(node) = {
  if type(node) != content { return none }
  let f = node.func()
  if f in (footnote, metadata, _counter-update-func, _state-update-func) { return none }
  if f == text or f == raw {
    let t = node.text.trim(at: end)
    if t.len() > 0 { t.clusters().last() } else { none }
  } else if f == _seq-func {
    for ch in node.children.rev() {
      let c = _last-char(ch)
      if c != none { return c }
    }
    none
  } else if "body" in node.fields() {
    _last-char(node.body)
  } else if "child" in node.fields() {
    _last-char(node.child)
  } else {
    none
  }
}

#let _needs-runin-punct(body) = {
  let c = _last-char(body)
  c != none and not (c in (".", "?", "!", ":", ";", "…", "。", "？", "！", "：", "；"))
}

#let _probe-box = box(width: 1pt, height: 10pt)[]

// True iff applying `styles-list` to inline content triggers a paragraph break
// (e.g. `#set par(...)`, `#set align(...)`), measured directly via Typst layout.
#let _styles-break-par(styles-list) = {
  if styles-list.len() == 0 { return false }
  let b = styles-list.rev().fold(_probe-box, (acc, s) => _styled-func(acc, s))
  measure(_probe-box + b).height > 15pt
}

// Collect the chain of leading unlabelled `styled` styles down to the first
// visible node (ignoring whitespace and transparent zero-layout nodes).
#let _collect-leading-styles(node) = {
  if type(node) != content or _has-label(node) { return () }
  let f = node.func()
  if f == _styled-func {
    return (node.styles,) + _collect-leading-styles(node.child)
  }
  if f == _seq-func {
    for ch in node.children {
      if ch.func() in (_space-func, _parbreak-func) or _is-transparent(ch) {
        continue
      }
      return _collect-leading-styles(ch)
    }
  }
  ()
}

// Evaluate `_runin-active` inside `context`: true for plain run-in, or for a
// leading `#set` styles list iff those styles do not force a paragraph break.
#let _is-runin-now() = {
  let r = _runin-active.get()
  if r == false {
    false
  } else if r == true {
    true
  } else {
    not _styles-break-par(r)
  }
}

// True iff `node` begins visible inline paragraph content (ignoring leading
// whitespace and transparent zero-layout nodes such as metadata, counter
// steps/updates, and state updates, and peeking into `#set` styled scopes).
// Bare `context` nodes (such as `sidenote` / `recall`) return false, while
// Scholia's inline helpers (`whisper`, `keyword`, `TODO`, `label-it`) emit a
// leading zero-width `h(0pt)` so they match without injecting `metadata`.
#let _starts-with-inline(node) = {
  if type(node) != content { return false }
  let f = node.func()
  if f in _inline-funcs { return true }
  if f == math.equation { return not node.at("block", default: false) }
  if f == raw { return not node.at("block", default: false) }
  if f == quote { return not node.at("block", default: false) }
  if f == _styled-func { return _starts-with-inline(node.child) }
  if f == _seq-func {
    for ch in node.children {
      if ch.func() in (_space-func, _parbreak-func) or _is-transparent(ch) {
        continue
      }
      return _starts-with-inline(ch)
    }
    return false
  }
  false
}

// True iff `node` could resolve to effective heading level 2 or 3 once
// `heading.offset` is applied at layout time.
#let _maybe-runin-heading(node) = {
  if "level" in node.fields() {
    node.level in (2, 3)
  } else {
    node.at("depth", default: 1) in (1, 2, 3)
  }
}

// Flatten only unlabelled nested sequences so `#include` streams merge smoothly
// while any label attached to a sequence is strictly preserved.
#let _flatten-seq(node) = {
  if type(node) == content and node.func() == _seq-func and not _has-label(node) {
    let out = ()
    for ch in node.children {
      if ch.func() == _seq-func and not _has-label(ch) {
        out += _flatten-seq(ch)
      } else {
        out.push(ch)
      }
    }
    out
  } else {
    (node,)
  }
}

// Strip only leading whitespace/parbreaks before the first visible inline node
// inside an unlabelled `#set` styled scope while preserving transparent nodes
// and all labels.
#let _strip-leading-breaks(node) = {
  if type(node) != content or _has-label(node) { return node }
  let f = node.func()
  if f == _styled-func {
    return f(_strip-leading-breaks(node.child), node.styles)
  }
  if f == _seq-func {
    let items = _flatten-seq(node)
    let k = 0
    let n = items.len()
    let leading = ()
    while k < n {
      let ch = items.at(k)
      if ch.func() in (_space-func, _parbreak-func) {
        k += 1
      } else if _is-transparent(ch) {
        leading.push(ch)
        k += 1
      } else {
        break
      }
    }
    if k < n {
      let first = items.at(k)
      let rest = if first.func() == _styled-func and not _has-label(first) {
        (_strip-leading-breaks(first),) + items.slice(k + 1)
      } else {
        items.slice(k)
      }
      return _seq-func(leading + rest)
    }
    return _seq-func(leading)
  }
  node
}

// Merge explicit level-2 and level-3 headings with an immediately following
// inline paragraph without wrapping the paragraph body (so inline elements such
// as `counter.step()`, `state.update()`, `quote(block: false)`, `metadata`, or
// multi-paragraph `#set` scopes never split a paragraph mid-line). A zero-height
// sticky spacer block sets the vertical gap above the heading and resets book
// mode's consecutive-paragraph first-line indent for the run-in paragraph only.
// Signals run-in rendering to the outer default heading show rules via
// `_runin-active` so downstream user `#show heading` rules always keep priority,
// and never unwraps or reconstructs labelled `styled` or `sequence` nodes.
#let _apply-runin-step(node) = {
  if type(node) != content or _has-label(node) { return (false, node) }
  let f = node.func()
  if f == _styled-func {
    let (changed, new-child) = _apply-runin-step(node.child)
    if changed {
      return (true, f(new-child, node.styles))
    } else {
      return (false, node)
    }
  }
  if f != _seq-func { return (false, node) }

  let items = _flatten-seq(node)
  let out = ()
  let changed = false
  let i = 0
  let n = items.len()
  while i < n {
    let cur = items.at(i)
    if cur.func() == heading and _maybe-runin-heading(cur) {
      let j = i + 1
      let leading-meta = ()
      while j < n {
        let nxt = items.at(j)
        if nxt.func() in (_space-func, _parbreak-func) {
          j += 1
        } else if _is-transparent(nxt) {
          leading-meta.push(nxt)
          j += 1
        } else {
          break
        }
      }
      if j < n and _starts-with-inline(items.at(j)) {
        let target = items.at(j)
        let leading-styles = _collect-leading-styles(target)
        let runin-signal = if leading-styles.len() > 0 { leading-styles } else { true }
        out.push(_runin-active.update(runin-signal))
        out.push(cur)
        out.push(_runin-active.update(false))
        out.push(context {
          let eff = if "level" in cur.fields() {
            cur.level
          } else {
            cur.at("depth", default: 1) + cur.at("offset", default: heading.offset)
          }
          if not (eff in (2, 3)) {
            parbreak()
          }
        })
        for m in leading-meta { out.push(m) }
        if target.func() == _styled-func and not _has-label(target) {
          let stripped = _strip-leading-breaks(target.child)
          let (_, transformed) = _apply-runin-step(stripped)
          out.push(target.func()(transformed, target.styles))
          i = j + 1
        } else {
          i = j
        }
        changed = true
        continue
      }
    }
    if cur.func() == _styled-func and not _has-label(cur) {
      let (sub-changed, new-child) = _apply-runin-step(cur.child)
      if sub-changed {
        out.push(cur.func()(new-child, cur.styles))
        changed = true
      } else {
        out.push(cur)
      }
    } else {
      out.push(cur)
    }
    i += 1
  }
  if changed { (true, _seq-func(out)) } else { (false, node) }
}

#let _apply-runin(node) = _apply-runin-step(node).at(1)

// ===========================================================================
//  THE DOCUMENT WRAPPER
// ===========================================================================
// theme:  "light" (default) | "dark" (slate)
// prose:  "notes" (no indent, para spacing) | "book" (first-line indent, tight)
// layout: "marginalia" (default right margin column) | "wide" / "workbook"
// margin: auto (layout default) | custom page margin (applied in wide/workbook)
// header: auto (inherit outer page header) | none (suppress) | content/string or (palette, fonts) => content
// fonts:  overrides merged over `default-fonts`
#let scholia(
  theme: "light",
  prose: "notes",
  paper: "a4",
  layout: "marginalia",
  margin: auto,
  header: auto,
  fonts: none,
  body,
) = {
  assert(
    theme in palettes,
    message: "scholia: `theme` must be \"light\" or \"dark\"",
  )
  assert(
    prose in ("notes", "book"),
    message: "scholia: `prose` must be \"notes\" or \"book\"",
  )
  assert(
    layout in ("marginalia", "wide", "workbook"),
    message: "scholia: `layout` must be \"marginalia\", \"wide\", or \"workbook\"",
  )
  assert(
    header == auto or header == none or type(header) in (content, str, function),
    message: "scholia: `header` must be auto, none, content, string, or a `(palette, fonts) => content` function",
  )
  let p = palettes.at(theme)
  let f = resolve-fonts(fonts)
  let hfont = (..f.heading, ..f.cjk)
  let sfont = (..f.sans, ..f.cjk)
  let is-wide = layout in ("wide", "workbook")
  assert(
    is-wide or margin == auto,
    message: "scholia: `margin` is only supported with `layout: \"wide\"` or `layout: \"workbook\"` (marginalia controls page margins in default layout)",
  )

  active.update(p)
  active-fonts.update(f)
  active-layout.update(if is-wide { "wide" } else { "marginalia" })

  let page-args = (
    paper: paper,
    fill: p.bg,
    footer: context {
      set text(font: sfont, size: 0.8em, fill: p.muted)
      align(right)[#counter(page).display()]
    },
  )
  if is-wide {
    page-args.insert(
      "margin",
      if margin == auto { (x: 2cm, top: 2.2cm, bottom: 2.2cm) } else { margin },
    )
  }
  if header == none {
    page-args.insert("header", none)
  } else if header != auto {
    page-args.insert("header", context {
      let cp = active.get()
      let cf = active-fonts.get()
      set text(font: (..cf.sans, ..cf.cjk), size: 0.82em, fill: cp.muted)
      let hbody = if type(header) == function { header(cp, cf) } else { header }
      block(width: 100%, above: 0pt, below: 0pt)[
        #hbody
        #v(3pt)
        #line(length: 100%, stroke: 0.4pt + cp.hairline)
      ]
    })
  }
  set page(..page-args)
  show: doc => if is-wide {
    doc
  } else {
    marginalia.setup(
      inner: (far: 6mm, width: 12mm, sep: 6mm),
      outer: (far: 6mm, width: 26mm, sep: 7mm),
      top: 2cm, bottom: 2.3cm,
      doc,
    )
  }

  // Walk an inline equation's AST to detect stacked fractions (`math.frac`)
  // without relying on `repr()` string formatting.
  let has-frac(node) = {
    if type(node) == content {
      if node.func() == metadata { return false }
      if node.func() == math.frac { return true }
      for v in node.fields().values() {
        if has-frac(v) { return true }
      }
      false
    } else if type(node) == array {
      node.any(has-frac)
    } else if type(node) == dictionary {
      node.values().any(has-frac)
    } else {
      false
    }
  }

  set text(font: (..f.body, ..f.cjk), size: 11pt, fill: p.ink, lang: "en")
  show math.equation: set text(font: f.math)
  // Size inline equations containing fractions by glyph bounds so tall stacked
  // fractions do not collide with adjacent lines, while preserving display math
  // and any non-default `text(top-edge/bottom-edge)` overrides.
  show math.equation.where(block: false): it => {
    if has-frac(it.body) {
      context {
        set text(
          top-edge: if text.top-edge == "cap-height" { "bounds" } else { text.top-edge },
          bottom-edge: if text.bottom-edge == "baseline" { "bounds" } else { text.bottom-edge },
        )
        it
      }
    } else {
      it
    }
  }
  show raw: set text(font: f.mono)
  set par(
    justify: true,
    leading: 0.72em,
    first-line-indent: if prose == "book" { 1.2em } else { 0pt },
    spacing: if prose == "book" { 0.7em } else { 0.95em },
  )
  show table: set par(justify: false)
  set heading(numbering: "1.1")

  // Section: number + title over a rule; reset the per-section knot counter.
  show heading.where(level: 1): it => {
    counter(figure.where(kind: "frame")).update(0)
    block(above: 20pt, below: 8pt, width: 100%, sticky: true)[
      #if it.numbering != none {
        text(font: hfont, weight: "bold", size: 15pt, fill: p.muted)[#counter(heading).display(it.numbering)]
        h(0.7em)
      }
      #text(font: hfont, weight: "bold", size: 15pt, fill: p.thm)[#it.body]
      #v(1pt)
      #line(length: 100%, stroke: 1.1pt + p.rule)
    ]
  }

  // Level-2 and level-3 headings: outer show rules dispatch between inline
  // run-in rendering (signalled by `_runin-active` when followed by a
  // paragraph) and standalone sticky-block rendering, so downstream user
  // `#show heading.where(level: 2/3)` rules consistently take priority.
  show heading.where(level: 2): it => context {
    if _is-runin-now() {
      let has-num = it.numbering != none
      let has-body = it.body != []
      if has-num or has-body {
        block(height: 0pt, above: 11pt, below: 0pt, sticky: true)[]
        let punct = if _needs-runin-punct(it.body) or (has-num and not has-body) { [.] } else { none }
        text(font: hfont, weight: "bold", fill: p.def, {
          if has-num {
            counter(heading).display(it.numbering)
            if has-body { [ ] }
          }
          it.body
          punct
        })
        h(0.5em)
      }
    } else {
      block(above: 11pt, below: 0.5em, sticky: true, {
        text(font: hfont, weight: "bold", fill: p.def, {
          if it.numbering != none {
            counter(heading).display(it.numbering)
            if it.body != [] { [ ] }
          }
          it.body
        })
      })
    }
  }
  show heading.where(level: 3): it => context {
    if _is-runin-now() {
      if it.body != [] {
        block(height: 0pt, above: 8pt, below: 0pt, sticky: true)[]
        let punct = if _needs-runin-punct(it.body) { [.] } else { none }
        text(font: sfont, weight: "bold", fill: p.thm, {
          it.body
          punct
        })
        h(0.5em)
      }
    } else {
      block(above: 8pt, below: 0.5em, sticky: true)[
        #text(font: sfont, weight: "bold", fill: p.thm)[#it.body]
      ]
    }
  }

  show: theorem-rules
  _apply-runin(body)
}
