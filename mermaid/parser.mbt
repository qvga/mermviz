///|
priv struct Parser {
  diagram : Diagram
  node_index : Map[String, Int32]
  class_def_index : Map[String, Int32]
  class_defs : Array[NodeStyle]
  node_classes : Array[Array[String]]
  explicit_style_index : Map[String, Int32]
  explicit_styles : Array[NodeStyle]
  /// Indices of the subgraphs that are open at the current statement.
  subgraph_stack : Array[Int32]
  mut line : Int32
}

///|
fn Parser::Parser() -> Parser {
  {
    diagram: Diagram("flowchart"),
    node_index: Map([]),
    class_def_index: Map([]),
    class_defs: [],
    node_classes: [],
    explicit_style_index: Map([]),
    explicit_styles: [],
    subgraph_stack: [],
    line: 0,
  }
}

///|
fn[T] Parser::error(self : Parser, message : String) -> T raise ParseError {
  raise ParseError(line=self.line, message~)
}

///|
/// Parse a flowchart (`graph` / `flowchart`).
pub fn parse_flowchart(source : Source) -> Diagram raise ParseError {
  let parser = Parser()
  parser.diagram.title = source.title
  parser.line = source.header.number
  let cur = Cursor::{ chars: source.header.text.to_array(), pos: 0, }
  parser.diagram.direction = match cur.take_word() {
    "TD" | "TB" => TopDown
    "BT" => BottomUp
    "LR" => LeftRight
    "RL" => RightLeft
    _ => {
      cur.pos = 0
      TopDown
    }
  }
  parser.parse_statements(cur.rest())
  for line in source.lines {
    parser.line = line.number
    parser.parse_statements(line.text)
  }
  parser.apply_styles()
  parser.diagram
}

///|
/// Consume characters up to the next space or `;`.
fn Cursor::take_word(self : Cursor) -> String {
  let start = self.pos
  while !self.at_end() && !is_space(self.peek()) && self.peek() != ';' {
    self.pos += 1
  }
  self.slice(start, self.pos)
}

///|
/// Split a line at `;` separators that are outside quotes and brackets.
fn split_statements(line : String) -> Array[String] {
  let statements : Array[String] = []
  let current : Array[Char] = []
  let mut depth = 0
  let mut quoted = false
  for c in line {
    if c == '"' {
      quoted = !quoted
    } else if !quoted {
      match c {
        '(' | '[' | '{' => depth += 1
        ')' | ']' | '}' => depth = @cmp.maximum(0, depth - 1)
        ';' if depth == 0 => {
          statements.push(String::from_array(current))
          current.clear()
          continue
        }
        _ => ()
      }
    }
    current.push(c)
  }
  statements.push(String::from_array(current))
  statements
}

///|
fn Parser::parse_statements(
  self : Parser,
  line : String,
) -> Unit raise ParseError {
  for statement in split_statements(line) {
    self.parse_statement(statement.trim(chars=" \t\r").to_owned())
  }
}

///|
fn Parser::parse_statement(
  self : Parser,
  statement : String,
) -> Unit raise ParseError {
  if statement == "" {
    return
  }
  let cur = Cursor::{ chars: statement.to_array(), pos: 0, }
  let keyword = cur.take_word()
  cur.skip_ws()
  let rest = cur.rest()
  match keyword {
    "end" if rest == "" =>
      if self.subgraph_stack.pop() is None {
        self.error("`end` without a matching `subgraph`.")
      }
    "subgraph" => self.open_subgraph(rest)
    "classDef" => {
      let (names, properties) = split_first_word(rest)
      let style = parse_style(properties)
      for name in names.split(",") {
        let key = name.trim(chars=" ").to_owned()
        match self.class_def_index.get(key) {
          Some(i) => self.class_defs[i] = style
          None => {
            self.class_def_index[key] = self.class_defs.length()
            self.class_defs.push(style)
          }
        }
      }
    }
    "class" =>
      match rest.rev_split_once(" ") {
        Some((ids, class_name)) =>
          for id in ids.split(",") {
            let node = self.ensure_node(id.trim(chars=" ").to_owned())
            self.add_class(node, class_name.to_owned())
          }
        None => self.error("Expected `class <node ids> <class name>`.")
      }
    "style" => {
      let (id, properties) = split_first_word(rest)
      let slot = self.explicit_style_index.get_or_init(id, () => {
        self.explicit_styles.push(NodeStyle())
        self.explicit_styles.length() - 1
      })
      self.explicit_styles[slot].merge(parse_style(properties))
    }
    // Statements that do not change the graph structure or node colors.
    "direction"
    | "linkStyle"
    | "click"
    | "accTitle"
    | "accDescr"
    | "accTitle:"
    | "accDescr:" => ()
    _ => self.parse_chain(statement)
  }
}

///|
fn split_first_word(text : String) -> (String, String) {
  match text.split_once(" ") {
    Some((head, tail)) => (head.to_owned(), tail.trim(chars=" \t").to_owned())
    None => (text, "")
  }
}

///|
/// Accepts `subgraph Title`, `subgraph id [Title]` and `subgraph "Title"`.
fn Parser::open_subgraph(self : Parser, rest : String) -> Unit {
  let index = self.diagram.subgraphs.length()
  let (id, title) = match (rest.find("["), rest.strip_suffix("]")) {
    (Some(open), Some(_)) if open > 0 =>
      (
        rest[:open].trim(chars=" \t").to_owned(),
        clean_label(rest[open + 1:rest.length() - 1].to_owned()),
      )
    _ =>
      if rest == "" {
        ("subgraph\{index}", "")
      } else {
        (rest, clean_label(rest))
      }
  }
  let parent = self.subgraph_stack.last().unwrap_or(-1)
  self.diagram.subgraphs.push({ id, title, parent, })
  self.subgraph_stack.push(index)
}

///|
/// Parse `fill:#f9f,stroke:#333,color:white`. Unknown properties are ignored.
fn parse_style(properties : String) -> NodeStyle {
  let style = NodeStyle()
  for property in split_top_level_commas(properties) {
    guard property.split_once(":") is Some((key, value)) else { continue }
    let value = Some(value.trim(chars=" \t;").to_owned())
    match key.trim(chars=" \t").to_owned().to_lower() {
      "fill" => style.fill = value
      "stroke" => style.stroke = value
      "color" => style.color = value
      _ => ()
    }
  }
  style
}

///|
/// Split at commas that are not inside parentheses, so `rgb(1,2,3)` stays whole.
fn split_top_level_commas(text : String) -> Array[String] {
  let parts : Array[String] = []
  let current : Array[Char] = []
  let mut depth = 0
  for c in text {
    match c {
      '(' => depth += 1
      ')' => depth -= 1
      ',' if depth <= 0 => {
        parts.push(String::from_array(current))
        current.clear()
        continue
      }
      _ => ()
    }
    current.push(c)
  }
  parts.push(String::from_array(current))
  parts
}

///|
fn Parser::add_class(self : Parser, node : Int32, class_name : String) -> Unit {
  while self.node_classes.length() <= node {
    self.node_classes.push([])
  }
  self.node_classes[node].push(class_name)
}

///|
/// Return the index of node `id`, creating it when it is new. A node joins the
/// first subgraph in which it is mentioned.
fn Parser::ensure_node(self : Parser, id : String) -> Int32 {
  let index = self.node_index.get_or_init(id, () => self.diagram.add_node(id))
  let node = self.diagram.nodes[index]
  if node.subgraph < 0 && self.subgraph_stack.last() is Some(subgraph) {
    node.subgraph = subgraph
  }
  index
}

///|
/// Resolve node colors: `classDef default`, then classes in the order they
/// were assigned, then `style` statements.
fn Parser::apply_styles(self : Parser) -> Unit {
  let default_style = self.class_def_index.get("default")
  for index, node in self.diagram.nodes {
    if default_style is Some(i) {
      node.style.merge(self.class_defs[i])
    }
    if index < self.node_classes.length() {
      for class_name in self.node_classes[index] {
        if self.class_def_index.get(class_name) is Some(i) {
          node.style.merge(self.class_defs[i])
        }
      }
    }
    if self.explicit_style_index.get(node.id) is Some(i) {
      node.style.merge(self.explicit_styles[i])
    }
  }
}
