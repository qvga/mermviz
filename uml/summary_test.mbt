///|
/// Parser of one diagram type.
type Parse = (@mermaid.Source) -> @mermaid.Diagram raise @mermaid.ParseError

///|
fn place_text(place : @mermaid.Place) -> String {
  match place {
    Auto => ""
    Cell(col~, row~, layer~) =>
      if layer == 0 {
        " at \{col},\{row}"
      } else {
        " at \{col},\{row} layer \{layer}"
      }
    At(x~, y~, ..) => " at (\{x}, \{y})"
  }
}

///|
/// One line per node, link and subgraph, so snapshots stay easy to review.
/// Links name their nodes by id. A parse error gives one `error:` line.
fn summary(parse : Parse, source : String) -> String {
  let diagram = parse(@mermaid.Source::read(source)) catch {
    error => return "error: " + error.message()
  }
  let lines = [
    "\{diagram.kind} \{Repr(diagram.direction)} \{Repr(diagram.title)}",
  ]
  let nodes = diagram.nodes
  for node in nodes {
    let tone = if node.tone < 0 { "" } else { " tone \{node.tone}" }
    lines.push(
      "node \{node.id} \{Repr(node.shape)} \{Repr(node.label)} in \{node.subgraph}\{place_text(node.place)}\{tone}",
    )
  }
  for edge in diagram.edges {
    lines.push(
      "edge \{nodes[edge.from].id} -> \{nodes[edge.to].id} \{Repr(edge.line)} \{Repr(edge.start)}/\{Repr(edge.end)} \{Repr(edge.label)}",
    )
  }
  for index, subgraph in diagram.subgraphs {
    lines.push(
      "subgraph \{index} \{subgraph.id} \{Repr(subgraph.title)} parent \{subgraph.parent}",
    )
  }
  lines.join("\n")
}

///|
/// Number of nodes, links and subgraphs, for sources where only "it parses"
/// matters.
fn counts(parse : Parse, source : String) -> String {
  let diagram = parse(@mermaid.Source::read(source)) catch {
    error => return "error: " + error.message()
  }
  "\{diagram.nodes.length()} nodes, \{diagram.edges.length()} links, \{diagram.subgraphs.length()} subgraphs"
}

///|
/// Lay out the parsed diagram and describe the result in one line.
fn layout_summary(parse : Parse, source : String) -> String raise {
  let layout = @layout.Layout::compute(parse(@mermaid.Source::read(source)), measure=(
    text,
    size,
  ) => @mermaid.estimate_text_width(text, size))
  let frames = layout.clusters.filter(cluster => cluster is Some(_)).length()
  "\{layout.width.round().to_int()} x \{layout.height.round().to_int()}, \{layout.flat.length()} nodes, \{frames} frames"
}
