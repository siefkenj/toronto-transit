// The report's stream chart of the GTA's transportation money and people (@fig-gta-flows, section "Government
// funding"): public money from payer to place, mode and corridor, and Ontario's population down to the corridors'
// users. The report imports gta-flows-chart() and adds the caption; compiling this file on its own shows the chart:
//   typst compile --root . --ignore-system-fonts --font-path report/fonts report/graphics/gta-flows-chart.typ
// (or open it in the Tinymist preview). Reads data-analysis/output/gta_flows.json (run data-analysis/gta_flows.py).
// The trip-funding stream charts are in trip-funding-charts.typ.
#import "../lib.typ": *
#let GF = output("gta_flows")
#let GM = GF.M
#let GP = GF.pop
#let bn(x) = "$" + fmt(x / 1e9, dec: 1) + " B"
#let mn(x) = "$" + fmt(x / 1e6) + " M"
#let mp(x) = fmt(x / 1e6, dec: 2) + " M"
#let ccol(c) = c.transparentize(55%)
#let grey-band = luma(150).transparentize(60%)

#let gta-flows-chart() = {
    charttitle(
      [Transportation money and people: Ontario → the GTA → mode → the four corridors],
      [public money spent in a typical year of 2015–2024 (the median of each year, at construction
        prices), in 2026 \$ per year · percentages on the streams: shares of the bar they leave ·
        population: 2021 Census · corridor users: people on an average weekday (one-way trips ÷ 2)],
    )
    set align(left)
    // Column positions, laid out for a 322 pt wide stream and stretched to the chart's width.
    let W = 420pt
    let xs = (60pt, 133pt, 199pt, 242pt).map(x => x * (W / 322pt))
    let (HM, HP) = (186pt, 166pt) // (the people panel tall enough for the Lines 1 + 2 users' share on its stream)
    let C = GM.corridors
    let U = GP.people
    // A stream: node spec (id, col, fill, name, lines) and links (from, to, fill); `lv` gives each link's size.
    // A node's size is the larger of what flows in and what flows out.
    let build(spec, links, lv) = {
      let ls = links.map(l => (..l, val: lv.at(l.from + ">" + l.to)))
      let size(id) = calc.max(
        ls.filter(l => l.from == id).map(l => l.val).sum(default: 0),
        ls.filter(l => l.to == id).map(l => l.val).sum(default: 0),
      )
      (spec.map(n => (..n, val: size(n.id))), ls)
    }
    let draw(spec, links, lv, H, labf) = {
      let (nodes, ls) = build(spec, links, lv)
      let top = calc.max(
        ..range(4).map(c => nodes.filter(n => n.col == c).map(n => n.val).sum(default: 0)),
      )
      let k = (H - 14pt) / top
      let nodes = nodes.map(n => (..n, lab: labf(n, nodes)))
      alluvial(nodes, ls, xs, k, H, lw: 56pt, lw-last: 92pt, W: W, shares: true)
    }
    let gtav(nodes) = nodes.find(n => n.id == "gta").val
    // the mode column's share of the GTA; the last column's shares are on the streams into it
    let share(n, nodes) = if n.col == 2 { " · " + pc(n.val / gtav(nodes)) } else { "" }
    let sub(n) = if n.at("sub", default: none) != none [(#n.sub) \ ]
    let money-lab(n, nodes) = [*#n.name* \ #sub(n)#(
        if n.val < 0.995e9 { mn(n.val) } else { bn(n.val) }
      )#share(n, nodes)]
    let people-lab(n, nodes) = [*#n.name* \ #sub(n)#mp(n.val)#share(n, nodes)]

    // ---- the money topology
    let mspec = (
      (id: "can", col: 0, fill: c-can, name: "Federal", sub: "Canada Gov."),
      (id: "ont", col: 0, fill: c-ont, name: "Provincial", sub: "Ontario Gov."),
      (id: "mun", col: 0, fill: c-city, name: "Municipal", sub: "GTA Govs."),
      (id: "gta", col: 1, fill: luma(70), name: "The GTA"),
      (id: "rest", col: 1, fill: luma(170), name: "Rest of Ontario"),
      (id: "roads", col: 2, fill: luma(110), name: "Roads"),
      (id: "transit", col: 2, fill: luma(110), name: "Transit"),
      (id: "hwys", col: 3, fill: hwy, name: cname(hwy)[401 + Gardiner–DVP]),
      (id: "oroads", col: 3, fill: luma(185), name: "Other roads"),
      (id: "subs", col: 3, fill: ttc, name: cname(ttc)[Lines 1 + 2]),
      (id: "otransit", col: 3, fill: luma(185), name: "Other transit"),
    )
    let mlinks = (
      (from: "can", to: "gta", fill: ccol(c-can)),
      (from: "can", to: "rest", fill: ccol(c-can)),
      (from: "ont", to: "gta", fill: ccol(c-ont)),
      (from: "ont", to: "rest", fill: ccol(c-ont)),
      (from: "mun", to: "gta", fill: ccol(c-city)),
      (from: "gta", to: "roads", fill: grey-band),
      (from: "gta", to: "transit", fill: grey-band),
      (from: "roads", to: "hwys", fill: ccol(hwy)),
      (from: "roads", to: "oroads", fill: grey-band),
      (from: "transit", to: "subs", fill: ccol(ttc)),
      (from: "transit", to: "otransit", fill: grey-band),
    )
    let m-in-money = (
      "ont>gta": GM.ont_gta,
      "ont>rest": GM.ont_rest,
      "can>gta": GM.can_gta,
      "can>rest": GM.can_rest,
      "mun>gta": GM.mun_gta,
      "gta>roads": GM.gta_roads,
      "gta>transit": GM.gta_transit,
      "roads>hwys": C.h401 + C.gdvp,
      "roads>oroads": GM.other_roads,
      "transit>subs": C.l1 + C.l2,
      "transit>otransit": GM.other_transit,
    )

    // ---- the population topology
    let pspec = (
      (id: "on", col: 0, fill: luma(90), name: "Ontario"),
      (id: "gta", col: 1, fill: luma(70), name: "The GTA"),
      (id: "rest", col: 1, fill: luma(170), name: "Rest of Ontario"),
      (id: "hwys", col: 3, fill: hwy, name: cname(hwy)[401 + Gardiner–DVP users]),
      (id: "subs", col: 3, fill: ttc, name: cname(ttc)[Lines 1 + 2 users]),
      (id: "other", col: 3, fill: luma(185), name: "Other GTA residents"),
    )
    let plinks = (
      (from: "on", to: "gta", fill: grey-band),
      (from: "on", to: "rest", fill: grey-band),
      (from: "gta", to: "hwys", fill: ccol(hwy)),
      (from: "gta", to: "subs", fill: ccol(ttc)),
      (from: "gta", to: "other", fill: grey-band),
    )
    let p-in-people = (
      "on>gta": GP.gta,
      "on>rest": GP.rest,
      "gta>hwys": U.hwys,
      "gta>subs": U.subs,
      "gta>other": GP.other_gta,
    )

    let heads(a, b, c, d) = box(width: W, height: 12pt, {
      for (x, t) in xs.zip((a, b, c, d)) {
        place(dx: x - 32pt, box(width: 70pt, align(center, text(
          font: "Fira Sans",
          6.8pt,
          weight: "semibold",
          fill: luma(60),
          t,
        ))))
      }
    })
    let ptitle(t) = box(width: W, height: 11pt, align(center, text(
      font: "Fira Sans",
      7.6pt,
      weight: "bold",
      t,
    )))
    align(center, stack(
      spacing: 2pt,
      ptitle([Public money, sized by dollars]),
      heads([Who pays], [Where], [Mode], [Corridor]),
      draw(mspec, mlinks, m-in-money, HM, money-lab),
      v(8pt),
      ptitle([People, sized by population]),
      heads([Population], [Where they live], [], [Who uses the corridors]),
      draw(pspec, plinks, p-in-people, HP, people-lab),
    ))
}

// The stream chart as a table: one row per bar and per stream, each with its amount and, for a stream, its share of the
// bar it leaves (as on the chart). Each row looks like its part of the chart, as in the trip-funding tables: a bar's row
// filled in its colour with bold text (white, or dark on a light grey), a stream's row in its band's light tint with
// dark text, the rows touching, only the header ruled, and the groups apart under light grey headings. The amounts are
// right-aligned in tabular figures. The web page's export drops table fills and alignment, so there it is built as HTML.
#let gta-flows-table() = {
  let C = GM.corridors
  let U = GP.people
  // (all in billions, to the cent of a billion, so that the decimal points line up)
  let money(x) = "$" + fmt(x / 1e9, dec: 2) + " B"
  // a bar's row (level: how far it is indented; of: the share of the bar before it that its stream carries, as on the
  // chart) and a stream's row (with its share of the bar it leaves)
  let bar(name, amt, fill, level: 0, of: none) = (kind: "row", name: name, amt: amt,
    share: if of == none { none } else { pc(of) }, fill: fill, ink: ink-on(fill, luma(25)), bold: true, level: level)
  let stream(name, amt, of, c, level: 1) = {
    let fill = on-white(ccol(c))
    (kind: "row", name: name, amt: amt, share: pc(of), fill: fill, ink: text-ink(c, on: fill), bold: false,
      level: level)
  }
  let group(name) = (kind: "group", name: name)
  let gap = (kind: "gap")
  let grey = luma(150)
  let rows = (
    group[Who pays],
    bar([Federal (Canada Gov.)], money(GM.canada), c-can),
    stream([to the GTA], money(GM.can_gta), GM.can_gta / GM.canada, c-can),
    stream([to the rest of Ontario], money(GM.can_rest), GM.can_rest / GM.canada, c-can),
    bar([Provincial (Ontario Gov.)], money(GM.ontario), c-ont),
    stream([to the GTA], money(GM.ont_gta), GM.ont_gta / GM.ontario, c-ont),
    stream([to the rest of Ontario], money(GM.ont_rest), GM.ont_rest / GM.ontario, c-ont),
    bar([Municipal (GTA Govs.), all to the GTA], money(GM.mun_gta), c-city),
    gap,
    group[Where it is spent],
    bar([The GTA], money(GM.gta), luma(70)),
    stream([Roads], money(GM.gta_roads), GM.gta_roads / GM.gta, grey),
    bar([401 + Gardiner–DVP], money(C.h401 + C.gdvp), hwy, level: 2, of: (C.h401 + C.gdvp) / GM.gta_roads),
    stream([Other roads], money(GM.other_roads), GM.other_roads / GM.gta_roads, grey, level: 2),
    stream([Transit], money(GM.gta_transit), GM.gta_transit / GM.gta, grey),
    bar([Lines 1 + 2], money(C.l1 + C.l2), ttc, level: 2, of: (C.l1 + C.l2) / GM.gta_transit),
    stream([Other transit], money(GM.other_transit), GM.other_transit / GM.gta_transit, grey, level: 2),
    bar([Rest of Ontario], money(GM.rest), luma(170)),
    gap,
    group[People],
    bar([Ontario], mp(GP.ontario), luma(90)),
    stream([The GTA], mp(GP.gta), GP.gta / GP.ontario, grey),
    bar([401 + Gardiner–DVP users], mp(U.hwys), hwy, level: 2, of: U.hwys / GP.gta),
    bar([Lines 1 + 2 users], mp(U.subs), ttc, level: 2, of: U.subs / GP.gta),
    stream([Other GTA residents], mp(GP.other_gta), GP.other_gta / GP.gta, grey, level: 2),
    stream([Rest of Ontario], mp(GP.rest), GP.rest / GP.ontario, grey),
  )
  let heads = ([Typical year of 2015–2024, 2026 \$], [Amount], [Share])
  let key = [Each share is of the row it comes from, as on the chart's streams. Money is public spending in a typical
    year (the median of each year from 2015 to 2024, at 2024 construction prices). People are from the 2021 Census;
    corridor users are people on an average weekday (@gta-data).]
  let ind(r) = range(r.level).map(_ => indent).join()
  let label(r) = if r.bold { strong[#ind(r)#r.name] } else [#ind(r)#r.name]
  context if target() == "html" {
    let css(c) = c.to-hex()
    let td(body, style: "", ..attrs) = html.elem(
      "td",
      attrs: (style: "vertical-align: baseline; border: none; " + style, ..attrs.named()),
      body,
    )
    html.elem("table", {
      html.elem("thead", html.elem("tr", {
        let rule = "border-bottom: 1.5px solid #000; "
        html.elem("th", attrs: (style: rule), heads.at(0))
        for h in heads.slice(1) { html.elem("th", attrs: (style: rule + "text-align: right"), h) }
      }))
      html.elem("tbody", {
        for r in rows {
          if r.kind == "gap" {
            html.elem("tr", td(colspan: "3", style: "height: 0.6rem; padding: 0; border: none", []))
          } else if r.kind == "group" {
            let g = "background: #f0f0f0; border: 1px solid #f0f0f0; "
            html.elem("tr", td(colspan: "3", style: g, strong(r.name)))
          } else {
            let c = css(r.fill)
            let paint = "background: " + c + "; color: " + css(r.ink) + "; border: 1px solid " + c + "; "
            let num = paint + "text-align: right; white-space: nowrap; font-variant-numeric: tabular-nums"
            html.elem("tr", {
              td(style: paint, label(r))
              td(style: num, if r.bold { strong(r.amt) } else { r.amt })
              td(style: num, if r.share == none { [] } else { r.share })
            })
          }
        }
        html.elem("tr", td(colspan: "3", style: "font-size: 0.8em; color: #6e6e6e", key))
      })
    })
  } else {
    set text(number-width: "tabular")
    // every cell filled and outlined in its own fill (but for its top), so that no viewer shows a seam between cells
    let seal(fill) = (x: 0.6pt + fill, bottom: 0.6pt + fill)
    let cell(r, body) = table.cell(fill: r.fill, stroke: seal(r.fill), text(fill: r.ink, body))
    // (kept on one page)
    block(breakable: false, table(
      columns: (1fr, auto, auto),
      align: (left, right, right),
      inset: (x: 6pt, y: 3.5pt),
      stroke: (x, y) => if y == 0 { (bottom: 0.8pt) },
      table.header(..heads),
      ..rows
        .map(r => if r.kind == "gap" {
          (table.cell(colspan: 3, inset: 0pt, v(6pt)),)
        } else if r.kind == "group" {
          (table.cell(colspan: 3, fill: luma(240), stroke: seal(luma(240)), strong(r.name)),)
        } else {
          (
            cell(r, label(r)),
            cell(r, if r.bold { strong(r.amt) } else { r.amt }),
            cell(r, if r.share == none { [] } else { r.share }),
          )
        })
        .flatten(),
      table.cell(colspan: 3, stroke: none, text(size: 7.5pt, fill: luma(110), key)),
    ))
  }
}

// ---- shown only when this file is compiled on its own (an import takes the definitions, not this content)
#set page(width: auto, height: auto, margin: 0.5in)
#set text(font: "Libertinus Serif", size: 10.5pt, lang: "en")
#gta-flows-chart()
