///|
/// One line per node, link and subgraph, so snapshots stay easy to review.
fn summary(source : String) -> String {
  let diagram = @mermaid.parse_flowchart(@mermaid.Source::read(source)) catch {
    error => return "error: " + error.message()
  }
  let lines = ["direction \{Repr(diagram.direction)}"]
  for node in diagram.nodes {
    let style = [node.style.fill, node.style.stroke, node.style.color]
      .map(color => color.unwrap_or("-"))
      .join(" ")
    lines.push(
      "node \{node.id} \{Repr(node.shape)} \{Repr(node.label)} in \{node.subgraph} [\{style}]",
    )
  }
  for edge in diagram.edges {
    lines.push(
      "edge \{edge.from}->\{edge.to} \{Repr(edge.line)} \{Repr(edge.start)}/\{Repr(edge.end)} len \{edge.min_len} \{Repr(edge.label)}",
    )
  }
  for subgraph in diagram.subgraphs {
    lines.push(
      "subgraph \{subgraph.id} \{Repr(subgraph.title)} parent \{subgraph.parent}",
    )
  }
  lines.join("\n")
}

///|
test "each bracket pair selects its node shape" {
  let source =
    #|flowchart LR
    #|  a[Rect] --> b(Rounded) --> c([Stadium]) --> d[[Subroutine]]
    #|  e[(Cylinder)] --> f((Circle)) --> g(((Double))) --> h{Diamond}
    #|  i{{Hexagon}} --> j[/Parallelogram/] --> k[\Alt\] --> l[/Trapezoid\]
    #|  m[\TrapezoidAlt/] --> n>Asymmetric]
  inspect(
    summary(source),
    content=(
      #|direction LeftRight
      #|node a Rect "Rect" in -1 [- - -]
      #|node b Rounded "Rounded" in -1 [- - -]
      #|node c Stadium "Stadium" in -1 [- - -]
      #|node d Subroutine "Subroutine" in -1 [- - -]
      #|node e Cylinder "Cylinder" in -1 [- - -]
      #|node f Circle "Circle" in -1 [- - -]
      #|node g DoubleCircle "Double" in -1 [- - -]
      #|node h Diamond "Diamond" in -1 [- - -]
      #|node i Hexagon "Hexagon" in -1 [- - -]
      #|node j Parallelogram "Parallelogram" in -1 [- - -]
      #|node k ParallelogramAlt "Alt" in -1 [- - -]
      #|node l Trapezoid "Trapezoid" in -1 [- - -]
      #|node m TrapezoidAlt "TrapezoidAlt" in -1 [- - -]
      #|node n Asymmetric "Asymmetric" in -1 [- - -]
      #|edge 0->1 Solid NoEnd/Arrow len 1 ""
      #|edge 1->2 Solid NoEnd/Arrow len 1 ""
      #|edge 2->3 Solid NoEnd/Arrow len 1 ""
      #|edge 4->5 Solid NoEnd/Arrow len 1 ""
      #|edge 5->6 Solid NoEnd/Arrow len 1 ""
      #|edge 6->7 Solid NoEnd/Arrow len 1 ""
      #|edge 8->9 Solid NoEnd/Arrow len 1 ""
      #|edge 9->10 Solid NoEnd/Arrow len 1 ""
      #|edge 10->11 Solid NoEnd/Arrow len 1 ""
      #|edge 12->13 Solid NoEnd/Arrow len 1 ""
    ),
  )
}

///|
test "each link operator sets line style, end markers and length" {
  let source =
    #|graph TD
    #|  A --> B
    #|  A --- B
    #|  A -.-> B
    #|  A ==> B
    #|  A ~~~ B
    #|  A <--> B
    #|  A --o B
    #|  A x--x B
    #|  A ----> B
    #|  A -..-> B
    #|  A ====> B
  inspect(
    summary(source),
    content=(
      #|direction TopDown
      #|node A Rect "A" in -1 [- - -]
      #|node B Rect "B" in -1 [- - -]
      #|edge 0->1 Solid NoEnd/Arrow len 1 ""
      #|edge 0->1 Solid NoEnd/NoEnd len 1 ""
      #|edge 0->1 Dotted NoEnd/Arrow len 1 ""
      #|edge 0->1 Thick NoEnd/Arrow len 1 ""
      #|edge 0->1 Invisible NoEnd/NoEnd len 1 ""
      #|edge 0->1 Solid Arrow/Arrow len 1 ""
      #|edge 0->1 Solid NoEnd/CircleEnd len 1 ""
      #|edge 0->1 Solid Cross/Cross len 1 ""
      #|edge 0->1 Solid NoEnd/Arrow len 3 ""
      #|edge 0->1 Dotted NoEnd/Arrow len 2 ""
      #|edge 0->1 Thick NoEnd/Arrow len 3 ""
    ),
  )
}

///|
test "link text is read from bars and from inline text" {
  let source =
    #|graph TD
    #|  A -->|yes| B
    #|  A -- no --> C
    #|  A -. maybe .-> D
    #|  A == "always" ==> E
    #|  A ---|open| F
  inspect(
    summary(source),
    content=(
      #|direction TopDown
      #|node A Rect "A" in -1 [- - -]
      #|node B Rect "B" in -1 [- - -]
      #|node C Rect "C" in -1 [- - -]
      #|node D Rect "D" in -1 [- - -]
      #|node E Rect "E" in -1 [- - -]
      #|node F Rect "F" in -1 [- - -]
      #|edge 0->1 Solid NoEnd/Arrow len 1 "yes"
      #|edge 0->2 Solid NoEnd/Arrow len 1 "no"
      #|edge 0->3 Dotted NoEnd/Arrow len 1 "maybe"
      #|edge 0->4 Thick NoEnd/Arrow len 1 "always"
      #|edge 0->5 Solid NoEnd/NoEnd len 1 "open"
    ),
  )
}

///|
test "chains and ampersand groups create every combination of links" {
  inspect(
    summary("graph TD; A & B --> C --> D & E"),
    content=(
      #|direction TopDown
      #|node A Rect "A" in -1 [- - -]
      #|node B Rect "B" in -1 [- - -]
      #|node C Rect "C" in -1 [- - -]
      #|node D Rect "D" in -1 [- - -]
      #|node E Rect "E" in -1 [- - -]
      #|edge 0->2 Solid NoEnd/Arrow len 1 ""
      #|edge 1->2 Solid NoEnd/Arrow len 1 ""
      #|edge 2->3 Solid NoEnd/Arrow len 1 ""
      #|edge 2->4 Solid NoEnd/Arrow len 1 ""
    ),
  )
}

///|
test "labels drop quotes and tags and decode line breaks and entities" {
  let source =
    #|graph TD
    #|  A["Line one<br/>line (two)"] --> B["`**bold** text`"]
    #|  C["<b>x</b> #lt; y #35;1"] --> node-1[Dash id]
  inspect(
    summary(source),
    content=(
      #|direction TopDown
      #|node A Rect "Line one\nline (two)" in -1 [- - -]
      #|node B Rect "bold text" in -1 [- - -]
      #|node C Rect "x < y #1" in -1 [- - -]
      #|node node-1 Rect "Dash id" in -1 [- - -]
      #|edge 0->1 Solid NoEnd/Arrow len 1 ""
      #|edge 2->3 Solid NoEnd/Arrow len 1 ""
    ),
  )
}

///|
test "nodes join the first subgraph that mentions them" {
  let source =
    #|flowchart TB
    #|  out --> a
    #|  subgraph one [First group]
    #|    a --> b
    #|    subgraph inner
    #|      c
    #|    end
    #|  end
    #|  subgraph "Second group"
    #|    out
    #|    b --> d
    #|  end
  inspect(
    summary(source),
    content=(
      #|direction TopDown
      #|node out Rect "out" in 2 [- - -]
      #|node a Rect "a" in 0 [- - -]
      #|node b Rect "b" in 0 [- - -]
      #|node c Rect "c" in 1 [- - -]
      #|node d Rect "d" in 2 [- - -]
      #|edge 0->1 Solid NoEnd/Arrow len 1 ""
      #|edge 1->2 Solid NoEnd/Arrow len 1 ""
      #|edge 2->4 Solid NoEnd/Arrow len 1 ""
      #|subgraph one "First group" parent -1
      #|subgraph inner "inner" parent 0
      #|subgraph "Second group" "Second group" parent -1
    ),
  )
}

///|
test "style, classDef and class statements set node colors" {
  let source =
    #|graph TD
    #|  classDef default stroke:#111
    #|  classDef warm fill:#fa0,color:rgb(1, 2, 3)
    #|  A:::warm --> B --> C
    #|  class B,C warm
    #|  style C fill:#00f,stroke-width:4px
    #|  linkStyle 0 stroke:red
  inspect(
    summary(source),
    content=(
      #|direction TopDown
      #|node A Rect "A" in -1 [#fa0 #111 rgb(1, 2, 3)]
      #|node B Rect "B" in -1 [#fa0 #111 rgb(1, 2, 3)]
      #|node C Rect "C" in -1 [#00f #111 rgb(1, 2, 3)]
      #|edge 0->1 Solid NoEnd/Arrow len 1 ""
      #|edge 1->2 Solid NoEnd/Arrow len 1 ""
    ),
  )
}

///|
test "front matter, comments and directives are skipped" {
  let source =
    #|---
    #|title: Demo
    #|---
    #|%%{init: {"theme": "dark"}}%%
    #|graph RL
    #|  %% a comment
    #|  A --> B
  inspect(
    summary(source),
    content=(
      #|direction RightLeft
      #|node A Rect "A" in -1 [- - -]
      #|node B Rect "B" in -1 [- - -]
      #|edge 0->1 Solid NoEnd/Arrow len 1 ""
    ),
  )
}

///|
test "invalid input reports the line and the reason" {
  inspect(
    summary("sequenceDiagram\n  A->>B: hi"),
    content=(
      #|error: Line 2: Expected a link such as `-->` but found `>>B: hi`.
    ),
  )
  inspect(
    summary("graph TD\n  A[open --> B"),
    content=(
      #|error: Line 2: Unclosed `[` in node `A`.
    ),
  )
  inspect(
    summary("graph TD\n  A -->"),
    content=(
      #|error: Line 2: Expected a node id but found the end of the line.
    ),
  )
  inspect(
    summary("graph TD\n  A -- text"),
    content=(
      #|error: Line 2: Unclosed link text: expected `-->` after the text.
    ),
  )
  inspect(
    summary("graph TD\n  end"),
    content=(
      #|error: Line 2: `end` without a matching `subgraph`.
    ),
  )
  inspect(
    summary("\n\n"),
    content=(
      #|error: No diagram found. Start with a diagram type such as `flowchart TD`, `sequenceDiagram` or `pie`.
    ),
  )
}

///|
test "mermaid source is taken from the first fenced block" {
  let markdown =
    #|# Notes
    #|```js
    #|ignored()
    #|```
    #|``` mermaid
    #|graph TD
    #|  A --> B
    #|```
    #|```mermaid
    #|graph LR
    #|```
  inspect(
    @mermaid.extract_mermaid(markdown),
    content=(
      #|graph TD
      #|  A --> B
    ),
  )
  // Text without a mermaid fence is used unchanged.
  inspect(
    @mermaid.extract_mermaid("graph TD\n  A"),
    content=(
      #|graph TD
      #|  A
    ),
  )
}

///|
test "parse_int parses decimal and hexadecimal integers and rejects invalid input" {
  debug_inspect(@mermaid.parse_int("0"), content="Some(0)")
  debug_inspect(@mermaid.parse_int("42"), content="Some(42)")
  debug_inspect(@mermaid.parse_int("-17"), content="Some(-17)")
  debug_inspect(@mermaid.parse_int("+9"), content="Some(9)")
  debug_inspect(@mermaid.parse_int("ff0a", radix=16), content="Some(65290)")
  debug_inspect(@mermaid.parse_int("FFF", radix=16), content="Some(4095)")
  debug_inspect(@mermaid.parse_int(""), content="None")
  debug_inspect(@mermaid.parse_int("-"), content="None")
  debug_inspect(@mermaid.parse_int("12a"), content="None")
  debug_inspect(@mermaid.parse_int("9999999999"), content="None")
}

///|
test "parse_double parses finite decimals and scientific notation and rejects invalid input" {
  debug_inspect(@mermaid.parse_double("0"), content="Some(0)")
  debug_inspect(@mermaid.parse_double("-3.5"), content="Some(-3.5)")
  debug_inspect(@mermaid.parse_double("+0.25"), content="Some(0.25)")
  debug_inspect(@mermaid.parse_double(".5"), content="Some(0.5)")
  debug_inspect(@mermaid.parse_double("1.5e2"), content="Some(150)")
  debug_inspect(@mermaid.parse_double("25E-2"), content="Some(0.25)")
  debug_inspect(@mermaid.parse_double(""), content="None")
  debug_inspect(@mermaid.parse_double("."), content="None")
  debug_inspect(@mermaid.parse_double("1e"), content="None")
  debug_inspect(@mermaid.parse_double("12px"), content="None")
  debug_inspect(@mermaid.parse_double("NaN"), content="None")
  debug_inspect(@mermaid.parse_double("Infinity"), content="None")
}

///|
test "format_number rounds to the requested decimals without trailing zeros" {
  inspect(@mermaid.format_number(0.0), content="0")
  inspect(@mermaid.format_number(-0.0), content="0")
  inspect(@mermaid.format_number(42.0), content="42")
  inspect(@mermaid.format_number(-3.5), content="-3.5")
  inspect(@mermaid.format_number(12.500001, decimals=2), content="12.5")
  inspect(@mermaid.format_number(0.000125), content="0.000125")
  inspect(@mermaid.format_number(1.9999999), content="2")
}
