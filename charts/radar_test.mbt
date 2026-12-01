///|
/// Number of anchor points and links of a chart.
fn ring_size(text : String) -> String raise {
  let diagram = parse(text)
  let hidden = diagram.nodes.filter(node => node.shape is Hidden).length()
  "\{hidden} anchors, \{diagram.edges.length()} links"
}

///|
test "radar draws polygon rings, spokes and a closed curve" {
  let source =
    #|radar-beta
    #|  title Skills
    #|  axis a["Alpha"], b["Beta"], c
    #|  curve one["One"]{2, 4, 1}
    #|  max 4
    #|  ticks 2
    #|  graticule polygon
  inspect(
    summary(source),
    content=(
      #|title "Skills"
      #|0 Hidden at (0, -100, 0)
      #|1 Hidden at (87, 50, 0)
      #|2 Hidden at (-87, 50, 0)
      #|3 Hidden at (0, -200, 0)
      #|4 Hidden at (173, 100, 0)
      #|5 Hidden at (-173, 100, 0)
      #|6 Hidden at (0, 0, 0)
      #|7 Hidden at (0, -200, 0)
      #|8 Text "Alpha" at (0, -221, 0)
      #|9 Hidden at (173, 100, 0)
      #|10 Text "Beta" at (199, 110, 0)
      #|11 Hidden at (-173, 100, 0)
      #|12 Text "c" at (-188, 111, 0)
      #|13 Hidden at (0, -100, 21)
      #|14 Hidden at (173, 100, 21)
      #|15 Hidden at (-43, 25, 21)
      #|16 Rect "" at (257, 0, 7) size 13 x 13 thick 13 tone 0
      #|17 Text "One" at (272, 0, 0)
      #|link 0-1 Dotted NoEnd tone -1
      #|link 1-2 Dotted NoEnd tone -1
      #|link 2-0 Dotted NoEnd tone -1
      #|link 3-4 Dotted NoEnd tone -1
      #|link 4-5 Dotted NoEnd tone -1
      #|link 5-3 Dotted NoEnd tone -1
      #|link 6-7 Solid NoEnd tone -1
      #|link 6-9 Solid NoEnd tone -1
      #|link 6-11 Solid NoEnd tone -1
      #|link 13-14 Thick NoEnd tone 0
      #|link 14-15 Thick NoEnd tone 0
      #|link 15-13 Thick NoEnd tone 0
    ),
  )
}

///|
test "radar curve with keys takes its values by axis id" {
  let source =
    #|radar-beta
    #|  axis a, b, c
    #|  curve k{ c: 3, a: 1, b: 2 }
    #|  curve p{1, 2, 3}
    #|  ticks 1
    #|  graticule polygon
    #|  showLegend false
  inspect(
    summary(source),
    content=(
      #|title ""
      #|0 Hidden at (0, -200, 0)
      #|1 Hidden at (173, 100, 0)
      #|2 Hidden at (-173, 100, 0)
      #|3 Hidden at (0, 0, 0)
      #|4 Hidden at (0, -200, 0)
      #|5 Text "a" at (0, -221, 0)
      #|6 Hidden at (173, 100, 0)
      #|7 Text "b" at (188, 110, 0)
      #|8 Hidden at (-173, 100, 0)
      #|9 Text "c" at (-188, 111, 0)
      #|10 Hidden at (0, -67, 21)
      #|11 Hidden at (115, 67, 21)
      #|12 Hidden at (-173, 100, 21)
      #|13 Hidden at (0, -67, 42)
      #|14 Hidden at (115, 67, 42)
      #|15 Hidden at (-173, 100, 42)
      #|link 0-1 Dotted NoEnd tone -1
      #|link 1-2 Dotted NoEnd tone -1
      #|link 2-0 Dotted NoEnd tone -1
      #|link 3-4 Solid NoEnd tone -1
      #|link 3-6 Solid NoEnd tone -1
      #|link 3-8 Solid NoEnd tone -1
      #|link 10-11 Thick NoEnd tone 0
      #|link 11-12 Thick NoEnd tone 0
      #|link 12-10 Thick NoEnd tone 0
      #|link 13-14 Thick NoEnd tone 1
      #|link 14-15 Thick NoEnd tone 1
      #|link 15-13 Thick NoEnd tone 1
    ),
  )
}

///|
test "radar circle graticule has 32 points per ring" {
  let source =
    #|radar-beta
    #|  axis a, b, c
    #|  ticks 1
  inspect(
    ring_size(source),
    content=(
      #|36 anchors, 35 links
    ),
  )
}

///|
test "radar later curves are nearer to the viewer and min shifts the scale" {
  let source =
    #|radar-beta
    #|  axis n, e, s, w
    #|  curve a{10, 10, 10, 10}, b{20, 15, 20, 15}
    #|  min 10
    #|  max 20
    #|  ticks 1
    #|  graticule polygon
  inspect(
    summary(source),
    content=(
      #|title ""
      #|0 Hidden at (0, -200, 0)
      #|1 Hidden at (200, 0, 0)
      #|2 Hidden at (0, 200, 0)
      #|3 Hidden at (-200, 0, 0)
      #|4 Hidden at (0, 0, 0)
      #|5 Hidden at (0, -200, 0)
      #|6 Text "n" at (0, -221, 0)
      #|7 Hidden at (200, 0, 0)
      #|8 Text "e" at (218, 0, 0)
      #|9 Hidden at (0, 200, 0)
      #|10 Text "s" at (0, 221, 0)
      #|11 Hidden at (-200, 0, 0)
      #|12 Text "w" at (-219, 0, 0)
      #|13 Hidden at (0, 0, 21)
      #|14 Hidden at (0, 0, 21)
      #|15 Hidden at (0, 0, 21)
      #|16 Hidden at (0, 0, 21)
      #|17 Hidden at (0, -200, 42)
      #|18 Hidden at (100, 0, 42)
      #|19 Hidden at (0, 200, 42)
      #|20 Hidden at (-100, 0, 42)
      #|21 Rect "" at (263, -17, 7) size 13 x 13 thick 13 tone 0
      #|22 Text "a" at (277, -17, 0)
      #|23 Rect "" at (263, 17, 7) size 13 x 13 thick 13 tone 1
      #|24 Text "b" at (277, 17, 0)
      #|link 0-1 Dotted NoEnd tone -1
      #|link 1-2 Dotted NoEnd tone -1
      #|link 2-3 Dotted NoEnd tone -1
      #|link 3-0 Dotted NoEnd tone -1
      #|link 4-5 Solid NoEnd tone -1
      #|link 4-7 Solid NoEnd tone -1
      #|link 4-9 Solid NoEnd tone -1
      #|link 4-11 Solid NoEnd tone -1
      #|link 13-14 Thick NoEnd tone 0
      #|link 14-15 Thick NoEnd tone 0
      #|link 15-16 Thick NoEnd tone 0
      #|link 16-13 Thick NoEnd tone 0
      #|link 17-18 Thick NoEnd tone 1
      #|link 18-19 Thick NoEnd tone 1
      #|link 19-20 Thick NoEnd tone 1
      #|link 20-17 Thick NoEnd tone 1
    ),
  )
}

///|
test "radar curve with a wrong number of values is an error" {
  let source =
    #|radar-beta
    #|  axis a, b, c
    #|  curve x{1, 2}
  inspect(
    summary(source),
    content=(
      #|error: Line 3: Curve `x` has 2 values, but the chart has 3 axes. Declare the axes before the curves.
    ),
  )
}

///|
test "radar keyed curve without a value for an axis is an error" {
  let source =
    #|radar-beta
    #|  axis a, b
    #|  curve x{a: 1}
  inspect(
    summary(source),
    content=(
      #|error: Line 3: Curve `x` has no value for axis `b`.
    ),
  )
}

///|
test "radar value that is not a number is an error" {
  let source =
    #|radar-beta
    #|  axis a, b
    #|  curve x{1, high}
  inspect(
    summary(source),
    content=(
      #|error: Line 3: `high` is not a number.
    ),
  )
}

///|
test "radar curve without braces is an error" {
  let source =
    #|radar-beta
    #|  axis a, b
    #|  curve x 1 2
  inspect(
    summary(source),
    content=(
      #|error: Line 3: Expected `curve id{1, 2, 3}` with the values in braces.
    ),
  )
}

///|
test "radar sample lays out" {
  let source =
    #|radar-beta
    #|    title Programming language comparison
    #|    axis speed["Speed"], safety["Safety"], tooling["Tooling"]
    #|    axis learning["Learning curve"], ecosystem["Ecosystem"], concurrency["Concurrency"]
    #|    curve rust["Rust"]{9, 10, 8, 4, 7, 9}
    #|    curve go["Go"]{7, 7, 8, 8, 8, 9}
    #|    curve python["Python"]{3, 5, 8, 10, 10, 4}
    #|    max 10
    #|    min 0
    #|    ticks 5
    #|    graticule polygon
  inspect(
    laid_out(source),
    content=(
      #|67 nodes, 706 x 578
    ),
  )
}

///|
test "radar sample parses" {
  let source =
    #|radar-beta
    #|    title Programming language comparison
    #|    axis speed["Speed"], safety["Safety"], tooling["Tooling"]
    #|    axis learning["Learning curve"], ecosystem["Ecosystem"], concurrency["Concurrency"]
    #|    curve rust["Rust"]{9, 10, 8, 4, 7, 9}
    #|    curve go["Go"]{7, 7, 8, 8, 8, 9}
    #|    curve python["Python"]{3, 5, 8, 10, 10, 4}
    #|    max 10
    #|    min 0
    #|    ticks 5
    #|    graticule polygon
  inspect(
    summary(source, lines=false),
    content=(
      #|title "Programming language comparison"
      #|32 Text "Speed" at (0, -221, 0)
      #|34 Text "Safety" at (206, -110, 0)
      #|36 Text "Tooling" at (209, 110, 0)
      #|38 Text "Learning curve" at (0, 221, 0)
      #|40 Text "Ecosystem" at (-220, 111, 0)
      #|42 Text "Concurrency" at (-229, -111, 0)
      #|61 Rect "" at (279, -34, 7) size 13 x 13 thick 13 tone 0
      #|62 Text "Rust" at (293, -34, 0)
      #|63 Rect "" at (279, 0, 7) size 13 x 13 thick 13 tone 1
      #|64 Text "Go" at (293, 0, 0)
      #|65 Rect "" at (279, 34, 7) size 13 x 13 thick 13 tone 2
      #|66 Text "Python" at (293, 34, 0)
    ),
  )
}
