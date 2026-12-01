///|
/// Compact text for a node position, so snapshots stay easy to review.
fn place_text(place : @mermaid.Place) -> String {
  let whole = (value : Double) => value.round().to_int()
  match place {
    Auto => "auto"
    Cell(col~, row~, layer~) => "cell \{col},\{row},\{layer}"
    At(x~, y~, z~, w~, h~) =>
      "at \{whole(x)},\{whole(y)},\{whole(z)} \{whole(w)}x\{whole(h)}"
  }
}

///|
/// One line per node, link and subgraph of the scene that `parse` makes of
/// `source`, or the error message when the source is rejected.
fn summary(
  parse : (@mermaid.Source) -> @mermaid.Diagram raise @mermaid.ParseError,
  source : String,
) -> String {
  let diagram = parse(@mermaid.Source::read(source)) catch {
    error => return "error: " + error.message()
  }
  let lines = [
    "\{diagram.kind} \{Repr(diagram.direction)} \{Repr(diagram.title)}",
  ]
  for node in diagram.nodes {
    let tone = if node.tone >= 0 { " tone \{node.tone}" } else { "" }
    let thickness = if node.thickness > 0.0 {
      " thick \{node.thickness.round().to_int()}"
    } else {
      ""
    }
    lines.push(
      "node \{node.id} \{Repr(node.shape)} \{Repr(node.label)} in \{node.subgraph} \{place_text(node.place)}\{tone}\{thickness}",
    )
  }
  for edge in diagram.edges {
    let tone = if edge.tone >= 0 { " tone \{edge.tone}" } else { "" }
    lines.push(
      "edge \{edge.from}->\{edge.to} \{Repr(edge.line)} \{Repr(edge.start)}/\{Repr(edge.end)} \{Repr(edge.label)}\{tone}",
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
/// Parse `source`, lay the scene out and return the number of nodes, links
/// and subgraphs. Fails when the layout does not position every node.
fn laid_out(
  parse : (@mermaid.Source) -> @mermaid.Diagram raise @mermaid.ParseError,
  source : String,
) -> String raise {
  let diagram = parse(@mermaid.Source::read(source))
  let layout = @layout.Layout::compute(diagram, measure=(text, size) => {
    @mermaid.estimate_text_width(text, size)
  })
  assert_eq(layout.flat.length(), diagram.nodes.length())
  assert_eq(layout.spatial.length(), diagram.nodes.length())
  assert_true(layout.width > 0.0 && layout.height > 0.0)
  "\{diagram.nodes.length()} nodes, \{diagram.edges.length()} links, \{diagram.subgraphs.length()} subgraphs"
}
