///|
/// Parse a node or link statement such as `A --> B & C -- text --> D`.
fn Parser::parse_chain(
  self : Parser,
  statement : String,
) -> Unit raise ParseError {
  let cur = Cursor::{ chars: statement.to_array(), pos: 0, }
  let mut left = self.parse_group(cur)
  for ;; {
    cur.skip_ws()
    if cur.at_end() {
      break
    }
    let link = self.parse_link(cur)
    let right = self.parse_group(cur)
    for from in left {
      for to in right {
        self.diagram.add_edge(
          from,
          to,
          label=link.label,
          line=link.line,
          start=link.start,
          end=link.end,
          min_len=link.min_len,
        )
      }
    }
    left = right
  }
}

///|
/// Parse `A & B & C`.
fn Parser::parse_group(
  self : Parser,
  cur : Cursor,
) -> Array[Int32] raise ParseError {
  let nodes = [self.parse_node(cur)]
  for ;; {
    cur.skip_ws()
    if cur.peek() != '&' {
      break
    }
    cur.pos += 1
    nodes.push(self.parse_node(cur))
  }
  nodes
}

///|
fn is_id_char(c : Char) -> Bool {
  is_name_char(c)
}

///|
/// Opening bracket, then each closing bracket with the shape it selects.
/// Longer openers come first so that `((` is not read as `(`.
let shape_brackets : Array[(String, Array[(String, Shape)])] = [
  ("(((", [(")))", DoubleCircle)]),
  ("((", [("))", Circle)]),
  ("([", [("])", Stadium)]),
  ("[(", [(")]", Cylinder)]),
  ("[[", [("]]", Subroutine)]),
  ("[/", [("/]", Parallelogram), ("\\]", Trapezoid)]),
  ("[\\", [("\\]", ParallelogramAlt), ("/]", TrapezoidAlt)]),
  ("{{", [("}}", Hexagon)]),
  ("(", [(")", Rounded)]),
  ("[", [("]", Rect)]),
  ("{", [("}", Diamond)]),
  (">", [("]", Asymmetric)]),
]

///|
/// Parse `id`, `id[text]`, `id{text}`, ... with optional `:::class` suffixes.
fn Parser::parse_node(self : Parser, cur : Cursor) -> Int32 raise ParseError {
  cur.skip_ws()
  let start = cur.pos
  // A single dash is part of the id (`node-1`); a dash that starts a link is not.
  while is_id_char(cur.peek()) ||
        (cur.peek() == '-' && cur.pos > start && is_id_char(cur.peek(offset=1))) {
    cur.pos += 1
  }
  if cur.pos == start {
    let found = if cur.at_end() {
      "the end of the line"
    } else {
      "`\{cur.rest()}`"
    }
    self.error("Expected a node id but found \{found}.")
  }
  let id = cur.slice(start, cur.pos)
  let node = self.ensure_node(id)
  for entry in shape_brackets {
    let (open, closers) = entry
    if cur.starts_with(open) {
      cur.pos += open.length()
      let (text, shape) = self.parse_shape_text(cur, id, open, closers)
      self.diagram.nodes[node].label = clean_label(text)
      self.diagram.nodes[node].shape = shape
      break
    }
  }
  while cur.starts_with(":::") {
    cur.pos += 3
    let class_start = cur.pos
    while is_id_char(cur.peek()) || cur.peek() == '-' {
      cur.pos += 1
    }
    self.add_class(node, cur.slice(class_start, cur.pos))
  }
  node
}

///|
/// Read the label after an opening bracket and consume the closing bracket.
fn Parser::parse_shape_text(
  self : Parser,
  cur : Cursor,
  id : String,
  open : String,
  closers : Array[(String, Shape)],
) -> (String, Shape) raise ParseError {
  let start = cur.pos
  cur.skip_ws()
  // Quoted text may contain bracket characters, so skip over it first.
  let search_from = if cur.peek() == '"' {
    cur.pos += 1
    if cur.take_until("\"") is None {
      self.error("Unclosed quote in node `\{id}`.")
    }
    cur.pos
  } else {
    start
  }
  for i in search_from..<cur.chars.length() {
    for closer in closers {
      if cur.starts_with(closer.0, at=i) {
        cur.pos = i + closer.0.length()
        return (cur.slice(start, i), closer.1)
      }
    }
  }
  self.error("Unclosed `\{open}` in node `\{id}`.")
}

///|
priv struct Link {
  label : String
  line : LineStyle
  start : EdgeEnd
  end : EdgeEnd
  min_len : Int32
}

///|
/// True when the cursor is at `>`, or at `o` / `x` used as an end marker
/// (followed by a space or the end of the statement).
fn Cursor::at_end_marker(self : Cursor) -> Bool {
  match self.peek() {
    '>' => true
    'o' | 'x' => {
      let next = self.peek(offset=1)
      next == NUL || is_space(next)
    }
    _ => false
  }
}

///|
fn Cursor::take_end_marker(self : Cursor) -> EdgeEnd {
  if !self.at_end_marker() {
    return NoEnd
  }
  let marker = self.peek()
  self.pos += 1
  match marker {
    '>' => Arrow
    'o' => CircleEnd
    _ => Cross
  }
}

///|
/// Parse a link operator: `-->`, `---`, `-.->`, `==>`, `~~~`, `<-->`, `--o`,
/// `--x`, with text either inline (`-- text -->`) or in bars (`-->|text|`).
/// Extra dashes, dots or equal signs make the link span more ranks.
fn Parser::parse_link(self : Parser, cur : Cursor) -> Link raise ParseError {
  let first = cur.peek()
  let second = cur.peek(offset=1)
  let start = if first == '<' {
    cur.pos += 1
    Arrow
  } else if (first == 'o' || first == 'x') && (second == '-' || second == '=') {
    cur.pos += 1
    if first == 'o' {
      CircleEnd
    } else {
      Cross
    }
  } else {
    NoEnd
  }
  let mut label = ""
  let mut min_len = 1
  let mut end = NoEnd
  let line = match cur.peek() {
    '~' => {
      min_len = cur.count_run('~') - 2
      Invisible
    }
    '-' if cur.peek(offset=1) == '.' => {
      cur.pos += 1
      min_len = cur.count_run('.')
      if cur.peek() == '-' {
        cur.pos += 1
      } else {
        // `-. text .->`: the text ends at a run of dots followed by a dash.
        let text_start = cur.pos
        let mut closed = false
        while !cur.at_end() {
          let dots_start = cur.pos
          let dots = cur.count_run('.')
          if dots > 0 && cur.peek() == '-' {
            label = cur.slice(text_start, dots_start)
            min_len = dots
            cur.pos += 1
            closed = true
            break
          }
          if dots == 0 {
            cur.pos += 1
          }
        }
        if !closed {
          self.error("Unclosed link text: expected `.->` after the text.")
        }
      }
      end = cur.take_end_marker()
      Dotted
    }
    '-' | '=' as stroke => {
      let pair = if stroke == '-' { "--" } else { "==" }
      let mut run = cur.count_run(stroke)
      if run < 2 {
        self.error("Expected a link such as `-->` but found `\{cur.rest()}`.")
      }
      if run == 2 && !cur.at_end_marker() {
        // `-- text -->`: the text ends at the next pair of dashes.
        match cur.take_until(pair) {
          Some(text) => label = text
          None =>
            self.error(
              "Unclosed link text: expected `\{pair}>` after the text.",
            )
        }
        run = 2 + cur.count_run(stroke)
      }
      end = cur.take_end_marker()
      min_len = if end is NoEnd { run - 2 } else { run - 1 }
      if stroke == '-' {
        Solid
      } else {
        Thick
      }
    }
    _ => self.error("Expected a link such as `-->` but found `\{cur.rest()}`.")
  }
  cur.skip_ws()
  if cur.peek() == '|' {
    cur.pos += 1
    match cur.take_until("|") {
      Some(text) => label = text
      None => self.error("Unclosed `|` in link text.")
    }
  }
  {
    label: clean_label(label),
    line,
    start,
    end,
    min_len: @cmp.maximum(1, min_len),
  }
}

///|
/// Split `id[Text]`, `id((Text))`, ... into the text before the bracket, the
/// cleaned label and the shape. Returns `None` when `text` does not end with
/// a shape bracket that was opened in it.
///
/// # Example
/// ```mbt check
/// test {
///   debug_inspect(
///     @mermaid.parse_shaped("db[(Orders)]"),
///     content="Some((\"db\", \"Orders\", Cylinder))",
///   )
///   debug_inspect(@mermaid.parse_shaped("plain text"), content="None")
/// }
/// ```
pub fn parse_shaped(text : String) -> (String, String, Shape)? {
  let chars = text.to_array()
  for start in 0..<chars.length() {
    for entry in shape_brackets {
      let (open, closers) = entry
      let cur = Cursor::{ chars, pos: start, }
      if !cur.starts_with(open) {
        continue
      }
      for closer in closers {
        let end = chars.length() - closer.0.length()
        if end >= start + open.length() && cur.starts_with(closer.0, at=end) {
          return Some(
            (
              cur.slice(0, start).trim(chars=" \t").to_owned(),
              clean_label(cur.slice(start + open.length(), end)),
              closer.1,
            ),
          )
        }
      }
      // The longest opener at this position decides; do not try `(` after `((`.
      return None
    }
  }
  None
}
