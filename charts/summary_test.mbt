///|
/// Parse `text` with the chart parser that its first word selects.
fn parse(text : String) -> @mermaid.Diagram raise @mermaid.ParseError {
  let source = @mermaid.Source::read(text)
  match source.keyword {
    "pie" => @charts.parse_pie(source)
    "xychart-beta" => @charts.parse_xychart(source)
    "quadrantChart" => @charts.parse_quadrant(source)
    "gantt" => @charts.parse_gantt(source)
    "radar-beta" => @charts.parse_radar(source)
    "packet-beta" => @charts.parse_packet(source)
    "treemap-beta" => @charts.parse_treemap(source)
    other => source.header.error("No chart parser for `\{other}`.")
  }
}

///|
fn rounded(value : Double) -> Int32 {
  value.round().to_int()
}

///|
/// One line per node and link with rounded coordinates, so snapshots stay
/// easy to review. A node line reads: shape, label, center (x, y, z), then
/// size, thickness and tone for boxes. With `lines=false`, the invisible
/// anchor points and the links between them are left out.
fn summary(text : String, lines~ : Bool = true) -> String {
  let diagram = parse(text) catch {
    error => return "error: " + error.message()
  }
  let out = ["title \{Repr(diagram.title)}"]
  for index, node in diagram.nodes {
    guard node.place is At(x~, y~, z~, w~, h~) else {
      out.push("\{index} is not placed")
      continue
    }
    let at = "(\{rounded(x)}, \{rounded(y)}, \{rounded(z)})"
    match node.shape {
      Hidden => if lines { out.push("\{index} Hidden at \{at}") }
      Text => out.push("\{index} Text \{Repr(node.label)} at \{at}")
      shape =>
        out.push(
          "\{index} \{shape_name(shape)} \{Repr(node.label)} at \{at} size \{rounded(w)} x \{rounded(h)} thick \{rounded(node.thickness)} tone \{node.tone}",
        )
    }
  }
  if lines {
    for edge in diagram.edges {
      out.push(
        "link \{edge.from}-\{edge.to} \{Repr(edge.line)} \{Repr(edge.end)} tone \{edge.tone}",
      )
    }
  }
  out.join("\n")
}

///|
/// Shape name; the angles of a wedge are shown in whole degrees.
fn shape_name(shape : @mermaid.Shape) -> String {
  match shape {
    Wedge(from, to) => {
      let degrees = (angle : Double) => rounded(angle * 180.0 / @math.PI)
      "Wedge(\{degrees(from)}..\{degrees(to)})"
    }
    other => "\{Repr(other)}"
  }
}

///|
/// Size of the laid out scene, to prove that the layout accepts it.
fn laid_out(text : String) -> String raise {
  let layout = @layout.Layout::compute(parse(text), measure=(text, size) => {
    @mermaid.estimate_text_width(text, size)
  })
  "\{layout.flat.length()} nodes, \{rounded(layout.width)} x \{rounded(layout.height)}"
}
