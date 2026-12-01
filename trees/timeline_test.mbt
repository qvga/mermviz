///|
test "each period is a grid column with its events below it" {
  let source =
    #|timeline
    #|    title Releases
    #|    2021 : Alpha
    #|    2022 : Beta : Public launch
    #|    2023
  inspect(
    summary(@trees.parse_timeline, source),
    content=(
      #|timeline LeftRight "Releases"
      #|node period1 Rect "2021" in -1 cell 0,0,1 tone 0
      #|node event1.1 Rounded "Alpha" in -1 cell 0,1,0 tone 0
      #|node period2 Rect "2022" in -1 cell 1,0,1 tone 1
      #|node event2.1 Rounded "Beta" in -1 cell 1,1,0 tone 1
      #|node event2.2 Rounded "Public launch" in -1 cell 1,2,0 tone 1
      #|node period3 Rect "2023" in -1 cell 2,0,1 tone 2
      #|edge 0->2 Solid NoEnd/NoEnd ""
      #|edge 2->5 Solid NoEnd/NoEnd ""
    ),
  )
}

///|
test "a continuation line adds an event to the previous period" {
  let source =
    #|timeline
    #|    2004 : Facebook
    #|         : Google
    #|         : Flickr
    #|    2005 : YouTube
  inspect(
    summary(@trees.parse_timeline, source),
    content=(
      #|timeline LeftRight ""
      #|node period1 Rect "2004" in -1 cell 0,0,1 tone 0
      #|node event1.1 Rounded "Facebook" in -1 cell 0,1,0 tone 0
      #|node event1.2 Rounded "Google" in -1 cell 0,2,0 tone 0
      #|node event1.3 Rounded "Flickr" in -1 cell 0,3,0 tone 0
      #|node period2 Rect "2005" in -1 cell 1,0,1 tone 1
      #|node event2.1 Rounded "YouTube" in -1 cell 1,1,0 tone 1
      #|edge 0->4 Solid NoEnd/NoEnd ""
    ),
  )
}

///|
test "a timeline section frames its periods and sets their color" {
  let source =
    #|timeline
    #|    accTitle: Company history
    #|    section Early years
    #|      1998 : Founded
    #|      1999 : First customer
    #|    section Growth
    #|      2005 : IPO <br> New York
  inspect(
    summary(@trees.parse_timeline, source),
    content=(
      #|timeline LeftRight ""
      #|node period1 Rect "1998" in 0 cell 0,0,1 tone 0
      #|node event1.1 Rounded "Founded" in 0 cell 0,1,0 tone 0
      #|node period2 Rect "1999" in 0 cell 1,0,1 tone 0
      #|node event2.1 Rounded "First customer" in 0 cell 1,1,0 tone 0
      #|node period3 Rect "2005" in 1 cell 2,0,1 tone 1
      #|node event3.1 Rounded "IPO\nNew York" in 1 cell 2,1,0 tone 1
      #|edge 0->2 Solid NoEnd/NoEnd ""
      #|edge 2->4 Solid NoEnd/NoEnd ""
      #|subgraph section0 "Early years" parent -1
      #|subgraph section1 "Growth" parent -1
    ),
  )
}

///|
test "the header TD puts timeline periods below each other" {
  let source =
    #|timeline TD
    #|    Monday : Plan
    #|    Tuesday : Build : Test
  inspect(
    summary(@trees.parse_timeline, source),
    content=(
      #|timeline TopDown ""
      #|node period1 Rect "Monday" in -1 cell 0,0,1 tone 0
      #|node event1.1 Rounded "Plan" in -1 cell 1,0,0 tone 0
      #|node period2 Rect "Tuesday" in -1 cell 0,1,1 tone 1
      #|node event2.1 Rounded "Build" in -1 cell 1,1,0 tone 1
      #|node event2.2 Rounded "Test" in -1 cell 2,1,0 tone 1
      #|edge 0->2 Solid NoEnd/NoEnd ""
    ),
  )
}

///|
test "an event line without a period is rejected" {
  inspect(
    summary(@trees.parse_timeline, "timeline\n  title T\n  : lonely event"),
    content=(
      #|error: Line 3: An event line that starts with `:` needs a period on a line above it.
    ),
  )
}

///|
test "the sample timeline parses and lays out without a crash" {
  // Same text as `samples/timeline.mmd`.
  let source =
    #|timeline
    #|    title History of the Web
    #|    section Foundations
    #|        1989 : Tim Berners-Lee proposes the Web
    #|        1991 : First website goes online
    #|        1993 : Mosaic browser
    #|             : HTML 1.0 draft
    #|    section Growth
    #|        1995 : JavaScript : Internet Explorer
    #|        1998 : Google founded
    #|        2004 : Facebook : Gmail
    #|    section Modern
    #|        2008 : Chrome : HTML5 draft
    #|        2015 : WebAssembly announced
    #|        2017 : WebAssembly in all browsers
  inspect(
    laid_out(@trees.parse_timeline, source),
    content=(
      #|22 nodes, 8 links, 3 subgraphs
    ),
  )
}
