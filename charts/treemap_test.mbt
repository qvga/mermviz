///|
test "treemap leaf areas are proportional to their values" {
  let source =
    #|treemap-beta
    #|  "Big": 60
    #|  "Mid": 30
    #|  "Small": 10
  inspect(
    summary(source),
    content=(
      #|title ""
      #|0 Rect "Big\n60" at (204, 210, 11) size 404 x 416 thick 21 tone 0
      #|1 Rect "Mid\n30" at (544, 158, 11) size 268 x 311 thick 21 tone 1
      #|2 Rect "Small\n10" at (544, 368, 11) size 268 x 101 thick 21 tone 2
    ),
  )
}

///|
test "treemap section is a back tile with its leaves one terrace forward" {
  let source =
    #|treemap-beta
    #|  "Products"
    #|    "Hardware": 300
    #|    "Software": 100
    #|  "Services": 200
  inspect(
    summary(source),
    content=(
      #|title ""
      #|0 Rect "" at (227, 210, 11) size 449 x 416 thick 21 tone 0
      #|1 Text "Products" at (8, 15, 29)
      #|2 Rect "Hardware\n300" at (171, 221, 32) size 329 x 385 thick 21 tone 0
      #|3 Rect "Software\n100" at (393, 221, 32) size 107 x 385 thick 21 tone 0
      #|4 Rect "Services\n200" at (567, 210, 11) size 223 x 416 thick 21 tone 1
    ),
  )
}

///|
test "treemap nested sections raise their leaves by one terrace per level" {
  let source =
    #|treemap-beta
    #|  "A"
    #|    "B"
    #|      "C"
    #|        "Leaf": 5
    #|    "Side": 5
  inspect(
    summary(source),
    content=(
      #|title ""
      #|0 Rect "" at (340, 210, 11) size 676 x 416 thick 21 tone 0
      #|1 Text "A" at (8, 15, 29)
      #|2 Rect "" at (173, 221, 32) size 331 x 385 thick 21 tone 0
      #|3 Text "B" at (13, 41, 50)
      #|4 Rect "" at (173, 231, 53) size 321 x 354 thick 21 tone 0
      #|5 Text "C" at (18, 67, 71)
      #|6 Rect "Leaf\n5" at (173, 242, 74) size 311 x 323 thick 21 tone 0
      #|7 Rect "Side\n5" at (508, 221, 32) size 331 x 385 thick 21 tone 0
    ),
  )
}

///|
test "treemap class suffix and classDef are skipped" {
  let source =
    #|treemap-beta
    #|  "Main"
    #|    "Item A": 20:::important
    #|    "Item B": 20
    #|  classDef important fill:#f96,stroke:#333
  inspect(
    summary(source),
    content=(
      #|title ""
      #|0 Rect "" at (340, 210, 11) size 676 x 416 thick 21 tone 0
      #|1 Text "Main" at (8, 15, 29)
      #|2 Rect "Item A\n20" at (173, 221, 32) size 331 x 385 thick 21 tone 0
      #|3 Rect "Item B\n20" at (508, 221, 32) size 331 x 385 thick 21 tone 0
    ),
  )
}

///|
test "treemap leaf without value and empty section are left out" {
  let source =
    #|treemap-beta
    #|  "Empty section"
    #|  "Zero": 0
    #|  "Real": 4
  inspect(
    summary(source),
    content=(
      #|title ""
      #|0 Rect "Real\n4" at (340, 210, 11) size 676 x 416 thick 21 tone 0
    ),
  )
}

///|
test "treemap value that is not a number is an error" {
  let source =
    #|treemap-beta
    #|  "Item": lots
  inspect(
    summary(source),
    content=(
      #|error: Line 2: `lots` is not a number.
    ),
  )
}

///|
test "treemap negative value is an error" {
  let source =
    #|treemap-beta
    #|  "Item": -3
  inspect(
    summary(source),
    content=(
      #|error: Line 2: A treemap value cannot be negative.
    ),
  )
}

///|
test "treemap sample lays out" {
  let source =
    #|treemap-beta
    #|    title Monthly household budget
    #|    "Housing"
    #|        "Rent": 950
    #|        "Power": 260
    #|    "Food"
    #|        "Groceries": 420
    #|        "Dining": 280
    #|    "Transport"
    #|        "Car"
    #|            "Fuel": 220
    #|            "Tax": 200
    #|        "Bus": 180
    #|    "Leisure"
    #|        "Travel": 280
    #|        "Sports": 150
    #|    "Savings": 400
  inspect(
    laid_out(source),
    content=(
      #|20 nodes, 744 x 526
    ),
  )
}

///|
test "treemap sample parses" {
  let source =
    #|treemap-beta
    #|    title Monthly household budget
    #|    "Housing"
    #|        "Rent": 950
    #|        "Power": 260
    #|    "Food"
    #|        "Groceries": 420
    #|        "Dining": 280
    #|    "Transport"
    #|        "Car"
    #|            "Fuel": 220
    #|            "Tax": 200
    #|        "Bus": 180
    #|    "Leisure"
    #|        "Travel": 280
    #|        "Sports": 150
    #|    "Savings": 400
  inspect(
    summary(source),
    content=(
      #|title "Monthly household budget"
      #|0 Rect "" at (123, 210, 11) size 242 x 416 thick 21 tone 0
      #|1 Text "Housing" at (8, 15, 29)
      #|2 Rect "Rent\n950" at (123, 179, 32) size 232 x 302 thick 21 tone 0
      #|3 Rect "Power\n260" at (123, 373, 32) size 232 x 80 thick 21 tone 0
      #|4 Rect "" at (379, 113, 11) size 261 x 222 thick 21 tone 1
      #|5 Text "Food" at (254, 15, 29)
      #|6 Rect "Groceries\n420" at (328, 124, 32) size 149 x 191 thick 21 tone 1
      #|7 Rect "Dining\n280" at (455, 124, 32) size 98 x 191 thick 21 tone 1
      #|8 Rect "" at (379, 323, 11) size 261 x 190 thick 21 tone 2
      #|9 Text "Transport" at (254, 241, 29)
      #|10 Rect "" at (340, 334, 32) size 174 x 159 thick 21 tone 2
      #|11 Text "Car" at (259, 267, 50)
      #|12 Rect "Fuel\n220" at (300, 344, 53) size 84 x 128 thick 21 tone 2
      #|13 Rect "Tax\n200" at (385, 344, 53) size 76 x 128 thick 21 tone 2
      #|14 Rect "Bus\n180" at (468, 334, 32) size 72 x 159 thick 21 tone 2
      #|15 Rect "" at (596, 109, 11) size 165 x 214 thick 21 tone 3
      #|16 Text "Leisure" at (519, 15, 29)
      #|17 Rect "Travel\n280" at (596, 87, 32) size 155 x 118 thick 21 tone 3
      #|18 Rect "Sports\n150" at (596, 180, 32) size 155 x 61 thick 21 tone 3
      #|19 Rect "Savings\n400" at (596, 319, 11) size 165 x 199 thick 21 tone 4
    ),
  )
}
