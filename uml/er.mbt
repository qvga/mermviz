///|
/// An entity and its attribute lines. The node label is composed when the
/// whole source is read.
priv struct EntityDef {
  node : Int32
  mut name : String
  attributes : Array[String]
}

///|
priv struct ErParser {
  diagram : @mermaid.Diagram
  entity_index : Map[String, Int32]
  entities : Array[EntityDef]
  /// Entity whose attribute block is open.
  mut open : EntityDef?
}

///|
/// Parse an `erDiagram`.
///
/// Supported: entities with attribute blocks (`type name PK, FK "comment"`),
/// entity labels `A["Label"]`, relationships with the cardinality markers
/// `||`, `|o`, `o|`, `}o`, `o{`, `}|`, `|{` or their word forms
/// (`one or more`, `zero or one`, ...), identifying (`--`, `to`) and
/// non-identifying (`..`, `optionally to`) lines, and `direction`.
/// Styling statements do not change the scene.
pub fn parse_er(
  source : @mermaid.Source,
) -> @mermaid.Diagram raise @mermaid.ParseError {
  let parser = ErParser::{
    diagram: @mermaid.Diagram("er"),
    entity_index: Map([]),
    entities: [],
    open: None,
  }
  parser.diagram.title = source.title
  for line in body_lines(source) {
    parser.statement(line)
  }
  if parser.open is Some(entity) {
    last_line(source).error("Missing `}` to close entity `\{entity.name}`.")
  }
  for entity in parser.entities {
    parser.diagram.nodes[entity.node].label = [
      entity.name,
      ..if entity.attributes.is_empty() {
        []
      } else {
        ["---"]
      },
      ..entity.attributes,
    ].join("\n")
  }
  parser.diagram
}

///|
/// Readable form of a cardinality marker or its word form: `1`, `0..1`,
/// `0..n` or `1..n`.
fn cardinality(marker : String) -> String? {
  match marker.to_lower() {
    "||" | "only one" | "1" => Some("1")
    "|o" | "o|" | "one or zero" | "zero or one" => Some("0..1")
    "}o" | "o{" | "zero or more" | "zero or many" | "many(0)" | "0+" =>
      Some("0..n")
    "}|" | "|{" | "one or more" | "one or many" | "many(1)" | "1+" =>
      Some("1..n")
    _ => None
  }
}

///|
/// Split the text between the two entities of a relationship into left
/// marker, line style and right marker. Accepts the symbol form `||--o{`
/// and the word form `only one to zero or more`.
fn split_relationship(
  operator : String,
) -> (String, @mermaid.LineStyle, String)? {
  let separators : Array[(String, @mermaid.LineStyle)] = [
    (" optionally to ", Dotted),
    (" to ", Solid),
    ("--", Solid),
    ("..", Dotted),
  ]
  for separator in separators {
    if operator.split_once(separator.0) is Some((left, right)) {
      return Some((trimmed(left), separator.1, trimmed(right)))
    }
  }
  None
}

///|
/// Entity that `text` names. Accepts `NAME`, `"quoted name"`,
/// `NAME["Label"]` and a `:::style` suffix. A new entity gets a node.
fn ErParser::entity(self : ErParser, text : String) -> EntityDef {
  let text = strip_css_class(text)
  let (name, label) = match @mermaid.parse_shaped(text) {
    Some((name, label, Rect)) if name != "" => (name, Some(label))
    _ => (text, None)
  }
  let key = @mermaid.clean_label(name)
  let entity = match self.entity_index.get(key) {
    Some(i) => self.entities[i]
    None => {
      let entity = EntityDef::{
        node: self.diagram.add_node(key),
        name: key,
        attributes: [],
      }
      self.entity_index[key] = self.entities.length()
      self.entities.push(entity)
      entity
    }
  }
  if label is Some(label) {
    entity.name = label
  }
  entity
}

///|
/// Dispatch one line: an attribute of the open entity, `}`, the opening
/// line of an entity, a keyword statement, an entity name or a relationship.
fn ErParser::statement(
  self : ErParser,
  line : @mermaid.Line,
) -> Unit raise @mermaid.ParseError {
  let text = line.text
  if self.open is Some(entity) {
    if text == "}" {
      self.open = None
    } else {
      entity.attributes.push(attribute_line(line, text))
    }
    return
  }
  // A relationship ends with an entity or a label, never with a brace.
  if (text.has_suffix("{") || text.has_suffix("}")) &&
    text.split_once("{") is Some((name, body)) {
    let entity = self.entity(name.to_owned())
    match body.strip_suffix("}") {
      // `CUSTOMER { }` and `CUSTOMER { string name }` on one line.
      Some(inline) =>
        if trimmed(inline) != "" {
          entity.attributes.push(attribute_line(line, trimmed(inline)))
        }
      None => self.open = Some(entity)
    }
    return
  }
  let (keyword, rest) = split_word(text)
  match keyword {
    "direction" => apply_direction(self.diagram, line, rest)
    "style" | "classDef" | "class" => ()
    _ => self.relationship_or_entity(line)
  }
}

///|
/// Display line for an attribute `type name [PK|FK|UK, ...] ["comment"]`.
fn attribute_line(
  line : @mermaid.Line,
  text : String,
) -> String raise @mermaid.ParseError {
  let tokens = split_tokens(text)
  if tokens.length() < 2 {
    line.error(
      "Expected an attribute such as `string name PK` but found `\{text}`.",
    )
  }
  let keys : Array[String] = []
  let mut comment = ""
  for token in tokens[2:] {
    if token.has_prefix("\"") {
      comment = " — " + @mermaid.clean_label(token)
    } else {
      keys.push(token.trim(chars=",").to_owned())
    }
  }
  let words = [generics(tokens[0]), tokens[1]]
  if !keys.is_empty() {
    words.push(keys.join(","))
  }
  words.join(" ") + comment
}

///|
/// Handle an entity name on its own line and a relationship such as
/// `CUSTOMER ||--o{ ORDER : places`. The cardinalities are shown in the
/// link label, for example `places (1 : 0..n)`.
fn ErParser::relationship_or_entity(
  self : ErParser,
  line : @mermaid.Line,
) -> Unit raise @mermaid.ParseError {
  let (head, label) = split_colon(line.text)
  let tokens = split_tokens(head)
  if tokens.length() == 1 && label is None {
    ignore(self.entity(tokens[0]))
    return
  }
  if tokens.length() < 3 {
    line.error(
      "Expected an entity or a relationship such as `CUSTOMER ||--o{ ORDER : places` but found `\{line.text}`.",
    )
  }
  let operator = tokens[1:tokens.length() - 1].join(" ")
  guard split_relationship(operator) is Some((left, style, right)) &&
    cardinality(left) is Some(left) &&
    cardinality(right) is Some(right) else {
    line.error(
      "Unknown relationship `\{operator}`. Use two cardinality markers around `--` or `..`, for example `||--o{`.",
    )
  }
  let from = self.entity(tokens[0]).node
  let to = self.entity(tokens[tokens.length() - 1]).node
  let name = @mermaid.clean_label(label.unwrap_or(""))
  let label = if name == "" { "" } else { "\{name} " }
  self.diagram.add_edge(
    from,
    to,
    label="\{label}(\{left} : \{right})",
    line=style,
    end=NoEnd,
  )
}
