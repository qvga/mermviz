///|
test "packet fields are boxes with their first and last bit number" {
  let source =
    #|packet-beta
    #|  title Header
    #|  0-15: "Source Port"
    #|  16-31: "Destination Port"
    #|  32: "Flag"
  inspect(
    summary(source),
    content=(
      #|title "Header"
      #|0 Rect "Source Port" at (272, 0, 7) size 544 x 34 thick 13 tone 0
      #|1 Text "0" at (17, -28, 0)
      #|2 Text "15" at (527, -28, 0)
      #|3 Rect "Destination Port" at (816, 0, 4) size 544 x 34 thick 8 tone 1
      #|4 Text "16" at (561, -28, 0)
      #|5 Text "31" at (1071, -28, 0)
      #|6 Rect "Flag" at (17, 68, 7) size 34 x 34 thick 13 tone 2
      #|7 Text "32" at (17, 40, 0)
    ),
  )
}

///|
test "packet field that crosses a row end is split into one box per row" {
  let source =
    #|packet-beta
    #|  0-23: "Start"
    #|  24-71: "Payload"
  inspect(
    summary(source),
    content=(
      #|title ""
      #|0 Rect "Start" at (408, 0, 7) size 816 x 34 thick 13 tone 0
      #|1 Text "0" at (17, -28, 0)
      #|2 Text "23" at (799, -28, 0)
      #|3 Rect "Payload" at (952, 0, 4) size 272 x 34 thick 8 tone 1
      #|4 Text "24" at (833, -28, 0)
      #|5 Text "31" at (1071, -28, 0)
      #|6 Rect "Payload" at (544, 68, 4) size 1088 x 34 thick 8 tone 1
      #|7 Text "32" at (17, 40, 0)
      #|8 Text "63" at (1071, 40, 0)
      #|9 Rect "Payload" at (136, 136, 4) size 272 x 34 thick 8 tone 1
      #|10 Text "64" at (17, 108, 0)
      #|11 Text "71" at (255, 108, 0)
    ),
  )
}

///|
test "packet relative field starts after the field before" {
  let source =
    #|packet-beta
    #|  +8: "Type"
    #|  +4: "Code"
    #|  12-15: "Flags"
    #|  +16: "Checksum"
  inspect(
    summary(source),
    content=(
      #|title ""
      #|0 Rect "Type" at (136, 0, 7) size 272 x 34 thick 13 tone 0
      #|1 Text "0" at (17, -28, 0)
      #|2 Text "7" at (255, -28, 0)
      #|3 Rect "Code" at (340, 0, 4) size 136 x 34 thick 8 tone 1
      #|4 Text "8" at (289, -28, 0)
      #|5 Text "11" at (391, -28, 0)
      #|6 Rect "Flags" at (476, 0, 7) size 136 x 34 thick 13 tone 2
      #|7 Text "12" at (425, -28, 0)
      #|8 Text "15" at (527, -28, 0)
      #|9 Rect "Checksum" at (816, 0, 4) size 544 x 34 thick 8 tone 3
      #|10 Text "16" at (561, -28, 0)
      #|11 Text "31" at (1071, -28, 0)
    ),
  )
}

///|
test "packet gap between fields is left empty" {
  let source =
    #|packet-beta
    #|  0-3: "A"
    #|  8-11: "B"
  inspect(
    summary(source),
    content=(
      #|title ""
      #|0 Rect "A" at (68, 0, 7) size 136 x 34 thick 13 tone 0
      #|1 Text "0" at (17, -28, 0)
      #|2 Text "3" at (119, -28, 0)
      #|3 Rect "B" at (340, 0, 4) size 136 x 34 thick 8 tone 1
      #|4 Text "8" at (289, -28, 0)
      #|5 Text "11" at (391, -28, 0)
    ),
  )
}

///|
test "packet field that overlaps the field before is an error" {
  let source =
    #|packet-beta
    #|  0-15: "A"
    #|  8-23: "B"
  inspect(
    summary(source),
    content=(
      #|error: Line 3: This field starts at bit 8, but the field before it ends at bit 15.
    ),
  )
}

///|
test "packet field with end before start is an error" {
  let source =
    #|packet-beta
    #|  15-0: "A"
  inspect(
    summary(source),
    content=(
      #|error: Line 2: A field must hold at least one bit.
    ),
  )
}

///|
test "packet bit number that is not a number is an error" {
  let source =
    #|packet-beta
    #|  0-x: "A"
  inspect(
    summary(source),
    content=(
      #|error: Line 2: `x` is not a number.
    ),
  )
}

///|
test "packet sample lays out" {
  let source =
    #|packet-beta
    #|    title UDP datagram in an IPv4 packet
    #|    0-3: "Version"
    #|    4-7: "IHL"
    #|    8-15: "Type of service"
    #|    16-31: "Total length"
    #|    32-47: "Identification"
    #|    48-50: "Flags"
    #|    51-63: "Fragment offset"
    #|    64-71: "Time to live"
    #|    72-79: "Protocol"
    #|    80-95: "Header checksum"
    #|    96-127: "Source address"
    #|    128-159: "Destination address"
    #|    160-175: "Source port"
    #|    176-191: "Destination port"
    #|    192-207: "Length"
    #|    208-223: "Checksum"
    #|    224-287: "Data"
  inspect(
    laid_out(source),
    content=(
      #|54 nodes, 1157 x 712
    ),
  )
}

///|
test "packet sample parses" {
  let source =
    #|packet-beta
    #|    title UDP datagram in an IPv4 packet
    #|    0-3: "Version"
    #|    4-7: "IHL"
    #|    8-15: "Type of service"
    #|    16-31: "Total length"
    #|    32-47: "Identification"
    #|    48-50: "Flags"
    #|    51-63: "Fragment offset"
    #|    64-71: "Time to live"
    #|    72-79: "Protocol"
    #|    80-95: "Header checksum"
    #|    96-127: "Source address"
    #|    128-159: "Destination address"
    #|    160-175: "Source port"
    #|    176-191: "Destination port"
    #|    192-207: "Length"
    #|    208-223: "Checksum"
    #|    224-287: "Data"
  inspect(
    summary(source),
    content=(
      #|title "UDP datagram in an IPv4 packet"
      #|0 Rect "Version" at (68, 0, 7) size 136 x 34 thick 13 tone 0
      #|1 Text "0" at (17, -28, 0)
      #|2 Text "3" at (119, -28, 0)
      #|3 Rect "IHL" at (204, 0, 4) size 136 x 34 thick 8 tone 1
      #|4 Text "4" at (153, -28, 0)
      #|5 Text "7" at (255, -28, 0)
      #|6 Rect "Type of service" at (408, 0, 7) size 272 x 34 thick 13 tone 2
      #|7 Text "8" at (289, -28, 0)
      #|8 Text "15" at (527, -28, 0)
      #|9 Rect "Total length" at (816, 0, 4) size 544 x 34 thick 8 tone 3
      #|10 Text "16" at (561, -28, 0)
      #|11 Text "31" at (1071, -28, 0)
      #|12 Rect "Identification" at (272, 68, 7) size 544 x 34 thick 13 tone 4
      #|13 Text "32" at (17, 40, 0)
      #|14 Text "47" at (527, 40, 0)
      #|15 Rect "Flags" at (595, 68, 4) size 102 x 34 thick 8 tone 5
      #|16 Text "48" at (561, 40, 0)
      #|17 Text "50" at (629, 40, 0)
      #|18 Rect "Fragment offset" at (867, 68, 7) size 442 x 34 thick 13 tone 6
      #|19 Text "51" at (663, 40, 0)
      #|20 Text "63" at (1071, 40, 0)
      #|21 Rect "Time to live" at (136, 136, 4) size 272 x 34 thick 8 tone 7
      #|22 Text "64" at (17, 108, 0)
      #|23 Text "71" at (255, 108, 0)
      #|24 Rect "Protocol" at (408, 136, 7) size 272 x 34 thick 13 tone 8
      #|25 Text "72" at (289, 108, 0)
      #|26 Text "79" at (527, 108, 0)
      #|27 Rect "Header checksum" at (816, 136, 4) size 544 x 34 thick 8 tone 9
      #|28 Text "80" at (561, 108, 0)
      #|29 Text "95" at (1071, 108, 0)
      #|30 Rect "Source address" at (544, 204, 7) size 1088 x 34 thick 13 tone 10
      #|31 Text "96" at (17, 176, 0)
      #|32 Text "127" at (1071, 176, 0)
      #|33 Rect "Destination address" at (544, 272, 4) size 1088 x 34 thick 8 tone 11
      #|34 Text "128" at (17, 244, 0)
      #|35 Text "159" at (1071, 244, 0)
      #|36 Rect "Source port" at (272, 340, 7) size 544 x 34 thick 13 tone 12
      #|37 Text "160" at (17, 312, 0)
      #|38 Text "175" at (527, 312, 0)
      #|39 Rect "Destination port" at (816, 340, 4) size 544 x 34 thick 8 tone 13
      #|40 Text "176" at (561, 312, 0)
      #|41 Text "191" at (1071, 312, 0)
      #|42 Rect "Length" at (272, 408, 7) size 544 x 34 thick 13 tone 14
      #|43 Text "192" at (17, 380, 0)
      #|44 Text "207" at (527, 380, 0)
      #|45 Rect "Checksum" at (816, 408, 4) size 544 x 34 thick 8 tone 15
      #|46 Text "208" at (561, 380, 0)
      #|47 Text "223" at (1071, 380, 0)
      #|48 Rect "Data" at (544, 476, 7) size 1088 x 34 thick 13 tone 16
      #|49 Text "224" at (17, 448, 0)
      #|50 Text "255" at (1071, 448, 0)
      #|51 Rect "Data" at (544, 544, 7) size 1088 x 34 thick 13 tone 16
      #|52 Text "256" at (17, 516, 0)
      #|53 Text "287" at (1071, 516, 0)
    ),
  )
}
