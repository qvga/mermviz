///|
test "quadrant tiles are numbered from the top right against the clock" {
  let source =
    #|quadrantChart
    #|  title Tiles
    #|  quadrant-1 One
    #|  quadrant-2 Two
    #|  quadrant-3 Three
    #|  quadrant-4 Four
  inspect(
    summary(source),
    content=(
      #|title "Tiles"
      #|0 Rect "" at (350, 117, 4) size 233 x 233 thick 8 tone 0
      #|1 Text "One" at (350, 21, 13)
      #|2 Rect "" at (117, 117, 4) size 233 x 233 thick 8 tone 1
      #|3 Text "Two" at (117, 21, 13)
      #|4 Rect "" at (117, 350, 4) size 233 x 233 thick 8 tone 2
      #|5 Text "Three" at (117, 254, 13)
      #|6 Rect "" at (350, 350, 4) size 233 x 233 thick 8 tone 3
      #|7 Text "Four" at (350, 254, 13)
    ),
  )
}

///|
test "quadrant point is placed by its x and y share with y pointing up" {
  let source =
    #|quadrantChart
    #|  x-axis Low --> High
    #|  y-axis Bad --> Good
    #|  A: [0, 0]
    #|  B: [1, 1]
    #|  C: [0.25, 0.5]
  inspect(
    summary(source),
    content=(
      #|title ""
      #|0 Rect "" at (350, 117, 4) size 233 x 233 thick 8 tone 0
      #|1 Rect "" at (117, 117, 4) size 233 x 233 thick 8 tone 1
      #|2 Rect "" at (117, 350, 4) size 233 x 233 thick 8 tone 2
      #|3 Rect "" at (350, 350, 4) size 233 x 233 thick 8 tone 3
      #|4 Text "Low" at (117, 487, 0)
      #|5 Text "High" at (350, 487, 0)
      #|6 Text "Bad" at (-13, 350, 0)
      #|7 Text "Good" at (-13, 117, 0)
      #|8 Circle "" at (0, 466, 41) size 13 x 13 thick 13 tone 4
      #|9 Text "A" at (0, 487, 34)
      #|10 Circle "" at (466, 0, 41) size 13 x 13 thick 13 tone 4
      #|11 Text "B" at (466, 21, 34)
      #|12 Circle "" at (117, 233, 41) size 13 x 13 thick 13 tone 4
      #|13 Text "C" at (117, 254, 34)
    ),
  )
}

///|
test "quadrant axis with one text centers that text" {
  let source =
    #|quadrantChart
    #|  x-axis Effort
    #|  y-axis Value
  inspect(
    summary(source),
    content=(
      #|title ""
      #|0 Rect "" at (350, 117, 4) size 233 x 233 thick 8 tone 0
      #|1 Rect "" at (117, 117, 4) size 233 x 233 thick 8 tone 1
      #|2 Rect "" at (117, 350, 4) size 233 x 233 thick 8 tone 2
      #|3 Rect "" at (350, 350, 4) size 233 x 233 thick 8 tone 3
      #|4 Text "Effort" at (233, 487, 0)
      #|5 Text "Value" at (-13, 233, 0)
    ),
  )
}

///|
test "quadrant point class and styling are skipped" {
  let source =
    #|quadrantChart
    #|  Point A:::class1: [0.9, 0.2] radius: 12, color: #ff3300
    #|  Point B: [0.5, 0.5] stroke-width: 5px
    #|  classDef class1 color: #109060
  inspect(
    summary(source),
    content=(
      #|title ""
      #|0 Rect "" at (350, 117, 4) size 233 x 233 thick 8 tone 0
      #|1 Rect "" at (117, 117, 4) size 233 x 233 thick 8 tone 1
      #|2 Rect "" at (117, 350, 4) size 233 x 233 thick 8 tone 2
      #|3 Rect "" at (350, 350, 4) size 233 x 233 thick 8 tone 3
      #|4 Circle "" at (419, 373, 41) size 13 x 13 thick 13 tone 4
      #|5 Text "Point A" at (419, 394, 34)
      #|6 Circle "" at (233, 233, 41) size 13 x 13 thick 13 tone 4
      #|7 Text "Point B" at (233, 254, 34)
    ),
  )
}

///|
test "quadrant point outside zero to one is an error" {
  let source =
    #|quadrantChart
    #|  A: [1.5, 0.2]
  inspect(
    summary(source),
    content=(
      #|error: Line 2: Point values must be between 0 and 1.
    ),
  )
}

///|
test "quadrant point with one value is an error" {
  let source =
    #|quadrantChart
    #|  A: [0.5]
  inspect(
    summary(source),
    content=(
      #|error: Line 2: A point needs two values, for example `Name: [0.3, 0.6]`.
    ),
  )
}

///|
test "quadrant point value that is not a number is an error" {
  let source =
    #|quadrantChart
    #|  A: [left, 0.2]
  inspect(
    summary(source),
    content=(
      #|error: Line 2: `left` is not a number.
    ),
  )
}

///|
test "quadrant sample lays out" {
  let source =
    #|quadrantChart
    #|    title Reach and engagement of campaigns
    #|    x-axis Low reach --> High reach
    #|    y-axis Low engagement --> High engagement
    #|    quadrant-1 Expand
    #|    quadrant-2 Promote
    #|    quadrant-3 Re-evaluate
    #|    quadrant-4 Improve
    #|    Newsletter: [0.3, 0.6]
    #|    Podcast: [0.45, 0.23]
    #|    Video series: [0.57, 0.69]
    #|    Trade fair: [0.78, 0.34]
    #|    Social ads: [0.82, 0.86]
    #|    Webinars: [0.18, 0.82]
    #|    Print flyer: [0.2, 0.15]
  inspect(
    laid_out(source),
    content=(
      #|26 nodes, 684 x 610
    ),
  )
}

///|
test "quadrant sample parses" {
  let source =
    #|quadrantChart
    #|    title Reach and engagement of campaigns
    #|    x-axis Low reach --> High reach
    #|    y-axis Low engagement --> High engagement
    #|    quadrant-1 Expand
    #|    quadrant-2 Promote
    #|    quadrant-3 Re-evaluate
    #|    quadrant-4 Improve
    #|    Newsletter: [0.3, 0.6]
    #|    Podcast: [0.45, 0.23]
    #|    Video series: [0.57, 0.69]
    #|    Trade fair: [0.78, 0.34]
    #|    Social ads: [0.82, 0.86]
    #|    Webinars: [0.18, 0.82]
    #|    Print flyer: [0.2, 0.15]
  inspect(
    summary(source),
    content=(
      #|title "Reach and engagement of campaigns"
      #|0 Rect "" at (350, 117, 4) size 233 x 233 thick 8 tone 0
      #|1 Text "Expand" at (350, 21, 13)
      #|2 Rect "" at (117, 117, 4) size 233 x 233 thick 8 tone 1
      #|3 Text "Promote" at (117, 21, 13)
      #|4 Rect "" at (117, 350, 4) size 233 x 233 thick 8 tone 2
      #|5 Text "Re-evaluate" at (117, 254, 13)
      #|6 Rect "" at (350, 350, 4) size 233 x 233 thick 8 tone 3
      #|7 Text "Improve" at (350, 254, 13)
      #|8 Text "Low reach" at (117, 487, 0)
      #|9 Text "High reach" at (350, 487, 0)
      #|10 Text "Low engagement" at (-13, 350, 0)
      #|11 Text "High engagement" at (-13, 117, 0)
      #|12 Circle "" at (140, 186, 41) size 13 x 13 thick 13 tone 4
      #|13 Text "Newsletter" at (140, 207, 34)
      #|14 Circle "" at (210, 359, 41) size 13 x 13 thick 13 tone 4
      #|15 Text "Podcast" at (210, 380, 34)
      #|16 Circle "" at (266, 144, 41) size 13 x 13 thick 13 tone 4
      #|17 Text "Video series" at (266, 165, 34)
      #|18 Circle "" at (363, 308, 41) size 13 x 13 thick 13 tone 4
      #|19 Text "Trade fair" at (363, 329, 34)
      #|20 Circle "" at (382, 65, 41) size 13 x 13 thick 13 tone 4
      #|21 Text "Social ads" at (382, 86, 34)
      #|22 Circle "" at (84, 84, 41) size 13 x 13 thick 13 tone 4
      #|23 Text "Webinars" at (84, 105, 34)
      #|24 Circle "" at (93, 396, 41) size 13 x 13 thick 13 tone 4
      #|25 Text "Print flyer" at (93, 417, 34)
    ),
  )
}
