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
      [public money spent in 2024 (municipalities: calendar 2024; Province and Metrolinx: 2024–25),
        in 2026 \$ per year · population: 2021 Census · corridor users: people on an average
        weekday (one-way trips ÷ 2)],
    )
    set align(left)
    // Column positions, laid out for a 322 pt wide stream and stretched to the chart's width.
    let W = 420pt
    let xs = (60pt, 133pt, 199pt, 242pt).map(x => x * (W / 322pt))
    let (HM, HP) = (186pt, 112pt)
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
      alluvial(nodes, ls, xs, k, H, lw: 56pt, lw-last: 92pt, W: W)
    }
    let gtav(nodes) = nodes.find(n => n.id == "gta").val
    let share(n, nodes) = if n.col >= 2 { " · " + pc(n.val / gtav(nodes)) } else { "" }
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
      (id: "hwys", col: 3, fill: hwy, name: [#corridor-icon(hwy)#h(0.25em)401 + Gardiner–DVP]),
      (id: "oroads", col: 3, fill: luma(185), name: "Other roads"),
      (id: "subs", col: 3, fill: ttc, name: [#corridor-icon(ttc)#h(0.25em)Lines 1 + 2]),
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
      (id: "hwys", col: 3, fill: hwy, name: [#corridor-icon(hwy)#h(0.25em)401 + Gardiner–DVP users]),
      (id: "subs", col: 3, fill: ttc, name: [#corridor-icon(ttc)#h(0.25em)Lines 1 + 2 users]),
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

// ---- shown only when this file is compiled on its own (an import takes the definitions, not this content)
#set page(width: auto, height: auto, margin: 0.5in)
#set text(font: "Libertinus Serif", size: 10.5pt, lang: "en")
#gta-flows-chart()
