///|
test "pie slices cover the full circle in source order" {
  let source =
    #|pie title Pets
    #|  "Dogs" : 50
    #|  "Cats" : 25
    #|  "Birds" : 25
  inspect(
    summary(source),
    content=(
      #|title "Pets"
      #|0 Wedge(-90..90) "" at (0, 0, 34) size 288 x 288 thick 68 tone 0
      #|1 Text "50%" at (89, 0, 76)
      #|2 Wedge(90..180) "" at (0, 0, 20) size 288 x 288 thick 41 tone 1
      #|3 Text "25%" at (-63, 63, 49)
      #|4 Wedge(180..270) "" at (0, 0, 20) size 288 x 288 thick 41 tone 2
      #|5 Text "25%" at (-63, -63, 49)
      #|6 Rect "" at (206, -34, 7) size 13 x 13 thick 13 tone 0
      #|7 Text "Dogs  50%" at (220, -34, 0)
      #|8 Rect "" at (206, 0, 7) size 13 x 13 thick 13 tone 1
      #|9 Text "Cats  25%" at (220, 0, 0)
      #|10 Rect "" at (206, 34, 7) size 13 x 13 thick 13 tone 2
      #|11 Text "Birds  25%" at (220, 34, 0)
    ),
  )
}

///|
test "pie legend shows the raw value when showData is set" {
  let source =
    #|pie showData
    #|  title Votes
    #|  "Yes" : 3
    #|  "No" : 1
  inspect(
    summary(source),
    content=(
      #|title "Votes"
      #|0 Wedge(-90..180) "" at (0, 0, 34) size 288 x 288 thick 68 tone 0
      #|1 Text "75%" at (63, 63, 76)
      #|2 Wedge(180..270) "" at (0, 0, 16) size 288 x 288 thick 31 tone 1
      #|3 Text "25%" at (-63, -63, 39)
      #|4 Rect "" at (206, -17, 7) size 13 x 13 thick 13 tone 0
      #|5 Text "Yes  75% (3)" at (220, -17, 0)
      #|6 Rect "" at (206, 17, 7) size 13 x 13 thick 13 tone 1
      #|7 Text "No  25% (1)" at (220, 17, 0)
    ),
  )
}

///|
test "pie slice below six percent has no percentage text on it" {
  let source =
    #|pie
    #|  "Large" : 97
    #|  "Small" : 3
  inspect(
    summary(source),
    content=(
      #|title ""
      #|0 Wedge(-90..259) "" at (0, 0, 34) size 288 x 288 thick 68 tone 0
      #|1 Text "97%" at (8, 89, 76)
      #|2 Wedge(259..270) "" at (0, 0, 7) size 288 x 288 thick 15 tone 1
      #|3 Rect "" at (206, -17, 7) size 13 x 13 thick 13 tone 0
      #|4 Text "Large  97%" at (220, -17, 0)
      #|5 Rect "" at (206, 17, 7) size 13 x 13 thick 13 tone 1
      #|6 Text "Small  3%" at (220, 17, 0)
    ),
  )
}

///|
test "pie skips accessibility and unknown statements" {
  let source =
    #|pie
    #|  accTitle: Key elements
    #|  accDescr {
    #|    "This is": not a slice
    #|  }
    #|  someOption 12
    #|  "Only" : 1
  inspect(
    summary(source),
    content=(
      #|title ""
      #|0 Wedge(-90..270) "" at (0, 0, 34) size 288 x 288 thick 68 tone 0
      #|1 Text "100%" at (0, 89, 76)
      #|2 Rect "" at (206, 0, 7) size 13 x 13 thick 13 tone 0
      #|3 Text "Only  100%" at (220, 0, 0)
    ),
  )
}

///|
test "pie uses the front matter title when no title statement is present" {
  let source =
    #|---
    #|title: From front matter
    #|---
    #|pie
    #|  "A" : 1
  inspect(
    summary(source),
    content=(
      #|title "From front matter"
      #|0 Wedge(-90..270) "" at (0, 0, 34) size 288 x 288 thick 68 tone 0
      #|1 Text "100%" at (0, 89, 76)
      #|2 Rect "" at (206, 0, 7) size 13 x 13 thick 13 tone 0
      #|3 Text "A  100%" at (220, 0, 0)
    ),
  )
}

///|
test "pie value that is not a number is an error" {
  let source =
    #|pie
    #|  "Dogs" : many
  inspect(
    summary(source),
    content=(
      #|error: Line 2: `many` is not a number.
    ),
  )
}

///|
test "pie negative value is an error" {
  let source =
    #|pie
    #|  "Dogs" : -4
  inspect(
    summary(source),
    content=(
      #|error: Line 2: A slice value cannot be negative.
    ),
  )
}

///|
test "pie without slices is an error" {
  let source =
    #|pie title Empty
  inspect(
    summary(source),
    content=(
      #|error: Line 1: A pie chart needs a slice with a value above zero, for example `"Dogs" : 40`.
    ),
  )
}

///|
test "pie sample lays out" {
  let source =
    #|pie showData title Energy mix of the city grid
    #|    "Wind" : 38.5
    #|    "Solar" : 24
    #|    "Hydro" : 16
    #|    "Nuclear" : 12
    #|    "Natural gas" : 7.5
    #|    "Other" : 2
  inspect(
    laid_out(source),
    content=(
      #|23 nodes, 610 x 398
    ),
  )
}

///|
test "pie sample parses" {
  let source =
    #|pie showData title Energy mix of the city grid
    #|    "Wind" : 38.5
    #|    "Solar" : 24
    #|    "Hydro" : 16
    #|    "Nuclear" : 12
    #|    "Natural gas" : 7.5
    #|    "Other" : 2
  inspect(
    summary(source),
    content=(
      #|title "Energy mix of the city grid"
      #|0 Wedge(-90..49) "" at (0, 0, 34) size 288 x 288 thick 68 tone 0
      #|1 Text "38.5%" at (83, -31, 76)
      #|2 Wedge(49..135) "" at (0, 0, 24) size 288 x 288 thick 47 tone 1
      #|3 Text "24%" at (-3, 89, 55)
      #|4 Wedge(135..193) "" at (0, 0, 18) size 288 x 288 thick 36 tone 2
      #|5 Text "16%" at (-85, 25, 44)
      #|6 Wedge(193..236) "" at (0, 0, 15) size 288 x 288 thick 30 tone 3
      #|7 Text "12%" at (-74, -50, 38)
      #|8 Wedge(236..263) "" at (0, 0, 12) size 288 x 288 thick 24 tone 4
      #|9 Text "7.5%" at (-31, -83, 32)
      #|10 Wedge(263..270) "" at (0, 0, 8) size 288 x 288 thick 16 tone 5
      #|11 Rect "" at (206, -85, 7) size 13 x 13 thick 13 tone 0
      #|12 Text "Wind  38.5% (38.5)" at (220, -85, 0)
      #|13 Rect "" at (206, -51, 7) size 13 x 13 thick 13 tone 1
      #|14 Text "Solar  24% (24)" at (220, -51, 0)
      #|15 Rect "" at (206, -17, 7) size 13 x 13 thick 13 tone 2
      #|16 Text "Hydro  16% (16)" at (220, -17, 0)
      #|17 Rect "" at (206, 17, 7) size 13 x 13 thick 13 tone 3
      #|18 Text "Nuclear  12% (12)" at (220, 17, 0)
      #|19 Rect "" at (206, 51, 7) size 13 x 13 thick 13 tone 4
      #|20 Text "Natural gas  7.5% (7.5)" at (220, 51, 0)
      #|21 Rect "" at (206, 85, 7) size 13 x 13 thick 13 tone 5
      #|22 Text "Other  2% (2)" at (220, 85, 0)
    ),
  )
}
