///|
/// Width of descriptions and relation labels, in characters, before they wrap.
const C4_WRAP : Int32 = 30

///|
/// A statement of the form `Name(argument, "argument", ...)`, optionally
/// followed by `{`.
priv struct C4Call {
  name : String
  /// Positional arguments without quotes. `$name="value"` arguments are
  /// not included.
  arguments : Array[String]
  opens : Bool
}

///|
/// A `Rel` statement. The aliases are resolved when the whole source is
/// read, because a relation can name an element that is declared later.
priv struct C4Relation {
  from : String
  to : String
  label : String
  both_ways : Bool
}

///|
priv struct C4Parser {
  diagram : @mermaid.Diagram
  nodes : Map[String, Int32]
  boundaries : Map[String, Int32]
  /// Subgraphs of the open boundaries, innermost last.
  open : Array[Int32]
  relations : Array[C4Relation]
}

///|
/// Parse a C4 diagram: `C4Context`, `C4Container`, `C4Component`,
/// `C4Dynamic` or `C4Deployment`.
///
/// Supported: `Person*`, `System*`, `Container*`, `Component*` and
/// `Deployment_Node` / `Node*` elements, `*_Boundary`, `Boundary` and
/// deployment nodes with a `{ ... }` body, `Rel*`, `BiRel*` and `RelIndex`,
/// and `title`. Other statements such as `UpdateRelStyle(...)` do not change
/// the scene.
pub fn parse_c4(
  source : @mermaid.Source,
) -> @mermaid.Diagram raise @mermaid.ParseError {
  let parser = C4Parser::{
    diagram: @mermaid.Diagram("c4"),
    nodes: Map([]),
    boundaries: Map([]),
    open: [],
    relations: [],
  }
  parser.diagram.title = source.title
  for line in body_lines(source) {
    parser.statement(line)
  }
  if !parser.open.is_empty() {
    last_line(source).error("Missing `}` to close a boundary.")
  }
  for relation in parser.relations {
    parser.diagram.add_edge(
      parser.endpoint(relation.from),
      parser.endpoint(relation.to),
      label=relation.label,
      start=if relation.both_ways { Arrow } else { NoEnd },
    )
  }
  parser.diagram
}

///|
/// Split the text between the parentheses of a statement at commas that are
/// outside quotes and nested parentheses. Quotes are removed and
/// `$name="value"` arguments are dropped.
fn c4_arguments(text : String) -> Array[String] {
  let parts : Array[String] = []
  let current : Array[Char] = []
  let mut quoted = false
  let mut depth = 0
  for c in text {
    if c == '"' {
      quoted = !quoted
    } else if !quoted {
      match c {
        '(' => depth += 1
        ')' => depth -= 1
        ',' if depth == 0 => {
          parts.push(String::from_array(current))
          current.clear()
          continue
        }
        _ => ()
      }
    }
    current.push(c)
  }
  parts.push(String::from_array(current))
  parts
  .map(part => trimmed(part))
  .filter(part => !part.has_prefix("$"))
  .map(@mermaid.clean_label)
}

///|
/// Parse `Name(arguments)` or `Name(arguments) {`.
fn parse_c4_call(line : @mermaid.Line) -> C4Call raise @mermaid.ParseError {
  let text = line.text
  guard text.find("(") is Some(open) &&
    trimmed(text[:open]) != "" &&
    trimmed(text[:open]).iter().all(is_name_char) else {
    line.error(
      "Expected a C4 statement such as `Person(alias, \"Label\")` but found `\{text}`.",
    )
  }
  guard text.rev_find(")") is Some(close) && close > open else {
    line.error("Missing `)` at the end of the statement.")
  }
  let tail = trimmed(text[close + 1:])
  if tail != "" && tail != "{" {
    line.error("Unexpected text `\{tail}` after `)`.")
  }
  {
    name: trimmed(text[:open]),
    arguments: c4_arguments(text[open + 1:close].to_owned()),
    opens: tail == "{",
  }
}

///|
/// Positional argument `index`, or an empty string when it is missing.
fn C4Call::argument(self : C4Call, index : Int32) -> String {
  self.arguments.get(index).unwrap_or("")
}

///|
/// Element family of a statement name: `SystemDb_Ext` is a `system`,
/// `Deployment_Node` and `Node_L` are a `node`. Returns `None` for names
/// that do not declare an element.
fn element_family(name : String) -> String? {
  let families = [
    ("Person", "person"),
    ("System", "system"),
    ("Container", "container"),
    ("Component", "component"),
    ("Deployment_Node", "node"),
    ("Node", "node"),
  ]
  families
  .iter()
  .find_first(family => name.has_prefix(family.0))
  .map(family => family.1)
}

///|
/// Subgraph of the innermost open boundary, or -1.
fn C4Parser::scope(self : C4Parser) -> Int32 {
  self.open.last().unwrap_or(-1)
}

///|
/// Dispatch one line: `}`, `{`, `title`, a boundary, a relation or an
/// element. Statements with an unknown name are skipped.
fn C4Parser::statement(
  self : C4Parser,
  line : @mermaid.Line,
) -> Unit raise @mermaid.ParseError {
  if line.text == "}" {
    if self.open.pop() is None {
      line.error("`}` without a matching boundary.")
    }
    return
  }
  // The brace of a boundary may stand on its own line.
  if line.text == "{" {
    return
  }
  let (keyword, rest) = split_word(line.text)
  if keyword == "title" {
    self.diagram.title = @mermaid.clean_label(rest)
    return
  }
  let call = parse_c4_call(line)
  let family = element_family(call.name)
  if call.name.contains("Boundary") || (call.opens && family == Some("node")) {
    self.open_boundary(line, call)
  } else if call.name.has_prefix("Rel") || call.name.has_prefix("BiRel") {
    self.add_relation(line, call)
  } else if family is Some(family) {
    self.add_element(line, call, family)
  } else if call.opens {
    // Unknown statement with a body: keep the braces balanced.
    self.open.push(self.scope())
  }
}

///|
/// Handle `Boundary(alias, "Label", "type")`, `Enterprise_Boundary`,
/// `System_Boundary`, `Container_Boundary` and a deployment node with a
/// body. The frame title is the label followed by the type in brackets.
fn C4Parser::open_boundary(
  self : C4Parser,
  line : @mermaid.Line,
  call : C4Call,
) -> Unit raise @mermaid.ParseError {
  let id = call.argument(0)
  if id == "" {
    line.error("`\{call.name}` needs an alias as its first argument.")
  }
  let kind = match call.name.strip_suffix("_Boundary") {
    Some(kind) => kind.to_owned()
    None => call.argument(2)
  }
  let label = if call.argument(1) == "" { id } else { call.argument(1) }
  let title = if kind == "" { label } else { "\{label} [\{kind}]" }
  let index = self.diagram.add_subgraph(id, title, parent=self.scope())
  self.boundaries[id] = index
  self.open.push(index)
}

///|
/// Handle an element without a body, for example
/// `Person(alias, "Label", "Description")`,
/// `ContainerDb_Ext(alias, "Label", "Technology", "Description")` or
/// `Deployment_Node(alias, "Label", "Type", "Description")`.
/// `*Db` elements are cylinders, `*Queue` elements are stadiums and
/// `*_Ext` elements use another color.
fn C4Parser::add_element(
  self : C4Parser,
  line : @mermaid.Line,
  call : C4Call,
  family : String,
) -> Unit raise @mermaid.ParseError {
  let id = call.argument(0)
  if id == "" {
    line.error("`\{call.name}` needs an alias as its first argument.")
  }
  let external = call.name.has_suffix("_Ext")
  let (technology, description) = if family == "person" || family == "system" {
    ("", call.argument(2))
  } else {
    (call.argument(2), call.argument(3))
  }
  let lines = [
    if external {
      "<<external \{family}>>"
    } else {
      "<<\{family}>>"
    },
    if call.argument(1) == "" {
      id
    } else {
      call.argument(1)
    },
  ]
  if technology != "" {
    lines.push("[\{technology}]")
  }
  if description != "" {
    lines.push(wrap_text(description, C4_WRAP))
  }
  let shape : @mermaid.Shape = if call.name.contains("Db") {
    Cylinder
  } else if call.name.contains("Queue") {
    Stadium
  } else if family == "person" {
    Rounded
  } else {
    Rect
  }
  self.nodes[id] = self.diagram.add_node(
    id,
    label=lines.join("\n"),
    shape~,
    subgraph=self.scope(),
    tone=if external { 1 } else { -1 },
  )
}

///|
/// Handle `Rel(from, to, "Label", "Technology")`, its direction variants
/// such as `Rel_D` and `Rel_Back`, `BiRel` (arrows at both ends) and
/// `RelIndex(index, from, to, "Label")`, whose index is put in front of the
/// label.
fn C4Parser::add_relation(
  self : C4Parser,
  line : @mermaid.Line,
  call : C4Call,
) -> Unit raise @mermaid.ParseError {
  let (index, arguments) = if call.name.has_prefix("RelIndex") {
    ("\{call.argument(0)}: ", call.arguments[1:])
  } else {
    ("", call.arguments[:])
  }
  guard arguments is [from, to, .. details] && from != "" && to != "" else {
    line.error(
      "`\{call.name}` needs two element aliases, for example `Rel(from, to, \"Label\")`.",
    )
  }
  let label = index + wrap_text(details.get(0).unwrap_or(""), C4_WRAP)
  let technology = details.get(1).unwrap_or("")
  self.relations.push({
    from,
    to,
    label: if technology == "" {
      label
    } else {
      "\{label}\n[\{technology}]"
    },
    both_ways: call.name.has_prefix("BiRel"),
  })
}

///|
/// Node that a relation to `id` attaches to. A boundary is a frame, not
/// a node: the relation attaches to the first element inside it. An alias
/// that was never declared gets a plain node.
fn C4Parser::endpoint(self : C4Parser, id : String) -> Int32 {
  if self.nodes.get(id) is Some(node) {
    return node
  }
  if self.boundaries.get(id) is Some(boundary) {
    for index, node in self.diagram.nodes {
      for current = node.subgraph
          current >= 0
          current = self.diagram.subgraphs[current].parent {
        if current == boundary {
          return index
        }
      }
    }
  }
  let node = self.diagram.add_node(id)
  self.nodes[id] = node
  node
}
