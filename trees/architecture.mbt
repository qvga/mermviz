///|
/// `group` or `service` declaration: `id(icon)[Title] in parent`.
priv struct ArchitectureItem {
  id : String
  icon : String
  title : String
  parent : String?
}

///|
/// Edge statement such as `db:R --> L:server`, kept until all services are
/// known.
priv struct ArchitectureEdge {
  line : @mermaid.Line
  from : String
  to : String
  /// Side of each end: `L`, `R`, `T`, `B`, or `None` when it is not given.
  from_side : Char?
  to_side : Char?
  start : @mermaid.EdgeEnd
  end : @mermaid.EdgeEnd
  label : String
}

///|
/// Parse an `architecture-beta` diagram:
/// `group id(icon)[Title] in parent`, `service id(icon)[Title] in group`,
/// `junction id in group` and edges such as `a:R -- L:b`, `a:T --> B:b`,
/// `a <--> b`, `a{group}:R --> L:b{group}` and `a:R -[Label]- L:b`.
/// Icon, title and `in ...` are optional.
///
/// Groups are nested frames and services are nodes whose shape follows the
/// icon. The diagram flows left to right when most edges use the sides L and
/// R, and top to bottom when most use T and B.
pub fn parse_architecture(
  source : @mermaid.Source,
) -> @mermaid.Diagram raise @mermaid.ParseError {
  let diagram = @mermaid.Diagram("architecture")
  diagram.title = source.title
  let groups : Map[String, Int32] = Map([])
  let nodes : Map[String, Int32] = Map([])
  let edges : Array[ArchitectureEdge] = []
  let group_of = (item : ArchitectureItem, line : @mermaid.Line) => {
    match item.parent {
      None => -1
      Some(name) =>
        match groups.get(name) {
          Some(group) => group
          None =>
            line.error(
              "Unknown group `\{name}`. Define it with `group \{name}[Title]` on an earlier line.",
            )
        }
    }
  }
  for line in statement_lines(source) {
    let (keyword, rest) = split_keyword(line.text)
    match keyword {
      "title" => diagram.title = @mermaid.clean_label(rest)
      "group" => {
        let item = architecture_item(rest, line)
        groups[item.id] = diagram.add_subgraph(
          item.id,
          item.title,
          parent=group_of(item, line),
        )
      }
      "service" => {
        let item = architecture_item(rest, line)
        nodes[item.id] = diagram.add_node(
          item.id,
          label=item.title,
          shape=icon_shape(item.icon),
          subgraph=group_of(item, line),
        )
      }
      "junction" => {
        let item = architecture_item(rest, line)
        nodes[item.id] = diagram.add_node(
          item.id,
          label="",
          shape=Dot,
          subgraph=group_of(item, line),
        )
      }
      _ =>
        if line.text.contains("--") || line.text.contains("-[") {
          edges.push(architecture_edge(line))
        }
    }
  }
  diagram.direction = architecture_direction(edges)
  for edge in edges {
    let node_of = (id : String) => {
      match nodes.get(id) {
        Some(node) => node
        None =>
          edge.line.error(
            "Unknown service or junction `\{id}`. Define it with `service \{id}[Title]`.",
          )
      }
    }
    let from = node_of(edge.from)
    let to = node_of(edge.to)
    // The layout ranks nodes along the direction of their links, so a link
    // that is written against the flow is stored the other way round.
    if runs_against_flow(diagram.direction, edge.from_side, edge.to_side) {
      diagram.add_edge(
        to,
        from,
        label=edge.label,
        start=edge.end,
        end=edge.start,
      )
    } else {
      diagram.add_edge(
        from,
        to,
        label=edge.label,
        start=edge.start,
        end=edge.end,
      )
    }
  }
  diagram
}

///|
/// Read `id(icon)[Title] in parent`. Without a title the id is the title.
fn architecture_item(
  text : String,
  line : @mermaid.Line,
) -> ArchitectureItem raise @mermaid.ParseError {
  // `in` inside the title (`[Sign in page]`) does not name a parent.
  let (head, parent) = match text.rev_split_once(" in ") {
    Some((head, parent)) if !parent.contains("]") =>
      (trimmed(head), Some(trimmed(parent)))
    _ => (text, None)
  }
  let title_start = head.find("[")
  let before_title = match title_start {
    Some(open) => head[:open].to_owned()
    None => head
  }
  let (id, icon) = match before_title.split_once("(") {
    Some((id, icon)) => (trimmed(id), trimmed(icon.trim_end(chars=") \t")))
    None => (trimmed(before_title), "")
  }
  if id == "" {
    line.error("Expected an id, for example `service db(database)[Database]`.")
  }
  let title = match title_start {
    Some(open) =>
      match head.rev_find("]") {
        Some(close) if close > open =>
          @mermaid.clean_label(head[open + 1:close].to_owned())
        _ => line.error("Unclosed `[` in the title of `\{id}`.")
      }
    None => id
  }
  { id, icon, title, parent, }
}

///|
/// Node shape for an icon name such as `database`, `cloud` or `logos:aws-s3`.
fn icon_shape(icon : String) -> @mermaid.Shape {
  let has = (words : Array[String]) => words.any(word => icon.contains(word))
  if has(["database", "disk"]) {
    Cylinder
  } else if has(["cloud", "internet"]) {
    Stadium
  } else if has(["server"]) {
    Rect
  } else {
    Rounded
  }
}

///|
/// Read an edge: `from{group}:SIDE operator SIDE:to{group}`. The operator is
/// `--`, `-->`, `<--` or `<-->`, with an optional label as in `-[Label]-`.
fn architecture_edge(
  line : @mermaid.Line,
) -> ArchitectureEdge raise @mermaid.ParseError {
  let text = line.text
  let is_stroke = (c : Char) => c == '-' || c == '<' || c == '>'
  guard text.find_by(is_stroke) is Some(start) &&
    text.rev_find("-") is Some(last_dash) else {
    line.error("Expected an edge such as `db:R --> L:server`.")
  }
  let end = if text[last_dash + 1:].has_prefix(">") {
    last_dash + 2
  } else {
    last_dash + 1
  }
  let operator = text[start:end].to_owned()
  let label = match (operator.find("["), operator.rev_find("]")) {
    (Some(open), Some(close)) if close > open =>
      @mermaid.clean_label(operator[open + 1:close].to_owned())
    _ => ""
  }
  let (from, from_side) = match text[:start].split_once(":") {
    Some((id, side)) => (id, edge_side(side, line))
    None => (text[:start], None)
  }
  let (to_side, to) = match text[end:].split_once(":") {
    Some((side, id)) => (edge_side(side, line), id)
    None => (None, text[end:])
  }
  let marker = (pointed : Bool) => {
    if pointed {
      @mermaid.EdgeEnd::Arrow
    } else {
      @mermaid.EdgeEnd::NoEnd
    }
  }
  {
    line,
    from: edge_node_id(from, line),
    to: edge_node_id(to, line),
    from_side,
    to_side,
    start: marker(operator.has_prefix("<")),
    end: marker(operator.has_suffix(">")),
    label,
  }
}

///|
/// Id of an edge end without the `{group}` modifier.
fn edge_node_id(
  text : StringView,
  line : @mermaid.Line,
) -> String raise @mermaid.ParseError {
  let id = trimmed(text.to_owned().replace(old="{group}", new=""))
  if id == "" {
    line.error("Expected a service id on both sides of the edge.")
  }
  id
}

///|
/// Read the side of an edge end: `L`, `R`, `T` or `B`.
fn edge_side(
  text : StringView,
  line : @mermaid.Line,
) -> Char? raise @mermaid.ParseError {
  match trimmed(text) {
    "L" => Some('L')
    "R" => Some('R')
    "T" => Some('T')
    "B" => Some('B')
    other =>
      line.error("Expected a side `L`, `R`, `T` or `B`, but found `\{other}`.")
  }
}

///|
/// Flow direction that fits the sides used by most edge ends.
fn architecture_direction(
  edges : Array[ArchitectureEdge],
) -> @mermaid.Direction {
  let sides = edges
    .iter()
    .flat_map(edge => [edge.from_side, edge.to_side].iter())
  let (horizontal, vertical) = sides.fold(init=(0, 0), (count, side) => {
    match side {
      Some('L' | 'R') => (count.0 + 1, count.1)
      Some(_) => (count.0, count.1 + 1)
      None => count
    }
  })
  if vertical > horizontal {
    TopDown
  } else {
    LeftRight
  }
}

///|
/// True when an edge leaves its first node against the flow `direction`,
/// for example `a:L -- R:b` in a diagram that flows left to right.
fn runs_against_flow(
  direction : @mermaid.Direction,
  from_side : Char?,
  to_side : Char?,
) -> Bool {
  let (ahead, behind) = if direction is LeftRight {
    ('R', 'L')
  } else {
    ('B', 'T')
  }
  if from_side == Some(ahead) {
    false
  } else if from_side == Some(behind) {
    true
  } else {
    to_side == Some(ahead)
  }
}
