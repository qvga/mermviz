///|
/// Width of note texts, in characters, before they wrap.
const CLASS_NOTE_WRAP : Int32 = 28

///|
/// Markers that can stand at the left end of a relation line.
let left_markers : Array[(String, @mermaid.EdgeEnd)] = [
  ("<|", Triangle),
  ("()", CircleEnd),
  ("*", Diamond),
  ("o", DiamondOpen),
  ("<", Arrow),
]

///|
/// Markers that can stand at the right end of a relation line.
let right_markers : Array[(String, @mermaid.EdgeEnd)] = [
  ("|>", Triangle),
  ("()", CircleEnd),
  ("*", Diamond),
  ("o", DiamondOpen),
  (">", Arrow),
]

///|
/// A class and the members that were collected for it. The node label is
/// composed when the whole source is read.
priv struct ClassDef {
  node : Int32
  mut name : String
  annotations : Array[String]
  attributes : Array[String]
  methods : Array[String]
}

///|
/// Brace block that is open at the current line.
priv enum ClassBlock {
  Body(ClassDef)
  Namespace(Int32)
}

///|
/// A relation statement split into its parts, in source order.
priv struct Relation {
  left : String
  left_cardinality : String
  left_end : @mermaid.EdgeEnd
  line : @mermaid.LineStyle
  right_end : @mermaid.EdgeEnd
  right_cardinality : String
  right : String
}

///|
priv struct ClassParser {
  diagram : @mermaid.Diagram
  class_index : Map[String, Int32]
  classes : Array[ClassDef]
  /// Open `class X {` and `namespace X {` blocks, innermost last.
  open : Array[ClassBlock]
  mut note_count : Int32
}

///|
/// Parse a `classDiagram`.
///
/// Supported: `class A`, `class A { ... }` with members and
/// `<<annotation>>`, `A : +member`, generics `A~T~`, labels `A["Label"]`,
/// all relation operators with cardinalities and `: label`,
/// `namespace X { ... }`, `note "text"`, `note for A "text"` and
/// `direction`. Styling and interaction statements do not change the scene.
pub fn parse_class(
  source : @mermaid.Source,
) -> @mermaid.Diagram raise @mermaid.ParseError {
  let parser = ClassParser::{
    diagram: @mermaid.Diagram("class"),
    class_index: Map([]),
    classes: [],
    open: [],
    note_count: 0,
  }
  parser.diagram.title = source.title
  for line in body_lines(source) {
    parser.statement(line)
  }
  if !parser.open.is_empty() {
    last_line(source).error("Missing `}` to close a class or namespace.")
  }
  for def in parser.classes {
    parser.diagram.nodes[def.node].label = def.label()
  }
  parser.diagram
}

///|
/// Show Mermaid generics `List~int~` as `List<int>`. A `~` in front of a
/// name opens, every other `~` closes. A leading `~` is the visibility mark
/// "package" and stays.
fn generics(text : String) -> String {
  let chars = text.to_array()
  String::from_array(
    chars.mapi((i, c) => {
      if c != '~' || i == 0 {
        c
      } else if i + 1 < chars.length() && is_name_char(chars[i + 1]) {
        '<'
      } else {
        '>'
      }
    }),
  )
}

///|
/// Node label: annotations, name, then attributes and methods, each section
/// below a rule.
fn ClassDef::label(self : ClassDef) -> String {
  let lines = [..self.annotations, self.name]
  for section in [self.attributes, self.methods] {
    if !section.is_empty() {
      lines.push("---")
      lines.append(section)
    }
  }
  lines.join("\n")
}

///|
/// Add one line from a class body or from `A : member`: an `<<annotation>>`,
/// a method (it contains `(`) or an attribute.
fn ClassDef::add_member(self : ClassDef, text : String) -> Unit {
  if text == "" {
    return
  }
  if text.has_prefix("<<") {
    self.annotations.push(text)
  } else if text.contains("(") {
    self.methods.push(generics(text))
  } else {
    self.attributes.push(generics(text))
  }
}

///|
/// Subgraph of the innermost open namespace, or -1.
fn ClassParser::group(self : ClassParser) -> Int32 {
  for block in self.open.rev_iter() {
    if block is Namespace(index) {
      return index
    }
  }
  -1
}

///|
/// Class that `text` names. Accepts `Name`, `Name~T~`, `Name["Label"]`,
/// a name in backticks and a `:::style` suffix. A new class gets a node.
fn ClassParser::class_ref(self : ClassParser, text : String) -> ClassDef {
  let text = strip_css_class(text).replace_all(old="`", new="")
  let (text, label) = match @mermaid.parse_shaped(text) {
    Some((id, label, Rect)) => (id, Some(label))
    _ => (text, None)
  }
  let key = match text.find("~") {
    Some(at) => trimmed(text[:at])
    None => text
  }
  let def = match self.class_index.get(key) {
    Some(i) => self.classes[i]
    None => {
      let def = ClassDef::{
        node: self.diagram.add_node(key),
        name: key,
        annotations: [],
        attributes: [],
        methods: [],
      }
      self.class_index[key] = self.classes.length()
      self.classes.push(def)
      def
    }
  }
  if label is Some(label) {
    def.name = label
  } else if text != key {
    def.name = generics(text)
  }
  def
}

///|
/// Dispatch one line: a line of an open class body, `}`, a keyword
/// statement, a relation or a member.
fn ClassParser::statement(
  self : ClassParser,
  line : @mermaid.Line,
) -> Unit raise @mermaid.ParseError {
  let text = line.text
  if text == "}" {
    if self.open.pop() is None {
      line.error("`}` without a matching `class X {` or `namespace X {`.")
    }
    return
  }
  if self.open.last() is Some(Body(def)) {
    def.add_member(text)
    return
  }
  let (keyword, rest) = split_word(text)
  match keyword {
    "class" => self.declare_class(line, rest)
    "namespace" => {
      let name = trimmed(rest.trim_end(chars="{"))
      let index = self.diagram.add_subgraph(
        name,
        @mermaid.clean_label(name),
        parent=self.group(),
      )
      self.open.push(Namespace(index))
    }
    "note" => self.note(line, rest)
    "direction" => apply_direction(self.diagram, line, rest)
    "click" | "link" | "callback" | "style" | "classDef" | "cssClass" => ()
    _ => self.relation_or_member(line)
  }
}

///|
/// Handle `class A`, `class A~T~`, `class A["Label"]`, `class A <<interface>>`,
/// the opening line `class A {` and the one-line form `class A { member }`.
fn ClassParser::declare_class(
  self : ClassParser,
  line : @mermaid.Line,
  rest : String,
) -> Unit raise @mermaid.ParseError {
  let (head, body) = match rest.split_once("{") {
    Some((head, body)) => (trimmed(head), Some(trimmed(body)))
    None => (rest, None)
  }
  let (name, annotation) = match head.find("<<") {
    Some(at) => (trimmed(head[:at]), trimmed(head[at:]))
    None => (head, "")
  }
  if strip_css_class(name) == "" {
    line.error("Expected a class name after `class`.")
  }
  let def = self.class_ref(name)
  def.add_member(annotation)
  let group = self.group()
  if group >= 0 {
    self.diagram.nodes[def.node].subgraph = group
  }
  match body {
    None => ()
    Some(body) =>
      match body.strip_suffix("}") {
        Some(inline) => def.add_member(trimmed(inline))
        None => {
          def.add_member(body)
          self.open.push(Body(def))
        }
      }
  }
}

///|
/// Handle `note "text"` and `note for A "text"`. A note for a class is tied
/// to it with a dotted line.
fn ClassParser::note(
  self : ClassParser,
  line : @mermaid.Line,
  rest : String,
) -> Unit raise @mermaid.ParseError {
  let (target, quoted) = match rest.strip_prefix("for ") {
    Some(tail) => {
      let (name, quoted) = split_word(trimmed(tail))
      (Some(name), quoted)
    }
    None => (None, rest)
  }
  guard take_quoted(quoted) is Some((text, _)) else {
    line.error("Expected `note \"text\"` or `note for <class> \"text\"`.")
  }
  self.note_count += 1
  let note = self.diagram.add_node(
    "note\{self.note_count}",
    label=wrap_text(@mermaid.clean_label(text), CLASS_NOTE_WRAP),
    shape=Note,
    subgraph=self.group(),
  )
  if target is Some(name) {
    self.diagram.add_edge(
      self.class_ref(name).node,
      note,
      line=Dotted,
      end=NoEnd,
    )
  }
}

///|
/// True when `c` separates a relation marker from a class name or a
/// cardinality. The marker `o` is only a marker next to such a character;
/// otherwise it is a letter of the class name.
fn is_marker_boundary(c : Char?) -> Bool {
  c is (Some(' ' | '\t' | '"') | None)
}

///|
/// Split the text left of a relation line, such as `Animal "1" <|`, into
/// class, cardinality and marker.
fn relation_left(side : String) -> (String, String, @mermaid.EdgeEnd) {
  let mut rest = side
  let mut marker = @mermaid.EdgeEnd::NoEnd
  for entry in left_markers {
    if side.strip_suffix(entry.0) is Some(before) &&
      (entry.0 != "o" || is_marker_boundary(before.rev_iter().head())) {
      rest = trimmed(before)
      marker = entry.1
      break
    }
  }
  if rest.strip_suffix("\"") is Some(before) &&
    before.rev_find("\"") is Some(open) {
    (trimmed(before[:open]), before[open + 1:].to_owned(), marker)
  } else {
    (rest, "", marker)
  }
}

///|
/// Split the text right of a relation line, such as `o "many" Wheel`, into
/// marker, cardinality and class.
fn relation_right(side : String) -> (@mermaid.EdgeEnd, String, String) {
  let mut rest = side
  let mut marker = @mermaid.EdgeEnd::NoEnd
  for entry in right_markers {
    if side.strip_prefix(entry.0) is Some(after) &&
      (entry.0 != "o" || is_marker_boundary(after.iter().head())) {
      rest = trimmed(after)
      marker = entry.1
      break
    }
  }
  match take_quoted(rest) {
    Some((cardinality, name)) => (marker, cardinality, name)
    None => (marker, "", rest)
  }
}

///|
/// Parse the part of a relation statement in front of its label: two
/// classes around a `--` (solid) or `..` (dotted) line with optional markers
/// (`<|`, `|>`, `*`, `o`, `<`, `>`, `()`) and quoted cardinalities.
/// Returns `None` when `head` has no relation line between two classes.
fn parse_relation(head : String) -> Relation? {
  let chars = head.to_array()
  let mut quoted = false
  for i in 0..<(chars.length() - 1) {
    let c = chars[i]
    if c == '"' {
      quoted = !quoted
    }
    if quoted || (c != '-' && c != '.') || chars[i + 1] != c {
      continue
    }
    let (left, left_cardinality, left_end) = relation_left(
      trimmed(String::from_array(chars[:i])),
    )
    let (right_end, right_cardinality, right) = relation_right(
      trimmed(String::from_array(chars[i + 2:])),
    )
    if left == "" || right == "" {
      return None
    }
    return Some({
      left,
      left_cardinality,
      left_end,
      line: if c == '-' {
        Solid
      } else {
        Dotted
      },
      right_end,
      right_cardinality,
      right,
    })
  }
  None
}

///|
/// Link label: the relation label followed by the cardinalities in link
/// direction, for example `owns (1 → *)`.
fn relation_label(label : String, from : String, to : String) -> String {
  let cardinalities = if from == "" && to == "" {
    ""
  } else {
    "(" + [from, "→", to].filter(part => part != "").join(" ") + ")"
  }
  [label, cardinalities].filter(part => part != "").join(" ")
}

///|
/// Handle a relation such as `Animal <|-- Dog`, `Car "1" *-- "4" Wheel : has`
/// or `A ..> B`, and a member such as `Animal : +int age`.
fn ClassParser::relation_or_member(
  self : ClassParser,
  line : @mermaid.Line,
) -> Unit raise @mermaid.ParseError {
  if line.text.has_prefix("<<") && line.text.find(">>") is Some(close) {
    // `<<interface>> Shape`
    let annotation = line.text[:close + 2].to_owned()
    self.class_ref(trimmed(line.text[close + 2:])).add_member(annotation)
    return
  }
  let (head, tail) = split_colon(line.text)
  match (parse_relation(head), tail) {
    (Some(relation), label) => {
      let left = self.class_ref(relation.left).node
      let right = self.class_ref(relation.right).node
      let label = @mermaid.clean_label(label.unwrap_or(""))
      // The layout ranks the start of a link above its end. Start the link
      // at the parent or owner (triangle or diamond) to put it on top.
      let owner_is_right = relation.left_end is NoEnd &&
        relation.right_end is (Triangle | Diamond | DiamondOpen)
      if owner_is_right {
        self.diagram.add_edge(
          right,
          left,
          label=relation_label(
            label,
            relation.right_cardinality,
            relation.left_cardinality,
          ),
          line=relation.line,
          start=relation.right_end,
          end=relation.left_end,
        )
      } else {
        self.diagram.add_edge(
          left,
          right,
          label=relation_label(
            label,
            relation.left_cardinality,
            relation.right_cardinality,
          ),
          line=relation.line,
          start=relation.left_end,
          end=relation.right_end,
        )
      }
    }
    (None, Some(text)) if head != "" && !head.contains(" ") =>
      self.class_ref(head).add_member(text)
    _ =>
      line.error(
        "Expected a class, a relation such as `Animal <|-- Dog` or a member such as `Animal : +int age` but found `\{line.text}`.",
      )
  }
}
