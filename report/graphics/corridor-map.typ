// The map that opens the report's Introduction (@fig-map): the four corridors (Lines 1 and 2, the 401 from
// Hwy 427 to Kennedy Rd, and the Gardiner–DVP) on a backdrop of Lake Ontario, the other motorways and the City of
// Toronto's boundary. The report imports corridor-map() and adds the caption; compiling this file on its own shows
// the map, for editing:
//   typst compile --root . --ignore-system-fonts --font-path report/fonts report/graphics/corridor-map.typ
// (or open it in the Tinymist preview). Reads data-analysis/output/map.json (run data-analysis/map.py), whose
// coordinates are km from the map's lower-left corner, north up, and output/model.json (the corridors' lengths).
// corridor-map(density: true) adds the City's population density (2021 Census, by dissemination area) as a heatmap.
#import "../lib.typ": *
#let MAP = output("map")
#let d = output("model")

#let c-lake = rgb("#d6e6f2")
#let c-lake-ink = rgb("#5b7d99") // the lake's name
#let c-road = luma(205) // other motorways
#let c-city = luma(165) // the city boundary
// population density: one hue, from white (no one) to dark (people per km², capped at DMAX)
#let DMAX = 16000
#let density-ramp = gradient.linear(white, rgb("#cdbde3"), rgb("#8f70bf"), space: oklab)
// a length in km: one decimal unless it is whole
#let km(x) = (if calc.fract(x) == 0 { fmt(x) } else { fmt(x, dec: 1) }) + " km"

#let corridor-map(W: 340pt, density: false) = {
  let F = MAP.frame_km
  let s = W / F.w // pt per km
  let H = F.h * s
  let P((x, y)) = (x * s, (F.h - y) * s)
  let polyline(pts, stroke) = curve(stroke: stroke, curve.move(P(pts.first())), ..pts.slice(1).map(p => curve.line(P(p))))
  // a filled area from one or more rings; with even-odd filling, rings inside the first are holes
  let polygon-of(rings, fill) = curve(
    fill: fill,
    fill-rule: "even-odd",
    stroke: none,
    ..rings
      .map(pts => (curve.move(P(pts.first())), ..pts.slice(1).map(p => curve.line(P(p))), curve.close()))
      .flatten(),
  )
  let lab(body, size: 7pt, fill: luma(30), weight: "regular", style: "normal") = text(
    font: "Fira Sans",
    size: size,
    fill: fill,
    weight: weight,
    style: style,
    body,
  )
  // a label anchored at map point p (km): `at` picks which side of the label touches p. On the density map each label
  // sits on a white outline (a white-stroked copy under it), like the corridor lines' casing.
  let put(p, body, at: left + horizon, dx: 0pt, dy: 0pt) = {
    let (x, y) = P(p)
    place(dx: x + dx, dy: y + dy, context {
      let m = measure(body)
      let ox = if at.x == right { -m.width } else if at.x == center { -m.width / 2 } else { 0pt }
      let oy = if at.y == bottom { -m.height } else if at.y == horizon { -m.height / 2 } else { 0pt }
      if density {
        place(dx: ox, dy: oy, {
          set text(stroke: (paint: white, thickness: 2pt, join: "round"))
          body
        })
      }
      place(dx: ox, dy: oy, body)
    })
  }
  let C = MAP.corridors
  let corridor-style = (
    h401: (c: hwy, w: 2.4pt),
    gdvp: (c: gdc, w: 2.4pt),
    l1: (c: l1c, w: 2.2pt),
    l2: (c: ttc, w: 2.2pt),
  )
  let st = MAP.stations
  // the map, clipped to its frame; the frame's outline is drawn over it (below), straddling the edge
  align(center, box(width: W, height: H, {
    box(width: W, height: H, clip: true, {
      // population density, as an image: one pixel per grid cell, smoothly scaled
      if density {
        let D = MAP.density
        let lut = range(64).map(i => {
          let (r, g, b, ..) = rgb(density-ramp.sample(i / 63 * 100%)).components()
          (r, g, b).map(c => int(calc.round(c / 100% * 255))) + (255,)
        })
        let px = D.values.map(v => if v < 0 { (0, 0, 0, 0) } else { lut.at(calc.min(63, int(v / DMAX * 63))) }).flatten()
        place(image(
          bytes(px),
          format: (encoding: "rgba8", width: D.nx, height: D.ny),
          width: D.nx * D.cell_km * s,
          height: D.ny * D.cell_km * s,
          scaling: "smooth",
        ))
        // outside the city: white, cut along the city's boundary (the frame with the city as a hole)
        let pad = 2.0
        let frame = ((-pad, -pad), (F.w + pad, -pad), (F.w + pad, F.h + pad), (-pad, F.h + pad))
        place(polygon-of((frame, ..MAP.city), white))
      }
      // backdrop: the lake, with the islands as holes
      place(polygon-of((MAP.lake, ..MAP.islands), c-lake))
      for b in MAP.boundary { place(polyline(b, (paint: c-city, thickness: 0.6pt, dash: (2pt, 1.5pt)))) }
      for m in MAP.motorways { place(polyline(m, (paint: c-road, thickness: 1.1pt, cap: "round", join: "round"))) }
      // the corridors: roads first, then the subway lines over them
      for k in ("h401", "gdvp", "l2", "l1") {
        let cs = corridor-style.at(k)
        // a white casing under each line keeps it clear of what it crosses
        for l in C.at(k) { place(polyline(l, (paint: white, thickness: cs.w + 1.6pt, cap: "round", join: "round"))) }
        for l in C.at(k) { place(polyline(l, (paint: cs.c, thickness: cs.w, cap: "round", join: "round"))) }
      }
      // stations: the ends of the lines and Union (named), and the two interchanges
      for (n, p) in st {
        let (x, y) = P(p)
        place(dx: x - 2pt, dy: y - 2pt, circle(radius: 2pt, fill: white, stroke: 0.8pt + luma(30)))
      }
      let sl(body) = lab(body, size: 6.2pt, fill: luma(45))
      put(st.at("Vaughan Metropolitan Centre"), sl[Vaughan Metropolitan Centre], at: left + bottom, dx: 3pt, dy: -1pt)
      put(st.Finch, sl[Finch], at: left + bottom, dx: 3pt, dy: -1pt)
      put(st.Union, sl[Union], at: left + top, dx: 3pt, dy: 1pt)
      put(st.Kipling, sl[Kipling], at: right + top, dx: -3pt, dy: 1pt)
      put(st.Kennedy, sl[Kennedy], at: center + bottom, dy: -4pt)
      // corridor names
      let cl(c, body) = lab(cname(c, body), size: 7.6pt, weight: "bold")
      // one label per corridor, with its length (the model's) in brackets
      let len(x) = text(weight: "regular")[ (#km(x))]
      put((8.2, 18.0), cl(l1c)[Line 1#len(d.l1.length_km)], at: right + horizon)
      put((10.0, 7.2), cl(ttc)[Line 2#len(d.l2.length_km)], at: center + bottom)
      put((4.0, 11.3), cl(hwy)[Highway 401#len(d.h401.route_km)], at: left + top)
      // one road: the Gardiner along the lake and the DVP up the Don Valley
      put((8.0, 2.6), cl(gdc)[Gardiner–Don Valley Parkway#len(d.gdvp.route_km)], at: left + top)
      put((25.0, 4.4), lab(size: 8pt, fill: c-lake-ink, style: "italic")[Lake Ontario], at: center + horizon)
      if density {
        // legend, in the lake: the ramp from 0 to DMAX+
        let (lx, ly) = P((22.4, 1.5))
        let bw = 56pt
        place(dx: lx, dy: ly - 14pt, {
          place(lab(size: 6pt, fill: luma(50))[People per km² (2021)])
          place(dy: 8pt, rect(width: bw, height: 5pt, fill: density-ramp, stroke: 0.3pt + luma(150)))
          for (t, l) in ((0, "0"), (DMAX / 2, fmt(DMAX / 2)), (DMAX, fmt(DMAX) + "+")) {
            let x = t / DMAX * bw
            place(dx: x, dy: 13pt, line(angle: 90deg, length: 2pt, stroke: 0.4pt + luma(80)))
            place(dx: x - 15pt, dy: 15.5pt, box(width: 30pt, align(center, lab(size: 5.6pt, fill: luma(50), l))))
          }
        })
      }
      // scale bar: 5 km, on a white casing (as the corridors), so that it looks the same over the density layer as on
      // the plain map
      let (bx, by) = P((1.0, 1.0))
      place(dx: bx, dy: by - 3pt, {
        for (paint, w) in ((white, 2.6pt), (luma(60), 1pt)) {
          place(line(length: 5 * s, stroke: (paint: paint, thickness: w, cap: "butt")))
          for t in (0, 5) {
            place(dx: t * s, dy: -2pt, line(angle: 90deg, length: 4pt, stroke: (paint: paint, thickness: w, cap: "butt")))
          }
        }
        place(dx: 5 * s + 3pt, dy: -3.5pt, {
          place(lab(size: 6.2pt, fill: white)[#text(stroke: (paint: white, thickness: 2pt, join: "round"))[5 km]])
          lab(size: 6.2pt, fill: luma(60))[5 km]
        })
      })
    })
    // the frame, drawn over the map: drawn under it, the density layer and the lake would cover its inner half
    place(top + left, rect(width: W, height: H, stroke: 0.4pt + luma(200)))
  }))
}

// ---- shown only when this file is compiled on its own (an import takes the definitions, not this content)
#set page(width: auto, height: auto, margin: 0.5in)
#set text(font: "Libertinus Serif", size: 10.5pt, lang: "en")
#corridor-map()
#v(18pt)
#corridor-map(density: true)
