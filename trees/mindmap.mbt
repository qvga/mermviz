///|
/// Node on the path from the root to the line that is being read.
priv struct MindmapLevel {
  indent : Int32
  node : Int32
  tone : Int32
}

///|
/// Parse a `mindmap`. The indentation of each line selects its parent: a
/// line is a child of the nearest line above it that is indented less.
/// Node forms: `id[Square]`, `id(Rounded)`, `id((Circle))`, `id))Bang((`,
/// `id)Cloud(`, `id{{Hexagon}}` and plain text. Lines with `::icon(...)` and
/// `:::class` are skipped. A markdown string (``"`text`"``) may span several
/// lines.
///
/// Every branch that starts at the root gets its own color, and nodes get
/// thinner with their distance from the root.
pub fn parse_mindmap(
  source : @mermaid.Source,
) -> @mermaid.Diagram raise @mermaid.ParseError {
  let diagram = @mermaid.Diagram("mindmap")
  diagram.title = source.title
  diagram.direction = LeftRight
  let path : Array[MindmapLevel] = []
  let mut branches = 0
  for line in join_markdown_strings(statement_lines(source)) {
    if line.text.has_prefix("::") {
      continue
    }
    while path.last() is Some(level) && level.indent >= line.indent {
      path.pop() |> ignore
    }
    let is_root = diagram.nodes.is_empty()
    if path.is_empty() && !is_root {
      line.error(
        "A mindmap has one root. Indent `\{line.text}` more than the first node.",
      )
    }
    let tone = match path {
      [] => -1
      [_] => {
        branches += 1
        branches - 1
      }
      [.., parent] => parent.tone
    }
    let (label, shape) = mindmap_node(line.text, is_root)
    let node = diagram.add_node(
      "node\{diagram.nodes.length()}",
      label~,
      shape~,
      tone~,
      thickness=mindmap_thickness(path.length()),
    )
    if path.last() is Some(parent) {
      diagram.add_edge(parent.node, node, end=NoEnd, tone~)
    }
    path.push({ indent: line.indent, node, tone, })
  }
  diagram
}

///|
/// Extrusion depth for a node `depth` levels below the root.
fn mindmap_thickness(depth : Int32) -> Double {
  match depth {
    0 => 34.0
    1 => 21.0
    _ => 0.0
  }
}

///|
/// Label and shape of one mindmap line. Plain text is a circle for the root
/// and a rounded box for every other node.
fn mindmap_node(text : String, is_root : Bool) -> (String, @mermaid.Shape) {
  if inverted_shape(text) is Some(node) {
    return node
  }
  match @mermaid.parse_shaped(text) {
    Some((_, label, shape)) => (label, shape)
    None => (@mermaid.clean_label(text), if is_root { Circle } else { Rounded })
  }
}

///|
/// Read the two mindmap shapes whose brackets point outward: `id))Bang((`
/// (drawn as a diamond) and `id)Cloud(` (drawn as a stadium).
fn inverted_shape(text : String) -> (String, @mermaid.Shape)? {
  guard text.find(")") is Some(open) else { return None }
  guard !text[:open].contains_any(chars="([{") else { return None }
  let body = text[open:]
  if body.strip_prefix("))") is Some(rest) &&
    rest.strip_suffix("((") is Some(label) {
    Some((@mermaid.clean_label(label.to_owned()), Diamond))
  } else if body.strip_prefix(")") is Some(rest) &&
    rest.strip_suffix("(") is Some(label) {
    Some((@mermaid.clean_label(label.to_owned()), Stadium))
  } else {
    None
  }
}

///|
/// Join the lines of a markdown string such as ``id["`first line`` ...
/// `` last line`"]`` into the line where the string starts. A string is open
/// while the text has an odd number of backticks.
fn join_markdown_strings(lines : Array[@mermaid.Line]) -> Array[@mermaid.Line] {
  let joined : Array[@mermaid.Line] = []
  let mut open = false
  for line in lines {
    let line = match joined.last() {
      Some(start) if open => {
        joined.pop() |> ignore
        { ..start, text: "\{start.text}\n\{line.text}", }
      }
      _ => line
    }
    open = line.text.iter().filter(c => c == '`').count() % 2 == 1
    joined.push(line)
  }
  joined
}
