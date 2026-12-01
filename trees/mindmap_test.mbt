///|
test "indentation selects the parent of a mindmap node" {
  // `Announce` is indented less than `Deploy` but more than `Ship`,
  // so both are children of `Ship`.
  let source =
    #|mindmap
    #|  root((Plan))
    #|    Build
    #|      Compile
    #|      Test
    #|    Ship
    #|        Deploy
    #|      Announce
  inspect(
    summary(@trees.parse_mindmap, source),
    content=(
      #|mindmap LeftRight ""
      #|node node0 Circle "Plan" in -1 auto thick 34
      #|node node1 Rounded "Build" in -1 auto tone 0 thick 21
      #|node node2 Rounded "Compile" in -1 auto tone 0
      #|node node3 Rounded "Test" in -1 auto tone 0
      #|node node4 Rounded "Ship" in -1 auto tone 1 thick 21
      #|node node5 Rounded "Deploy" in -1 auto tone 1
      #|node node6 Rounded "Announce" in -1 auto tone 1
      #|edge 0->1 Solid NoEnd/NoEnd "" tone 0
      #|edge 1->2 Solid NoEnd/NoEnd "" tone 0
      #|edge 1->3 Solid NoEnd/NoEnd "" tone 0
      #|edge 0->4 Solid NoEnd/NoEnd "" tone 1
      #|edge 4->5 Solid NoEnd/NoEnd "" tone 1
      #|edge 4->6 Solid NoEnd/NoEnd "" tone 1
    ),
  )
}

///|
test "each mindmap bracket pair selects its node shape" {
  let source =
    #|mindmap
    #|  Root text
    #|    a[Square]
    #|    b(Rounded)
    #|    c((Circle))
    #|    d))Bang((
    #|    e)Cloud(
    #|    f{{Hexagon}}
    #|    "Quoted <br/> text"
  inspect(
    summary(@trees.parse_mindmap, source),
    content=(
      #|mindmap LeftRight ""
      #|node node0 Circle "Root text" in -1 auto thick 34
      #|node node1 Rect "Square" in -1 auto tone 0 thick 21
      #|node node2 Rounded "Rounded" in -1 auto tone 1 thick 21
      #|node node3 Circle "Circle" in -1 auto tone 2 thick 21
      #|node node4 Diamond "Bang" in -1 auto tone 3 thick 21
      #|node node5 Stadium "Cloud" in -1 auto tone 4 thick 21
      #|node node6 Hexagon "Hexagon" in -1 auto tone 5 thick 21
      #|node node7 Rounded "Quoted\ntext" in -1 auto tone 6 thick 21
      #|edge 0->1 Solid NoEnd/NoEnd "" tone 0
      #|edge 0->2 Solid NoEnd/NoEnd "" tone 1
      #|edge 0->3 Solid NoEnd/NoEnd "" tone 2
      #|edge 0->4 Solid NoEnd/NoEnd "" tone 3
      #|edge 0->5 Solid NoEnd/NoEnd "" tone 4
      #|edge 0->6 Solid NoEnd/NoEnd "" tone 5
      #|edge 0->7 Solid NoEnd/NoEnd "" tone 6
    ),
  )
}

///|
test "icon and class lines add no mindmap node" {
  let source =
    #|---
    #|title: Tools
    #|---
    #|mindmap
    #|  root
    #|    Pen
    #|    ::icon(fa fa-pen)
    #|    :::urgent large
    #|    Paper
  inspect(
    summary(@trees.parse_mindmap, source),
    content=(
      #|mindmap LeftRight "Tools"
      #|node node0 Circle "root" in -1 auto thick 34
      #|node node1 Rounded "Pen" in -1 auto tone 0 thick 21
      #|node node2 Rounded "Paper" in -1 auto tone 1 thick 21
      #|edge 0->1 Solid NoEnd/NoEnd "" tone 0
      #|edge 0->2 Solid NoEnd/NoEnd "" tone 1
    ),
  )
}

///|
test "each branch below the root has its own color and thinner nodes" {
  let source =
    #|mindmap
    #|  root
    #|    One
    #|      One A
    #|        One B
    #|    Two
    #|      Two A
  inspect(
    summary(@trees.parse_mindmap, source),
    content=(
      #|mindmap LeftRight ""
      #|node node0 Circle "root" in -1 auto thick 34
      #|node node1 Rounded "One" in -1 auto tone 0 thick 21
      #|node node2 Rounded "One A" in -1 auto tone 0
      #|node node3 Rounded "One B" in -1 auto tone 0
      #|node node4 Rounded "Two" in -1 auto tone 1 thick 21
      #|node node5 Rounded "Two A" in -1 auto tone 1
      #|edge 0->1 Solid NoEnd/NoEnd "" tone 0
      #|edge 1->2 Solid NoEnd/NoEnd "" tone 0
      #|edge 2->3 Solid NoEnd/NoEnd "" tone 0
      #|edge 0->4 Solid NoEnd/NoEnd "" tone 1
      #|edge 4->5 Solid NoEnd/NoEnd "" tone 1
    ),
  )
}

///|
test "a markdown string that spans several lines is one mindmap node" {
  let source =
    #|mindmap
    #|    id1["`**Root** with
    #|a second line
    #|Unicode works too: 🤓`"]
    #|      id2["`The dog in **the** hog... a *very long text* that wraps`"]
    #|      id3[Regular labels still works]
  inspect(
    summary(@trees.parse_mindmap, source),
    content=(
      #|mindmap LeftRight ""
      #|node node0 Rect "Root with\na second line\nUnicode works too: 🤓" in -1 auto thick 34
      #|node node1 Rect "The dog in the hog... a *very long text* that wraps" in -1 auto tone 0 thick 21
      #|node node2 Rect "Regular labels still works" in -1 auto tone 1 thick 21
      #|edge 0->1 Solid NoEnd/NoEnd "" tone 0
      #|edge 0->2 Solid NoEnd/NoEnd "" tone 1
    ),
  )
}

///|
test "a second mindmap root is rejected" {
  inspect(
    summary(@trees.parse_mindmap, "mindmap\n  first\n    child\n  second"),
    content=(
      #|error: Line 4: A mindmap has one root. Indent `second` more than the first node.
    ),
  )
  inspect(
    summary(@trees.parse_mindmap, "mindmap\n    first\n  second"),
    content=(
      #|error: Line 3: A mindmap has one root. Indent `second` more than the first node.
    ),
  )
}

///|
test "the sample mindmap parses and lays out without a crash" {
  // Same text as `samples/mindmap.mmd`.
  let source =
    #|mindmap
    #|  root((Product launch))
    #|    Research
    #|      User interviews
    #|      Competitor review
    #|      Market size
    #|    Design
    #|      [Wireframes]
    #|      (Visual language)
    #|      {{Prototype}}
    #|    Engineering
    #|      Backend
    #|        API
    #|        Database
    #|      Frontend
    #|      ))Performance((
    #|    Marketing
    #|      )Campaign(
    #|      Press kit
    #|      Launch event
  inspect(
    laid_out(@trees.parse_mindmap, source),
    content=(
      #|19 nodes, 18 links, 0 subgraphs
    ),
  )
}
