#!/usr/bin/env bash
# Local regression suite for scholia (excluded from Typst Universe bundle).
# Compiles all tracked docs and runs automated layout, coordinate, convergence,
# validation, and compliance checks in an isolated temporary directory.
# Usage: scripts/check-regressions.sh [--ignore-system-fonts]
set -euo pipefail

TYPST_BIN="${TYPST_BIN:-typst}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TMPD="$(mktemp -d)"
trap 'rm -rf "$TMPD"' EXIT

FONT_FLAGS=()
for arg in "$@"; do
  case "$arg" in
    --ignore-system-fonts) FONT_FLAGS+=(--ignore-system-fonts) ;;
    *) echo "unknown argument: $arg" >&2; exit 2 ;;
  esac
done

PKG_VERSION="$(sed -n 's/^version = "\(.*\)"/\1/p' "$ROOT/typst.toml")"
mkdir -p "$TMPD/pkg/preview/scholia" "$TMPD/out"
ln -sfn "$ROOT" "$TMPD/pkg/preview/scholia/$PKG_VERSION"
INSTALLED_FONTS="$("$TYPST_BIN" fonts ${FONT_FLAGS[@]+"${FONT_FLAGS[@]}"})"

compile_strict() {
  local src="$1"
  local dst="$2"
  shift 2
  local pkg_path="${PKG_PATH:-$TMPD/pkg}"
  local err
  if ! err="$("$TYPST_BIN" compile ${FONT_FLAGS[@]+"${FONT_FLAGS[@]}"} "$@" --package-path "$pkg_path" "$src" "$dst" 2>&1)"; then
    echo "FAIL: compile error for $src:" >&2
    echo "$err" >&2
    exit 1
  fi
  if [ -n "$err" ]; then
    # When optional preferred faces are absent (Linux CI or --ignore-system-fonts),
    # allow only `warning: unknown font family:` for faces absent from `typst fonts`.
    if ! python3 - "$INSTALLED_FONTS" "$err" << 'PY'
import re, sys
installed = {line.strip().lower() for line in sys.argv[1].splitlines() if line.strip()}
optional = {
    "stix two text", "stix two math", "optima", "avenir next", "menlo",
    "songti sc", "georgia", "american typewriter", "courier new",
}
log = sys.argv[2]
warnings = re.findall(r"^warning: (.*)$", log, re.M)
errors = re.findall(r"^error: (.*)$", log, re.M)
if errors or not warnings:
    sys.exit(1)
for w in warnings:
    m = re.fullmatch(r"unknown font family: (.+)", w.strip())
    if not m:
        sys.exit(1)
    fam = m.group(1).strip().lower()
    if fam in installed or fam not in optional:
        sys.exit(1)
PY
    then
      echo "FAIL: unexpected warnings/output for $src:" >&2
      echo "$err" >&2
      exit 1
    fi
  fi
}

echo "=== Tracked documents (0 warnings, 0 errors) ==="
for rel in \
  template/main.typ \
  examples/example.typ \
  examples/inline-frac-table.typ \
  examples/font-theming.typ \
  examples/runin-headings.typ \
  examples/workbook-wide.typ; do
  name="$(basename "$rel" .typ)"
  compile_strict "$ROOT/$rel" "$TMPD/out/${name}.pdf"
  echo "OK: $rel"
done

echo "=== R3-1: #set page(...) after ==/=== (no crash, standalone sticky) ==="
cat > "$TMPD/r3-set-page.typ" << 'EOF'
#import "@preview/scholia:0.2.0": *
#show: scholia.with(prose: "book")

== HeadingBeforeCols

#set page(columns: 2)

Hello in columns.

== HeadingBeforeHeader

#set page(header: [Custom Header])

Hello with custom page header.

=== HeadingBeforeFill

#set page(fill: luma(240))

Hello on tinted page.
EOF
compile_strict "$TMPD/r3-set-page.typ" "$TMPD/out/r3-set-page.pdf"
python3 - "$TMPD/out/r3-set-page.pdf" << 'PY'
import subprocess, sys
txt = subprocess.check_output(["pdftotext", sys.argv[1], "-"], text=True)
for bad in ("HeadingBeforeCols.", "HeadingBeforeHeader.", "HeadingBeforeFill."):
    assert bad not in txt, f"Stray run-in dot on #set page heading: {bad}\n{txt}"
for good in ("Hello in columns.", "Hello with custom page header.", "Hello on tinted page."):
    assert good in txt, f"Missing body text: {good}"
print("OK: R3-1 #set page (columns, header, fill)")
PY

echo "=== R3-2: labelled styled scopes (parbreak standalone + inline run-in + #link) ==="
cat > "$TMPD/r3-labelled-styled.typ" << 'EOF'
#import "@preview/scholia:0.2.0": *
#show: scholia.with(layout: "wide", prose: "book")

Top paragraph.

== RefStandalone

#table(columns: 1, [ref])

Hello#context state("p-ref").update(here().position()) flush left ref.

== LabelledParBreak

#[
  #set par(justify: false)
  Hello#context state("p-lp").update(here().position()) labelled par.
] <lbl:par>

== LabelledInlineRed

#[#set text(fill: red); Hello#context state("p-lr").update(here().position()) labelled red.] <lbl:red>

Jump: #link(<lbl:par>)[par] and #link(<lbl:red>)[red].

#context {
  let hs = query(heading)
  let hlp = hs.at(1).location().position()
  let hlr = hs.at(2).location().position()
  let xref = state("p-ref").final().x
  let plp = state("p-lp").final()
  let plr = state("p-lr").final()
  let lbl-par-pos = query(<lbl:par>).first().location().position()
  let lbl-red-pos = query(<lbl:red>).first().location().position()
  assert(plp.y - hlp.y > 12pt, message: "Labelled #set par did not stay standalone: " + repr(plp.y) + " vs " + repr(hlp.y))
  assert(calc.abs((plp.x - xref).pt()) < 0.01, message: "Labelled #set par indented: " + repr(plp.x) + " vs " + repr(xref))
  assert(calc.abs((lbl-par-pos.x - hlp.x).pt()) < 0.01, message: "Labelled #set par start x shifted: " + repr(lbl-par-pos.x) + " vs " + repr(hlp.x))
  assert(calc.abs((plr.y - lbl-red-pos.y).pt()) < 0.01 and lbl-red-pos.x > hlr.x + 40pt, message: "Labelled #set text did not run in: " + repr(lbl-red-pos) + " vs " + repr(hlr))
  assert.eq(query(metadata).len(), 0)
  [R3_2_OK xref=#xref plpx=#plp.x parx=#lbl-par-pos.x redx=#lbl-red-pos.x]
}
EOF
compile_strict "$TMPD/r3-labelled-styled.typ" "$TMPD/out/r3-labelled-styled.pdf"
python3 - "$TMPD/out/r3-labelled-styled.pdf" << 'PY'
import subprocess, sys
txt = subprocess.check_output(["pdftotext", sys.argv[1], "-"], text=True)
assert "R3_2_OK" in txt, txt
assert "LabelledParBreak." not in txt, f"Stray dot on labelled #set par: {txt}"
assert "LabelledInlineRed. Hello labelled red." in txt, f"Labelled #set text did not run in: {txt}"
for l in txt.splitlines():
    if "R3_2_OK" in l:
        print("OK: R3-2", l.strip())
PY

echo "=== R3-3: immunity to #show box overrides ==="
cat > "$TMPD/r3-show-box-block.typ" << 'EOF'
#import "@preview/scholia:0.2.0": *
#show: scholia.with(layout: "wide", prose: "book")
#show box: it => block(it.body)

== HeadingWithBoxBlock

#set text(fill: red)

Hello#context state("p-b").update(here().position()) red with show box block.

#context {
  let hpos = query(heading).first().location().position()
  let pb = state("p-b").final()
  assert(pb.x > hpos.x + 80pt, message: "#show box => block broke run-in: " + repr(hpos) + " vs " + repr(pb))
  [R3_3A_OK hx=#hpos.x pbx=#pb.x]
}
EOF
compile_strict "$TMPD/r3-show-box-block.typ" "$TMPD/out/r3-show-box-block.pdf"

cat > "$TMPD/r3-show-box-strip.typ" << 'EOF'
#import "@preview/scholia:0.2.0": *
#show: scholia.with(layout: "wide", prose: "book")
#show box: it => it.body

Top paragraph.

#table(columns: 1, [ref])

Hello#context state("xref").update(here().position().x) flush left ref.

== HeadingWithBoxStrip

#set par(justify: false)

Hello#context state("p-b").update(here().position()) after set par with show box strip.

#context {
  let hpos = query(heading).first().location().position()
  let pb = state("p-b").final()
  let xr = state("xref").final()
  assert(pb.y - hpos.y > 12pt, message: "#show box => it.body caused false run-in")
  assert(calc.abs((pb.x - xr).pt()) < 0.01, message: "Hello indented: " + repr(pb.x) + " vs " + repr(xr))
  [R3_3B_OK hy=#hpos.y pby=#pb.y pbx=#pb.x xr=#xr]
}
EOF
compile_strict "$TMPD/r3-show-box-strip.typ" "$TMPD/out/r3-show-box-strip.pdf"
python3 - "$TMPD/out/r3-show-box-block.pdf" "$TMPD/out/r3-show-box-strip.pdf" << 'PY'
import subprocess, sys
t1 = subprocess.check_output(["pdftotext", sys.argv[1], "-"], text=True)
t2 = subprocess.check_output(["pdftotext", sys.argv[2], "-"], text=True)
assert "R3_3A_OK" in t1 and "HeadingWithBoxBlock. Hello red" in t1, t1
assert "R3_3B_OK" in t2 and "HeadingWithBoxStrip." not in t2, t2
print("OK: R3-3 #show box immunity verified")
PY

echo "=== R2-1/2/3/4: parbreak, show-heading spacing, #set par vs text, red sidenote vs inline helpers ==="
cat > "$TMPD/r2-parbreak.typ" << 'EOF'
#import "@preview/scholia:0.2.0": *
#show: scholia
#show heading.where(level: 1): it => [SECTION#box(width: 0pt, context state("y-sec").update(here().position().y))]
#show heading.where(level: 4): it => [LEVEL4#box(width: 0pt, context state("y-l4").update(here().position().y))]

= Title

Paragraph#box(width: 0pt, context state("y-p1").update(here().position().y)) after level 1.

#{
  set heading(offset: 2)
  [
    == Shifted To Level 4

    Paragraph#box(width: 0pt, context state("y-p4").update(here().position().y)) after offset-2 level 4.
  ]
}

#context {
  assert(state("y-p1").final() - state("y-sec").final() > 8pt)
  assert(state("y-p4").final() - state("y-l4").final() > 8pt)
}
EOF
compile_strict "$TMPD/r2-parbreak.typ" "$TMPD/out/r2-parbreak.pdf"

cat > "$TMPD/r2-spacing.typ" << 'EOF'
#import "@preview/scholia:0.2.0": *
#show: scholia.with(layout: "wide", prose: "book")
#show heading.where(level: 2): it => block(above: 10pt, below: 4pt, it.body)
#show heading.where(level: 3): it => block(above: 10pt, below: 4pt, it.body)

Prev1#box(width: 0pt, context state("y-p1").update(here().position().y))

== Run#box(width: 0pt, context state("y-h2p").update(here().position().y))

Text after H2.

Prev2#box(width: 0pt, context state("y-p2").update(here().position().y))

== Run#box(width: 0pt, context state("y-h2n").update(here().position().y))

#note[Note after H2.]

Prev3#box(width: 0pt, context state("y-p3").update(here().position().y))

=== Run3#box(width: 0pt, context state("y-h3p").update(here().position().y))

Text after H3.

Prev4#box(width: 0pt, context state("y-p4").update(here().position().y))

=== Run3#box(width: 0pt, context state("y-h3n").update(here().position().y))

#note[Note after H3.]

#context {
  let g2p = state("y-h2p").final() - state("y-p1").final()
  let g2n = state("y-h2n").final() - state("y-p2").final()
  let g3p = state("y-h3p").final() - state("y-p3").final()
  let g3n = state("y-h3n").final() - state("y-p4").final()
  assert(calc.abs((g2p - g2n).pt()) < 0.01)
  assert(calc.abs((g3p - g3n).pt()) < 0.01)
}
EOF
compile_strict "$TMPD/r2-spacing.typ" "$TMPD/out/r2-spacing.pdf"

cat > "$TMPD/r2-inline-and-sidenote.typ" << 'EOF'
#import "@preview/scholia:0.2.0": *
#show: scholia.with(layout: "wide")

= Probe Four

== HeadingBeforeRedAside#box(width: 0pt, context state("y-ha").update(here().position().y))

#set text(fill: red)

#sidenote[#box(width: 0pt, context state("y-as").update(here().position().y))Aside body in wide mode.]

#set text(fill: rgb("#16202E"))

== WhisperLead#box(width: 0pt, context state("y-hw").update(here().position().y))

#whisper[#box(width: 0pt, context state("y-w1").update(here().position().y))A long multi-word whisper aside that starts on the exact same baseline as the heading and wraps cleanly across onto a second line with zero clipping inside the full wide measure#box(width: 0pt, context state("y-w2").update(here().position().y)).]

=== KeywordLead#box(width: 0pt, context state("y-hk").update(here().position().y))

#keyword[#box(width: 0pt, context state("y-k1").update(here().position().y))Bold keyword] continues.

=== TodoLead#box(width: 0pt, context state("y-ht").update(here().position().y))

#TODO[#box(width: 0pt, context state("y-t1").update(here().position().y))step] continues.

=== BadgeLead#box(width: 0pt, context state("y-hl").update(here().position().y))

#label-it[#box(width: 0pt, context state("y-l1").update(here().position().y))TAG-1] continues.

#context {
  assert.eq(query(metadata).len(), 0)
  assert(state("y-as").final() - state("y-ha").final() > 8pt)
  assert(calc.abs((state("y-w1").final() - state("y-hw").final()).pt()) < 0.01)
  assert(state("y-w2").final() - state("y-w1").final() > 8pt)
  assert(calc.abs((state("y-k1").final() - state("y-hk").final()).pt()) < 0.01)
  assert(calc.abs((state("y-t1").final() - state("y-ht").final()).pt()) < 0.01)
  assert(calc.abs((state("y-l1").final() - state("y-hl").final()).pt()) < 0.01)
}
EOF
compile_strict "$TMPD/r2-inline-and-sidenote.typ" "$TMPD/out/r2-inline-and-sidenote.pdf"
python3 - "$TMPD/out/r2-inline-and-sidenote.pdf" << 'PY'
import subprocess, sys
txt = subprocess.check_output(["pdftotext", sys.argv[1], "-"], text=True)
assert "HeadingBeforeRedAside." not in txt, txt
print("OK: R2-1/2/3/4 parbreak, spacing, red sidenote, inline helpers + zero metadata")
PY

echo "=== R1: mid-para nodes, multi-page Remark, has-frac, outer header, font validation ==="
cat > "$TMPD/r1-misc.typ" << 'EOF'
#import "@preview/scholia:0.2.0": *
#set page(header: [OUTER HEADER])
#show: scholia.with(
  prose: "book",
  fonts: (
    body: (name: "Georgia", covers: "latin-in-cjk"),
    cjk: (),
  ),
)
#cover("Cover", author: "Eric Yang", date: "2026")
#let c = counter("r1")
#let s = state("r1", 0)

= Misc Checks

== Mid-paragraph flow

Alpha #c.step() beta #s.update(1) gamma #quote[delta] epsilon.

=== Call `hi!`

No stray dot after raw exclamation mark.

#heading(level: 2, numbering: none)[]

No orphan dot after empty unnumbered heading.

#{
  set text(top-edge: "ascender")
  [Edge check: $1/2 #context { assert.eq(text.top-edge, "ascender"); assert.eq(text.bottom-edge, "bounds") }$.]
}

Meta skip: $x + #metadata($1/2$) #context { assert.eq(text.top-edge, "cap-height"); assert.eq(text.bottom-edge, "baseline") }$.

#remark[
  #for i in range(1, 52) [
    Long remark line #i paginating cleanly across pages.\
  ]
  REMARK_END.
]
EOF
compile_strict "$TMPD/r1-misc.typ" "$TMPD/out/r1-misc.pdf"
python3 - "$TMPD/out/r1-misc.pdf" << 'PY'
import subprocess, sys, re
p1 = subprocess.check_output(["pdftotext", "-f", "1", "-l", "1", sys.argv[1], "-"], text=True)
p2 = subprocess.check_output(["pdftotext", "-f", "2", "-l", "2", sys.argv[1], "-"], text=True)
full = subprocess.check_output(["pdftotext", sys.argv[1], "-"], text=True)
pages = int(re.search(r"Pages:\s+(\d+)", subprocess.check_output(["pdfinfo", sys.argv[1]], text=True)).group(1))
assert "OUTER HEADER" not in p1 and "OUTER HEADER" in p2
assert "1.1 Mid-paragraph flow. Alpha beta gamma" in full and "delta" in full
assert "Call hi! No stray dot" in full and "hi!." not in full
assert "REMARK_END." in full and pages >= 3
print(f"OK: R1 misc checks ({pages} pages)")
PY

for bad in \
  'header: 42|scholia: `header` must be' \
  'layout: "bogus"|scholia: `layout` must be' \
  'layout: "marginalia", margin: 1.5cm|scholia: `margin` is only supported' \
  'fonts: (typo: "Georgia")|scholia: unknown font role' \
  'fonts: (body: "")|scholia: font role' \
  'fonts: (body: (name: ""))|scholia: font role' \
  'fonts: (body: (name: "Georgia", covers: "bad"))|scholia: font role' \
  'fonts: (body: ())|scholia: font role'; do
  opt="${bad%%|*}"
  expect="${bad#*|}"
  cat > "$TMPD/neg.typ" << EOF
#import "@preview/scholia:0.2.0": *
#show: scholia.with($opt)
Hello
EOF
  if out="$("$TYPST_BIN" compile --package-path "$TMPD/pkg" "$TMPD/neg.typ" "$TMPD/neg.pdf" 2>&1)"; then
    echo "FAIL: expected validation error for $opt" >&2
    exit 1
  else
    [[ "$out" == *"$expect"* ]] || { echo "FAIL: wrong message for $opt: $out" >&2; exit 1; }
  fi
done
echo "OK: all 8 negative validation asserts"

echo "=== R4: multi-call #scholia[...] isolation (no key collision) ==="
cat > "$TMPD/r4-multicall.typ" << 'EOF'
#import "@preview/scholia:0.2.0": *

#scholia(layout: "wide", prose: "book")[
  Top paragraph.

  #table(columns: 1, [ref])

  Hello#context state("mc-xref").update(here().position().x) flush left.

  == FirstBreaking

  #set par(justify: false)

  Hello#context state("mc-p1").update(here().position()) from call one.
]

#scholia(layout: "wide", prose: "book")[
  == SecondInline

  #set text(fill: red)

  World#context state("mc-p2").update(here().position()) from call two.

  #context {
    let hs = query(heading)
    let h1 = hs.at(0).location().position()
    let h2 = hs.at(1).location().position()
    let xref = state("mc-xref").final()
    let p1 = state("mc-p1").final()
    let p2 = state("mc-p2").final()
    assert(p1.y - h1.y > 12pt, message: "Call 1 breaking heading falsely ran in: " + repr(p1) + " vs " + repr(h1))
    assert(calc.abs((p1.x - xref).pt()) < 0.01, message: "Call 1 Hello indented: " + repr(p1.x) + " vs " + repr(xref))
    assert(p2.page == h2.page and p2.x > h2.x + 60pt, message: "Call 2 inline styled heading did not run in: " + repr(p2) + " vs " + repr(h2))
    assert.eq(query(metadata).len(), 0)
    [R4_MC_OK p1y=#p1.y h1y=#h1.y p2x=#p2.x h2x=#h2.x]
  }
]
EOF
compile_strict "$TMPD/r4-multicall.typ" "$TMPD/out/r4-multicall.pdf"
python3 - "$TMPD/out/r4-multicall.pdf" << 'PY'
import subprocess, sys
txt = subprocess.check_output(["pdftotext", sys.argv[1], "-"], text=True)
assert "R4_MC_OK" in txt, txt
assert "FirstBreaking." not in txt, f"Call 1 heading got stray dot: {txt}"
assert "SecondInline. World from call two." in txt, f"Call 2 heading did not run in: {txt}"
for l in txt.splitlines():
    if "R4_MC_OK" in l:
        print("OK: R4 multi-call", l.strip())
PY

echo "=== Stress test: 500 alternating run-in & breaking headings (0 warnings + exact PDF output) ==="
python3 - "$TMPD/r3-stress500.typ" << 'PY'
import sys
lines = [
    '#import "@preview/scholia:0.2.0": *',
    '#show: scholia.with(layout: "wide", prose: "book")',
    '= Stress 500',
]
for i in range(500):
    if i % 3 == 0:
        lines.append(f'== Breaking {i}\n\n#set par(justify: false)\n\nPara {i}.')
    elif i % 3 == 1:
        lines.append(f'== InlineStyled {i}\n\n#set text(fill: rgb("#16202E"))\n\nPara {i}.')
    else:
        lines.append(f'=== Plain {i}\n\nPara {i}.')
with open(sys.argv[1], "w", encoding="utf-8") as f:
    f.write("\n\n".join(lines) + "\n")
PY
compile_strict "$TMPD/r3-stress500.typ" "$TMPD/out/r3-stress500.pdf"
python3 - "$TMPD/out/r3-stress500.pdf" << 'PY'
import re, subprocess, sys
txt = subprocess.check_output(["pdftotext", sys.argv[1], "-"], text=True)
norm = re.sub(r"[ \t]+", " ", txt)
styled_ok = 0
plain_ok = 0
breaking_ok = 0
for i in range(500):
    if i % 3 == 0:
        assert f"Breaking {i}." not in norm, f"Stray run-in dot on Breaking {i}"
        assert f"Breaking {i}" in norm and f"Para {i}." in norm, f"Missing Breaking {i}"
        breaking_ok += 1
    elif i % 3 == 1:
        assert f"InlineStyled {i}. Para {i}." in norm, f"InlineStyled {i} did not run in!"
        styled_ok += 1
    else:
        assert f"Plain {i}. Para {i}." in norm, f"Plain {i} did not run in!"
        plain_ok += 1
assert styled_ok == 167 and breaking_ok == 167 and plain_ok == 166
print(f"OK: 500-heading stress test (0 warnings; {styled_ok}/167 InlineStyled, {breaking_ok}/167 Breaking, {plain_ok}/166 Plain verified)")
PY

echo "=== Package manifest, README sample, isolated init, and compliance audit ==="
awk '/^```typ$/ && !done {in_code=1; next} /^```$/ && in_code {in_code=0; done=1; next} in_code {print}' "$ROOT/README.md" > "$TMPD/readme-sample.typ"
[[ -s "$TMPD/readme-sample.typ" ]] || { echo "FAIL: empty README sample" >&2; exit 1; }
compile_strict "$TMPD/readme-sample.typ" "$TMPD/out/readme-sample.pdf"
echo "OK: README sample compiled"

SHIP_DIR="$TMPD/isolated/preview/scholia/$PKG_VERSION"
python3 - "$ROOT" "$SHIP_DIR" << 'PY'
import pathlib, shutil, subprocess, sys, tomllib
root = pathlib.Path(sys.argv[1])
ship = pathlib.Path(sys.argv[2])
manifest = tomllib.loads((root / "typst.toml").read_text(encoding="utf-8"))
excludes = set(manifest["package"].get("exclude", []))
tracked = subprocess.check_output(["git", "-C", str(root), "ls-files"], text=True).splitlines()
for rel in tracked:
    if rel.startswith("."):
        continue
    top = rel.split("/", 1)[0]
    if rel in excludes or top in excludes:
        continue
    dst = ship / rel
    dst.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(root / rel, dst)
PY
INIT_DIR="$TMPD/fresh-init"
TYPST_PACKAGE_PATH="$TMPD/isolated" "$TYPST_BIN" init "@preview/scholia:$PKG_VERSION" "$INIT_DIR" >/dev/null
PKG_PATH="$TMPD/isolated" compile_strict "$INIT_DIR/main.typ" "$TMPD/out/fresh-init.pdf" --root "$INIT_DIR"
echo "OK: isolated typst init and compile"

python3 - "$ROOT" "$PKG_VERSION" << 'PY'
import pathlib, re, struct, subprocess, sys
root = pathlib.Path(sys.argv[1])
pkg_ver = sys.argv[2]
thumb = (root / "thumbnail.png").read_bytes()
assert len(thumb) <= 3145728, f"thumbnail size {len(thumb)} exceeds 3 MiB"
assert thumb[:8] == b"\x89PNG\r\n\x1a\n" and thumb[12:16] == b"IHDR", "thumbnail is not a valid PNG"
tw, th = struct.unpack(">II", thumb[16:24])
assert max(tw, th) >= 1080, f"thumbnail dimensions {tw}x{th} below 1080px longest edge"
print(f"OK: thumbnail bounds ({tw}x{th})")
tracked = subprocess.check_output(["git", "-C", str(root), "ls-files"], text=True).splitlines()
emoji_re = re.compile(r"[\U0001F300-\U0001FAFF\u2600-\u27BF]")
ai_re = re.compile(r"Co-Authored-By|Generated with", re.I)
ver_re = re.compile(r"scholia:([0-9]+\.[0-9]+\.[0-9]+)")
for rel in tracked:
    p = root / rel
    if p.suffix.lower() in {".png", ".jpg", ".jpeg", ".webp", ".pdf", ".ico"}:
        continue
    t = p.read_text(encoding="utf-8")
    assert "\u2014" not in t, f"EM-DASH in {rel}"
    assert not emoji_re.search(t), f"EMOJI in {rel}"
    if rel != "scripts/check-regressions.sh":
        assert not ai_re.search(t), f"AI-ATTR in {rel}"
        assert "chevron." not in t, f"chevron in {rel}"
    if rel.startswith(("template/", "examples/", "skill/")) or rel in ("README.md", "scripts/check-regressions.sh"):
        for found in ver_re.findall(t):
            assert found == pkg_ver, f"Stale version scholia:{found} in {rel} (expected {pkg_ver})"
for rel in ["src/lib.typ", "src/theorems.typ", "src/visual.typ"]:
    t = (root / rel).read_text(encoding="utf-8")
    assert not any("default-fonts" in l.split("//")[0] for l in t.splitlines()), f"default-fonts in {rel}"
assert 'authors = ["EY2234 <@Eryc123Y>"]' in (root / "typst.toml").read_text(encoding="utf-8")
assert "Copyright (c) 2026 Eric Yang" in (root / "LICENSE").read_text(encoding="utf-8")
print("OK: compliance audit passed across", len(tracked), "tracked files")
PY

echo "ALL CHECKS PASSED"
