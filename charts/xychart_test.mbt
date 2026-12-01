///|
test "xychart draws grouped bars and a line over categories" {
  let source =
    #|xychart-beta
    #|  title "Sales"
    #|  x-axis [a, b, "c d"]
    #|  y-axis "Units" 0 --> 10
    #|  bar [2, 4, 6]
    #|  bar [1, 3, 5]
    #|  line [3, 5, 9]
  inspect(
    summary(source),
    content=(
      #|title "Sales"
      #|0 Hidden at (0, 340, 0)
      #|1 Hidden at (0, 0, 0)
      #|2 Text "0" at (-8, 340, 0)
      #|3 Text "2" at (-8, 272, 0)
      #|4 Hidden at (0, 272, 0)
      #|5 Hidden at (550, 272, 0)
      #|6 Text "4" at (-8, 204, 0)
      #|7 Hidden at (0, 204, 0)
      #|8 Hidden at (550, 204, 0)
      #|9 Text "6" at (-8, 136, 0)
      #|10 Hidden at (0, 136, 0)
      #|11 Hidden at (550, 136, 0)
      #|12 Text "8" at (-8, 68, 0)
      #|13 Hidden at (0, 68, 0)
      #|14 Hidden at (550, 68, 0)
      #|15 Text "10" at (-8, 0, 0)
      #|16 Hidden at (0, 0, 0)
      #|17 Hidden at (550, 0, 0)
      #|18 Hidden at (0, 340, 0)
      #|19 Hidden at (550, 340, 0)
      #|20 Text "a" at (92, 361, 0)
      #|21 Text "b" at (275, 361, 0)
      #|22 Text "c d" at (458, 361, 0)
      #|23 Text "Units" at (0, -34, 0)
      #|24 Rect "" at (63, 306, 17) size 57 x 68 thick 34 tone 0
      #|25 Rect "" at (247, 272, 17) size 57 x 136 thick 34 tone 0
      #|26 Rect "" at (430, 238, 17) size 57 x 204 thick 34 tone 0
      #|27 Rect "" at (120, 323, 30) size 57 x 34 thick 34 tone 1
      #|28 Rect "" at (303, 289, 30) size 57 x 102 thick 34 tone 1
      #|29 Rect "" at (487, 255, 30) size 57 x 170 thick 34 tone 1
      #|30 Circle "" at (92, 238, 114) size 13 x 13 thick 8 tone 2
      #|31 Circle "" at (275, 170, 114) size 13 x 13 thick 8 tone 2
      #|32 Circle "" at (458, 34, 114) size 13 x 13 thick 8 tone 2
      #|link 0-1 Solid NoEnd tone -1
      #|link 4-5 Dotted NoEnd tone -1
      #|link 7-8 Dotted NoEnd tone -1
      #|link 10-11 Dotted NoEnd tone -1
      #|link 13-14 Dotted NoEnd tone -1
      #|link 16-17 Dotted NoEnd tone -1
      #|link 18-19 Solid NoEnd tone -1
      #|link 30-31 Solid NoEnd tone 2
      #|link 31-32 Solid NoEnd tone 2
    ),
  )
}

///|
test "xychart derives the value range from the data and includes zero" {
  let source =
    #|xychart-beta
    #|  bar [12, 47]
  inspect(
    summary(source, lines=false),
    content=(
      #|title ""
      #|2 Text "0" at (-8, 340, 0)
      #|3 Text "10" at (-8, 272, 0)
      #|6 Text "20" at (-8, 204, 0)
      #|9 Text "30" at (-8, 136, 0)
      #|12 Text "40" at (-8, 68, 0)
      #|15 Text "50" at (-8, 0, 0)
      #|20 Text "1" at (138, 361, 0)
      #|21 Text "2" at (413, 361, 0)
      #|22 Rect "" at (138, 299, 17) size 170 x 82 thick 34 tone 0
      #|23 Rect "" at (413, 180, 17) size 170 x 320 thick 34 tone 0
    ),
  )
}

///|
test "xychart draws negative bars below a solid zero line" {
  let source =
    #|xychart-beta
    #|  x-axis [q1, q2]
    #|  bar [-20, 30]
  inspect(
    summary(source),
    content=(
      #|title ""
      #|0 Hidden at (0, 340, 0)
      #|1 Hidden at (0, 0, 0)
      #|2 Text "-20" at (-8, 340, 0)
      #|3 Text "-10" at (-8, 272, 0)
      #|4 Hidden at (0, 272, 0)
      #|5 Hidden at (550, 272, 0)
      #|6 Text "0" at (-8, 204, 0)
      #|7 Hidden at (0, 204, 0)
      #|8 Hidden at (550, 204, 0)
      #|9 Text "10" at (-8, 136, 0)
      #|10 Hidden at (0, 136, 0)
      #|11 Hidden at (550, 136, 0)
      #|12 Text "20" at (-8, 68, 0)
      #|13 Hidden at (0, 68, 0)
      #|14 Hidden at (550, 68, 0)
      #|15 Text "30" at (-8, 0, 0)
      #|16 Hidden at (0, 0, 0)
      #|17 Hidden at (550, 0, 0)
      #|18 Hidden at (0, 340, 0)
      #|19 Hidden at (550, 340, 0)
      #|20 Text "q1" at (138, 361, 0)
      #|21 Text "q2" at (413, 361, 0)
      #|22 Rect "" at (138, 272, 17) size 170 x 136 thick 34 tone 0
      #|23 Rect "" at (413, 102, 17) size 170 x 204 thick 34 tone 0
      #|link 0-1 Solid NoEnd tone -1
      #|link 4-5 Dotted NoEnd tone -1
      #|link 7-8 Solid NoEnd tone -1
      #|link 10-11 Dotted NoEnd tone -1
      #|link 13-14 Dotted NoEnd tone -1
      #|link 16-17 Dotted NoEnd tone -1
      #|link 18-19 Solid NoEnd tone -1
    ),
  )
}

///|
test "xychart horizontal puts categories on the left and values at the bottom" {
  let source =
    #|xychart-beta horizontal
    #|  x-axis Team [red, blue]
    #|  y-axis Score 0 --> 4
    #|  bar [1, 4]
  inspect(
    summary(source, lines=false),
    content=(
      #|title ""
      #|2 Text "0" at (0, 361, 0)
      #|3 Text "1" at (138, 361, 0)
      #|6 Text "2" at (275, 361, 0)
      #|9 Text "3" at (413, 361, 0)
      #|12 Text "4" at (550, 361, 0)
      #|17 Text "red" at (-8, 85, 0)
      #|18 Text "blue" at (-8, 255, 0)
      #|19 Text "Score" at (275, 395, 0)
      #|20 Text "Team" at (0, -34, 0)
      #|21 Rect "" at (69, 85, 17) size 138 x 105 thick 34 tone 0
      #|22 Rect "" at (275, 255, 17) size 550 x 105 thick 34 tone 0
    ),
  )
}

///|
test "xychart numeric x range labels the points evenly" {
  let source =
    #|xychart-beta
    #|  x-axis "Time" 0 --> 30
    #|  line [1, 2, 3, 4]
  inspect(
    summary(source, lines=false),
    content=(
      #|title ""
      #|2 Text "0" at (-8, 340, 0)
      #|3 Text "1" at (-8, 255, 0)
      #|6 Text "2" at (-8, 170, 0)
      #|9 Text "3" at (-8, 85, 0)
      #|12 Text "4" at (-8, 0, 0)
      #|17 Text "0" at (69, 361, 0)
      #|18 Text "10" at (206, 361, 0)
      #|19 Text "20" at (344, 361, 0)
      #|20 Text "30" at (481, 361, 0)
      #|21 Text "Time" at (275, 395, 0)
      #|22 Circle "" at (69, 255, 114) size 13 x 13 thick 8 tone 0
      #|23 Circle "" at (206, 170, 114) size 13 x 13 thick 8 tone 0
      #|24 Circle "" at (344, 85, 114) size 13 x 13 thick 8 tone 0
      #|25 Circle "" at (481, 0, 114) size 13 x 13 thick 8 tone 0
    ),
  )
}

///|
test "xychart named series get a legend" {
  let source =
    #|xychart-beta
    #|  bar "Income" [1, 2]
    #|  line "Cost" [2, 1]
  inspect(
    summary(source, lines=false),
    content=(
      #|title ""
      #|2 Text "0" at (-8, 340, 0)
      #|3 Text "0.5" at (-8, 255, 0)
      #|6 Text "1" at (-8, 170, 0)
      #|9 Text "1.5" at (-8, 85, 0)
      #|12 Text "2" at (-8, 0, 0)
      #|17 Text "1" at (138, 361, 0)
      #|18 Text "2" at (413, 361, 0)
      #|19 Rect "" at (138, 255, 17) size 170 x 170 thick 34 tone 0
      #|20 Rect "" at (413, 170, 17) size 170 x 340 thick 34 tone 0
      #|21 Circle "" at (138, 0, 114) size 13 x 13 thick 8 tone 1
      #|22 Circle "" at (413, 170, 114) size 13 x 13 thick 8 tone 1
      #|23 Rect "" at (591, 153, 7) size 13 x 13 thick 13 tone 0
      #|24 Text "Income" at (605, 153, 0)
      #|25 Rect "" at (591, 187, 7) size 13 x 13 thick 13 tone 1
      #|26 Text "Cost" at (605, 187, 0)
    ),
  )
}

///|
test "xychart value that is not a number is an error" {
  let source =
    #|xychart-beta
    #|  bar [1, two, 3]
  inspect(
    summary(source),
    content=(
      #|error: Line 2: `two` is not a number.
    ),
  )
}

///|
test "xychart series without brackets is an error" {
  let source =
    #|xychart-beta
    #|  line 1, 2, 3
  inspect(
    summary(source),
    content=(
      #|error: Line 2: Expected a list of numbers in square brackets, for example `[1, 2, 3]`.
    ),
  )
}

///|
test "xychart axis range from high to low is an error" {
  let source =
    #|xychart-beta
    #|  y-axis 10 --> 0
    #|  bar [1]
  inspect(
    summary(source),
    content=(
      #|error: Line 2: An axis range must go from a lower to a higher value.
    ),
  )
}

///|
test "xychart without data gives an empty scene" {
  let source =
    #|xychart-beta
    #|  title "Nothing yet"
  inspect(
    summary(source),
    content=(
      #|title "Nothing yet"
    ),
  )
}

///|
test "xychart sample lays out" {
  let source =
    #|xychart-beta
    #|    title "Webshop revenue and target 2025"
    #|    x-axis [Jan, Feb, Mar, Apr, May, Jun, Jul, Aug, Sep, Oct, Nov, Dec]
    #|    y-axis "Revenue (k EUR)" 0 --> 125
    #|    bar "Revenue" [42, 48, 55, 61, 58, 72, 80, 77, 85, 93, 104, 112]
    #|    line "Target" [40, 46, 52, 58, 64, 70, 76, 82, 88, 94, 100, 106]
    #|    line "Last year" [35, 37, 44, 47, 52, 55, 63, 66, 68, 75, 88, 97]
  inspect(
    laid_out(source),
    content=(
      #|75 nodes, 826 x 531
    ),
  )
}

///|
test "xychart sample parses" {
  let source =
    #|xychart-beta
    #|    title "Webshop revenue and target 2025"
    #|    x-axis [Jan, Feb, Mar, Apr, May, Jun, Jul, Aug, Sep, Oct, Nov, Dec]
    #|    y-axis "Revenue (k EUR)" 0 --> 125
    #|    bar "Revenue" [42, 48, 55, 61, 58, 72, 80, 77, 85, 93, 104, 112]
    #|    line "Target" [40, 46, 52, 58, 64, 70, 76, 82, 88, 94, 100, 106]
    #|    line "Last year" [35, 37, 44, 47, 52, 55, 63, 66, 68, 75, 88, 97]
  inspect(
    summary(source, lines=false),
    content=(
      #|title "Webshop revenue and target 2025"
      #|2 Text "0" at (-8, 340, 0)
      #|3 Text "25" at (-8, 272, 0)
      #|6 Text "50" at (-8, 204, 0)
      #|9 Text "75" at (-8, 136, 0)
      #|12 Text "100" at (-8, 68, 0)
      #|15 Text "125" at (-8, 0, 0)
      #|20 Text "Jan" at (23, 361, 0)
      #|21 Text "Feb" at (69, 361, 0)
      #|22 Text "Mar" at (115, 361, 0)
      #|23 Text "Apr" at (160, 361, 0)
      #|24 Text "May" at (206, 361, 0)
      #|25 Text "Jun" at (252, 361, 0)
      #|26 Text "Jul" at (298, 361, 0)
      #|27 Text "Aug" at (344, 361, 0)
      #|28 Text "Sep" at (390, 361, 0)
      #|29 Text "Oct" at (435, 361, 0)
      #|30 Text "Nov" at (481, 361, 0)
      #|31 Text "Dec" at (527, 361, 0)
      #|32 Text "Revenue (k EUR)" at (0, -34, 0)
      #|33 Rect "" at (23, 283, 17) size 28 x 114 thick 34 tone 0
      #|34 Rect "" at (69, 275, 17) size 28 x 131 thick 34 tone 0
      #|35 Rect "" at (115, 265, 17) size 28 x 150 thick 34 tone 0
      #|36 Rect "" at (160, 257, 17) size 28 x 166 thick 34 tone 0
      #|37 Rect "" at (206, 261, 17) size 28 x 158 thick 34 tone 0
      #|38 Rect "" at (252, 242, 17) size 28 x 196 thick 34 tone 0
      #|39 Rect "" at (298, 231, 17) size 28 x 218 thick 34 tone 0
      #|40 Rect "" at (344, 235, 17) size 28 x 209 thick 34 tone 0
      #|41 Rect "" at (390, 224, 17) size 28 x 231 thick 34 tone 0
      #|42 Rect "" at (435, 214, 17) size 28 x 253 thick 34 tone 0
      #|43 Rect "" at (481, 199, 17) size 28 x 283 thick 34 tone 0
      #|44 Rect "" at (527, 188, 17) size 28 x 305 thick 34 tone 0
      #|45 Circle "" at (23, 231, 114) size 13 x 13 thick 8 tone 1
      #|46 Circle "" at (69, 215, 114) size 13 x 13 thick 8 tone 1
      #|47 Circle "" at (115, 199, 114) size 13 x 13 thick 8 tone 1
      #|48 Circle "" at (160, 182, 114) size 13 x 13 thick 8 tone 1
      #|49 Circle "" at (206, 166, 114) size 13 x 13 thick 8 tone 1
      #|50 Circle "" at (252, 150, 114) size 13 x 13 thick 8 tone 1
      #|51 Circle "" at (298, 133, 114) size 13 x 13 thick 8 tone 1
      #|52 Circle "" at (344, 117, 114) size 13 x 13 thick 8 tone 1
      #|53 Circle "" at (390, 101, 114) size 13 x 13 thick 8 tone 1
      #|54 Circle "" at (435, 84, 114) size 13 x 13 thick 8 tone 1
      #|55 Circle "" at (481, 68, 114) size 13 x 13 thick 8 tone 1
      #|56 Circle "" at (527, 52, 114) size 13 x 13 thick 8 tone 1
      #|57 Circle "" at (23, 245, 135) size 13 x 13 thick 8 tone 2
      #|58 Circle "" at (69, 239, 135) size 13 x 13 thick 8 tone 2
      #|59 Circle "" at (115, 220, 135) size 13 x 13 thick 8 tone 2
      #|60 Circle "" at (160, 212, 135) size 13 x 13 thick 8 tone 2
      #|61 Circle "" at (206, 199, 135) size 13 x 13 thick 8 tone 2
      #|62 Circle "" at (252, 190, 135) size 13 x 13 thick 8 tone 2
      #|63 Circle "" at (298, 169, 135) size 13 x 13 thick 8 tone 2
      #|64 Circle "" at (344, 160, 135) size 13 x 13 thick 8 tone 2
      #|65 Circle "" at (390, 155, 135) size 13 x 13 thick 8 tone 2
      #|66 Circle "" at (435, 136, 135) size 13 x 13 thick 8 tone 2
      #|67 Circle "" at (481, 101, 135) size 13 x 13 thick 8 tone 2
      #|68 Circle "" at (527, 76, 135) size 13 x 13 thick 8 tone 2
      #|69 Rect "" at (591, 136, 7) size 13 x 13 thick 13 tone 0
      #|70 Text "Revenue" at (605, 136, 0)
      #|71 Rect "" at (591, 170, 7) size 13 x 13 thick 13 tone 1
      #|72 Text "Target" at (605, 170, 0)
      #|73 Rect "" at (591, 204, 7) size 13 x 13 thick 13 tone 2
      #|74 Text "Last year" at (605, 204, 0)
    ),
  )
}
