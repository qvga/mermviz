///|
/// Width of field lines, in characters, before they wrap.
const FIELD_WRAP : Int32 = 48

///|
priv struct RequirementParser {
  diagram : @mermaid.Diagram
  nodes : Map[String, Int32]
  /// Node whose `{ ... }` block is open, or -1.
  mut open : Int32
}

///|
/// Parse a `requirementDiagram`.
///
/// Supported: the requirement blocks `requirement`, `functionalRequirement`,
/// `performanceRequirement`, `interfaceRequirement`, `physicalRequirement`
/// and `designConstraint`, `element` blocks, their `key: value` fields,
/// the relations `a - satisfies -> b` and `b <- satisfies - a`, and
/// `direction`. Styling statements do not change the scene.
pub fn parse_requirement(
  source : @mermaid.Source,
) -> @mermaid.Diagram raise @mermaid.ParseError {
  let parser = RequirementParser::{
    diagram: @mermaid.Diagram("requirement"),
    nodes: Map([]),
    open: -1,
  }
  parser.diagram.title = source.title
  for line in body_lines(source) {
    parser.statement(line)
  }
  if parser.open >= 0 {
    let id = parser.diagram.nodes[parser.open].id
    last_line(source).error("Missing `}` to close `\{id}`.")
  }
  parser.diagram
}

///|
/// Text shown in `<<...>>` above the name for a block keyword, or `None`
/// when the keyword does not start a block.
fn block_stereotype(keyword : String) -> String? {
  match keyword {
    "requirement" => Some("Requirement")
    "functionalRequirement" => Some("Functional Requirement")
    "performanceRequirement" => Some("Performance Requirement")
    "interfaceRequirement" => Some("Interface Requirement")
    "physicalRequirement" => Some("Physical Requirement")
    "designConstraint" => Some("Design Constraint")
    "element" => Some("Element")
    _ => None
  }
}

///|
/// Dispatch one line: a field of the open block, `}`, the opening line of a
/// block, a keyword statement or a relation.
fn RequirementParser::statement(
  self : RequirementParser,
  line : @mermaid.Line,
) -> Unit raise @mermaid.ParseError {
  if self.open >= 0 {
    if line.text == "}" {
      self.open = -1
    } else {
      self.add_field(line)
    }
    return
  }
  let (keyword, rest) = split_word(line.text)
  match (block_stereotype(keyword), rest.strip_suffix("{")) {
    (Some(stereotype), Some(name)) => {
      let name = @mermaid.clean_label(strip_css_class(name.to_owned()))
      if name == "" {
        line.error("Expected a name after `\{keyword}`.")
      }
      let node = self.node(name)
      self.diagram.nodes[node].label = "<<\{stereotype}>>\n\{name}"
      if keyword == "element" {
        self.diagram.nodes[node].shape = Rounded
        self.diagram.nodes[node].tone = 1
      }
      self.open = node
    }
    (None, Some(_)) =>
      line.error(
        "Unknown block type `\{keyword}`. Use `requirement`, `functionalRequirement`, `performanceRequirement`, `interfaceRequirement`, `physicalRequirement`, `designConstraint` or `element`.",
      )
    _ =>
      match keyword {
        "direction" => apply_direction(self.diagram, line, rest)
        "style" | "classDef" | "class" => ()
        _ => self.relation(line)
      }
  }
}

///|
/// Node of the requirement or element `name`. A name that is used in a
/// relation before its block gets a plain node.
fn RequirementParser::node(self : RequirementParser, name : String) -> Int32 {
  match self.nodes.get(name) {
    Some(node) => node
    None => {
      let node = self.diagram.add_node(name)
      self.nodes[name] = node
      node
    }
  }
}

///|
/// Add a field line such as `id: 1`, `text: the text`, `risk: high`,
/// `verifymethod: test`, `type: simulation` or `docref: path` to the open
/// block. The first field is placed below a rule.
fn RequirementParser::add_field(
  self : RequirementParser,
  line : @mermaid.Line,
) -> Unit raise @mermaid.ParseError {
  guard split_colon(line.text) is (key, Some(value)) && key != "" else {
    line.error(
      "Expected a field such as `id: 1` or `}` but found `\{line.text}`.",
    )
  }
  let node = self.diagram.nodes[self.open]
  let rule = if node.label.contains("\n---") { "" } else { "\n---" }
  let field = wrap_text("\{key}: \{@mermaid.clean_label(value)}", FIELD_WRAP)
  node.label = "\{node.label}\{rule}\n\{field}"
}

///|
/// Handle `source - type -> destination` and
/// `destination <- type - source`. The link points from source to
/// destination and carries the relation type as its label.
fn RequirementParser::relation(
  self : RequirementParser,
  line : @mermaid.Line,
) -> Unit raise @mermaid.ParseError {
  let (from, label, to) = match split_tokens(line.text) {
    [from, "-", label, "->", to] => (from, label, to)
    [to, "<-", label, "-", from] => (from, label, to)
    // `name:::style` only assigns a style class.
    [styled] if styled.contains(":::") => return
    _ =>
      line.error(
        "Expected a block such as `requirement name {` or a relation such as `a - satisfies -> b` but found `\{line.text}`.",
      )
  }
  self.diagram.add_edge(
    self.node(@mermaid.clean_label(from)),
    self.node(@mermaid.clean_label(to)),
    label~,
  )
}
