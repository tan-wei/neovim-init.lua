// Pandoc -> Typst template styled after GitHub / Typora modern print output.
// Designed for bilingual EN + CJK Markdown with breakable multi-page tables,
// wrapped code blocks, native math, and clean headings.

#set terms(hanging-indent: 1.5em)

#let horizontalRule = line(length: 100%, stroke: 0.6pt + rgb("#d0d7de"))
// Polyfill divider for Typst < 0.15 compatibility with Pandoc 3.x:
#let divider = if "divider" in std { divider } else { horizontalRule }

#let conf(
  title: none,
  subtitle: none,
  authors: (),
  keywords: (),
  date: none,
  abstract-title: none,
  abstract: none,
  thanks: none,
  cols: 1,
  margin: (x: 1.8cm, y: 2.0cm),
  paper: "a4",
  lang: "en",
  region: none,
  font: (
    "Inter",
    "Helvetica Neue",
    "Segoe UI",
    "Noto Sans",
    "PingFang SC",
    "Hiragino Sans GB",
    "Heiti SC",
    "Noto Sans CJK SC",
    "Microsoft YaHei",
    "Sarasa Gothic SC",
    "WenQuanYi Micro Hei",
    "Libertinus Serif",
  ),
  codefont: (
    "JetBrains Mono",
    "Fira Code",
    "Menlo",
    "Consolas",
    "DejaVu Sans Mono",
    "PingFang SC",
    "Heiti SC",
    "Noto Sans CJK SC",
    "Microsoft YaHei",
  ),
  fontsize: 10.5pt,
  linestretch: 1.45,
  sectionnumbering: none,
  pagenumbering: "1 / 1",
  linkcolor: rgb("#0969da"),
  doc,
) = {
  set page(
    paper: paper,
    margin: margin,
    numbering: pagenumbering,
    footer: context {
      if pagenumbering != none {
        let cur = counter(page).get().first()
        let total = counter(page).final().first()
        align(center, text(size: 8.5pt, fill: rgb("#6e7781"))[#cur / #total])
      }
    },
  )

  set text(
    font: font,
    size: fontsize,
    fill: rgb("#1f2328"),
    lang: lang,
    region: region,
  )

  set par(
    justify: false,
    leading: (linestretch - 1.0) * 1.45em,
    spacing: 0.9em,
  )

  set heading(numbering: sectionnumbering)

  show heading: it => {
    set text(weight: "semibold", fill: rgb("#1f2328"))
    set par(leading: 0.45em)
    let above = if it.level == 1 { 1.4em } else if it.level == 2 { 1.25em } else { 1.0em }
    let below = if it.level <= 2 { 0.65em } else { 0.5em }
    let size = if it.level == 1 {
      1.65em
    } else if it.level == 2 {
      1.35em
    } else if it.level == 3 {
      1.15em
    } else {
      1.02em
    }
    block(above: above, below: below, sticky: true)[
      #text(size: size)[#it]
      #if it.level <= 2 {
        v(-0.35em)
        line(length: 100%, stroke: 0.5pt + rgb("#d8dee4"))
      }
    ]
  }

  // Links
  show link: set text(fill: linkcolor)

  // Blockquotes (Typora / GitHub left accent bar)
  show quote.where(block: true): it => {
    block(
      width: 100%,
      inset: (left: 10pt, right: 8pt, y: 6pt),
      stroke: (left: 3pt + rgb("#d0d7de")),
      fill: rgb("#f6f8fa"),
      radius: (right: 3pt),
      text(fill: rgb("#57606a"), it.body),
    )
  }

  // Inline code
  show raw.where(block: false): it => {
    box(
      fill: rgb("#eff1f3"),
      inset: (x: 3.5pt, y: 1pt),
      outset: (y: 1.5pt),
      radius: 3pt,
      text(font: codefont, size: 0.88em, fill: rgb("#1f2328"), it),
    )
  }

  // Fenced code blocks (auto-wrapped, breakable across pages)
  show raw.where(block: true): it => {
    block(
      width: 100%,
      breakable: true,
      fill: rgb("#f6f8fa"),
      stroke: 0.6pt + rgb("#d8dee4"),
      inset: 8pt,
      radius: 5pt,
      {
        set text(font: codefont, size: 8.0pt, fill: rgb("#1f2328"))
        set par(leading: 0.55em)
        it
      },
    )
  }

  // Multi-page breakable tables styled like GitHub / Typora
  show figure.where(kind: table): set block(breakable: true)
  show figure.where(kind: table): set figure.caption(position: $if(table-caption-position)$$table-caption-position$$else$top$endif$)
  show figure.where(kind: image): set figure.caption(position: $if(figure-caption-position)$$figure-caption-position$$else$bottom$endif$)

  set table(
    inset: (x: 6pt, y: 5pt),
    stroke: 0.5pt + rgb("#d0d7de"),
    fill: (_, y) => if y == 0 {
      rgb("#f6f8fa")
    } else if calc.even(y) {
      rgb("#f9fbfc")
    } else {
      white
    },
  )

  show table: it => {
    set align(left)
    set text(size: 8.5pt)
    set par(leading: 0.5em, justify: false)
    // Allow long unbroken paths/identifiers inside narrow cells to wrap at / and .
    show raw.where(block: false): code => {
      let wrapped = code.text.replace("/", "/\u{200b}").replace(".", ".\u{200b}").replace("_", "_\u{200b}")
      box(
        fill: rgb("#eff1f3"),
        inset: (x: 2.5pt, y: 0.5pt),
        outset: (y: 1pt),
        radius: 2.5pt,
        text(font: codefont, size: 0.84em, fill: rgb("#1f2328"), wrapped),
      )
    }
    it
  }
  show table.cell.where(y: 0): set text(weight: "semibold")

  // Lists
  set list(indent: 1em, body-indent: 0.5em, spacing: 0.5em)
  set enum(indent: 1em, body-indent: 0.5em, spacing: 0.5em)

  // Title block (when YAML frontmatter defines title / author / date)
  if title != none {
    block(below: 1.2em, width: 100%)[
      #text(size: 20pt, weight: "bold", fill: rgb("#1f2328"))[#title]
      #if subtitle != none {
        v(0.25em)
        text(size: 12pt, fill: rgb("#57606a"))[#subtitle]
      }
      #if authors.len() > 0 or date != none {
        v(0.4em)
        let meta = ()
        for a in authors {
          meta.push(a.name)
        }
        if date != none {
          meta.push(date)
        }
        text(size: 9.5pt, fill: rgb("#57606a"), meta.join("  ·  "))
      }
      #v(0.4em)
      #line(length: 100%, stroke: 0.8pt + rgb("#d0d7de"))
    ]
  }

  if abstract != none {
    block(
      width: 100%,
      inset: 10pt,
      fill: rgb("#f6f8fa"),
      radius: 4pt,
      below: 1.2em,
    )[
      #if abstract-title != none {
        text(weight: "semibold")[#abstract-title]
        v(0.3em)
      }
      #abstract
    ]
  }

  if cols == 1 {
    doc
  } else {
    columns(cols, doc)
  }
}

$if(highlighting-definitions)$
$highlighting-definitions$

$endif$
$if(csl-settings)$
#show <refs>: set par(
$if(csl-hanging-indent)$
  hanging-indent: $csl-hanging-indent$,
$endif$
$if(csl-entry-spacing)$
  spacing: $csl-entry-spacing$,
$endif$
)

$endif$
$if(smart)$
$else$
#set smartquote(enabled: false)

$endif$
$for(header-includes)$
$header-includes$

$endfor$
#show: doc => conf(
$if(title)$
  title: [$title$],
$endif$
$if(subtitle)$
  subtitle: [$subtitle$],
$endif$
$if(author)$
  authors: (
$for(author)$
$if(author.name)$
    ( name: [$author.name$],
      affiliation: [$author.affiliation$],
      email: [$author.email$] ),
$else$
    ( name: [$author$],
      affiliation: "",
      email: "" ),
$endif$
$endfor$
  ),
$endif$
$if(date)$
  date: [$date$],
$endif$
$if(lang)$
  lang: "$lang$",
$endif$
$if(region)$
  region: "$region$",
$endif$
$if(abstract-title)$
  abstract-title: [$abstract-title$],
$endif$
$if(abstract)$
  abstract: [$abstract$],
$endif$
$if(papersize)$
  paper: "$papersize$",
$endif$
$if(mainfont)$
  font: ("$mainfont$",),
$endif$
$if(fontsize)$
  fontsize: $fontsize$,
$endif$
$if(codefont)$
  codefont: ($for(codefont)$"$codefont$",$endfor$),
$endif$
$if(linestretch)$
  linestretch: $linestretch$,
$endif$
$if(section-numbering)$
  sectionnumbering: "$section-numbering$",
$endif$
$if(page-numbering)$
  pagenumbering: "$page-numbering$",
$endif$
  cols: $if(columns)$$columns$$else$1$endif$,
  doc,
)

$for(include-before)$
$include-before$

$endfor$
$if(toc)$
#outline(title: auto, depth: $toc-depth$)
$endif$

$body$

$if(citations)$
$for(nocite-ids)$
#cite(label("${it}"), form: none)
$endfor$
$if(bibliography)$
#bibliography(($for(bibliography)$"$bibliography$"$sep$,$endfor$)$if(full-bibliography)$, full: true$endif$)
$endif$
$endif$
$for(include-after)$

$include-after$
$endfor$
