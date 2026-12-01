///|
/// Message arrows as (operator, line style, marker at the sender, marker at
/// the receiver). Longer operators come first so that `-->>` is not read as
/// `-->`.
let message_arrows : Array[
  (String, @mermaid.LineStyle, @mermaid.EdgeEnd, @mermaid.EdgeEnd),
] = [
  ("<<-->>", Dotted, Arrow, Arrow),
  ("<<->>", Solid, Arrow, Arrow),
  ("-->>", Dotted, NoEnd, Arrow),
  ("--x", Dotted, NoEnd, Cross),
  ("--)", Dotted, NoEnd, Arrow),
  ("-->", Dotted, NoEnd, NoEnd),
  ("->>", Solid, NoEnd, Arrow),
  ("-x", Solid, NoEnd, Cross),
  ("-)", Solid, NoEnd, Arrow),
  ("->", Solid, NoEnd, NoEnd),
]

///|
/// Color names that can stand in front of the title of a `box`.
let box_colors : Array[String] = [
  "transparent", "aqua", "black", "blue", "brown", "coral", "cyan", "gold", "gray",
  "green", "grey", "indigo", "khaki", "lavender", "lightblue", "lightgray", "lightgreen",
  "lightgrey", "lightyellow", "lime", "magenta", "maroon", "navy", "olive", "orange",
  "pink", "purple", "red", "salmon", "silver", "tan", "teal", "turquoise", "violet",
  "white", "yellow",
]

///|
/// Width of message labels and note texts, in characters, before they wrap.
const MESSAGE_WRAP : Int32 = 36

///|
const NOTE_WRAP : Int32 = 24

///|
/// Width of the narrowest participant box. The lifelines of two neighboring
/// columns are at least this far apart in addition to the column gap.
const HEAD_WIDTH : Double = 77.0

///|
priv struct Message {
  from : String
  to : String
  text : String
  line : @mermaid.LineStyle
  start : @mermaid.EdgeEnd
  end : @mermaid.EdgeEnd
}

///|
/// Parse a message such as `Alice->>Bob: Hello`, `A-->>-B: done` or
/// `A-xB`. The activation marks `+` and `-` in front of the receiver are
/// dropped. Returns `None` when the statement has no arrow between two names.
fn parse_message(statement : String) -> Message? {
  let (head, text) = split_colon(statement)
  for at in 0..<head.length() {
    for arrow in message_arrows {
      let (operator, line, start, end) = arrow
      if !head[at:].has_prefix(operator) {
        continue
      }
      let from = trimmed(head[:at])
      let to = trimmed(
        trimmed(head[at + operator.length():]).trim_start(chars="+-"),
      )
      if from == "" || to == "" {
        return None
      }
      return Some({ from, to, text: text.unwrap_or(""), line, start, end, })
    }
  }
  None
}

///|
/// Title of a `box` statement: the text after an optional color, as in
/// `box Aqua Team`, `box rgb(33,66,99) Team` or `box transparent Team`.
fn box_title(rest : String) -> String {
  let (first, tail) = split_word(rest)
  let color = first.to_lower()
  if (color.has_prefix("rgb") || color.has_prefix("hsl")) &&
    rest.find(")") is Some(close) {
    trimmed(rest[close + 1:])
  } else if color.has_prefix("#") || box_colors.contains(color) {
    tail
  } else {
    rest
  }
}

///|
/// Width of the widest line of a link label.
fn label_width(label : String) -> Double {
  label
  .split("\n")
  .fold(init=0.0, (widest, line) => {
    @cmp.maximum(widest, @mermaid.estimate_text_width(line.to_owned(), 13.0))
  })
}

///|
/// Scene builder for a sequence diagram. Participants are grid columns and
/// every message, note or block marker takes the next grid row.
priv struct Sequence {
  diagram : @mermaid.Diagram
  /// Participant id to grid column.
  columns : Map[String, Int32]
  /// Node index of the participant box of each column.
  heads : Array[Int32]
  /// Subgraphs of the open `loop`, `alt`, ... blocks, innermost last.
  blocks : Array[Int32]
  /// Subgraph of the open `box`, or -1.
  mut box : Int32
  /// Last grid row that is in use. Row 0 holds the participant boxes.
  mut row : Int32
  /// Number of the next message when `autonumber` is on.
  mut number : Int32?
  mut number_step : Int32
  /// Column gap that the widest message label needs.
  mut reach : Double
}

///|
/// Parse a `sequenceDiagram`.
///
/// Supported: `participant` / `actor` (with `as Label`), `box ... end`,
/// messages with all arrow types, `Note left of` / `right of` / `over`,
/// the blocks `loop`, `alt` / `else`, `opt`, `par` / `and`,
/// `critical` / `option`, `break` and `rect`, `autonumber` and `title`.
/// `activate`, `deactivate`, `destroy`, `link`, `links`, `properties` and
/// `details` do not change the scene.
pub fn parse_sequence(
  source : @mermaid.Source,
) -> @mermaid.Diagram raise @mermaid.ParseError {
  let sequence = Sequence::{
    diagram: @mermaid.Diagram("sequence"),
    columns: Map([]),
    heads: [],
    blocks: [],
    box: -1,
    row: 0,
    number: None,
    number_step: 1,
    reach: 89.0,
  }
  sequence.diagram.title = source.title
  for line in body_lines(source) {
    sequence.statement(line)
  }
  if !sequence.blocks.is_empty() || sequence.box >= 0 {
    last_line(source).error("Missing `end` to close a block or box.")
  }
  sequence.finish()
  sequence.diagram
}

///|
/// Dispatch one statement by its first word.
fn Sequence::statement(
  self : Sequence,
  line : @mermaid.Line,
) -> Unit raise @mermaid.ParseError {
  let (keyword, rest) = split_word(line.text)
  match keyword {
    "participant" => self.add_participant(line, rest, Rect)
    "actor" => self.add_participant(line, rest, Rounded)
    // `create participant B`: the participant is declared like any other.
    "create" => self.statement({ ..line, text: rest, })
    "box" =>
      self.box = self.diagram.add_subgraph(
        "box\{self.diagram.subgraphs.length()}",
        @mermaid.clean_label(box_title(rest)),
      )
    "loop" | "alt" | "opt" | "par" | "par_over" | "critical" | "break" =>
      self.open_block(line.text)
    "rect" => self.open_block("")
    "else" | "and" | "option" => {
      if self.blocks.pop() is None {
        line.error("`\{keyword}` outside of a block.")
      }
      self.open_block(line.text)
    }
    "end" => self.close(line)
    "autonumber" => self.autonumber(line, rest)
    "title" | "title:" => self.diagram.title = @mermaid.clean_label(rest)
    "activate"
    | "deactivate"
    | "destroy"
    | "link"
    | "links"
    | "properties"
    | "details" => ()
    _ =>
      if keyword.to_lower() == "note" {
        self.note(line, rest)
      } else {
        self.message(line)
      }
  }
}

///|
/// Column of participant `id`. A new participant gets the next column and a
/// box in row 0; `label` replaces the text of the box.
fn Sequence::participant(
  self : Sequence,
  id : String,
  label? : String,
  shape~ : @mermaid.Shape = Rect,
) -> Int32 {
  match self.columns.get(id) {
    Some(col) => {
      if label is Some(text) {
        self.diagram.nodes[self.heads[col]].label = text
      }
      col
    }
    None => {
      let col = self.heads.length()
      self.heads.push(
        self.diagram.add_node(
          id,
          label=label.unwrap_or(id),
          shape~,
          subgraph=self.box,
          place=Cell(col~, row=0, layer=0),
        ),
      )
      self.columns[id] = col
      col
    }
  }
}

///|
/// Handle `participant A`, `participant A as Alice` and the same for
/// `actor`. A `@{ ... }` configuration after the id is dropped.
fn Sequence::add_participant(
  self : Sequence,
  line : @mermaid.Line,
  rest : String,
  shape : @mermaid.Shape,
) -> Unit raise @mermaid.ParseError {
  let (name, label) = match rest.split_once(" as ") {
    Some((name, label)) =>
      (trimmed(name), Some(@mermaid.clean_label(label.to_owned())))
    None => (rest, None)
  }
  let id = match name.find("@{") {
    Some(at) => trimmed(name[:at])
    None => name
  }
  if id == "" {
    line.error("Expected a participant name, for example `participant Alice`.")
  }
  ignore(self.participant(id, label?, shape~))
}

///|
/// Subgraph of the innermost open block, or -1.
fn Sequence::block(self : Sequence) -> Int32 {
  self.blocks.last().unwrap_or(-1)
}

///|
/// Start a block or a block section in the next row. `title` is the
/// statement that opens it, for example `loop every minute`.
fn Sequence::open_block(self : Sequence, title : String) -> Unit {
  self.row += 1
  let index = self.diagram.add_subgraph(
    "block\{self.diagram.subgraphs.length()}",
    @mermaid.clean_label(title),
    parent=self.block(),
  )
  self.blocks.push(index)
}

///|
/// Handle `end`: close the innermost block, or the open `box`.
fn Sequence::close(
  self : Sequence,
  line : @mermaid.Line,
) -> Unit raise @mermaid.ParseError {
  if self.blocks.pop() is Some(_) {
    self.row += 1
  } else if self.box >= 0 {
    self.box = -1
  } else {
    line.error("`end` without a matching block such as `loop` or `alt`.")
  }
}

///|
/// Handle `autonumber`, `autonumber <start>`, `autonumber <start> <step>`
/// and `autonumber off`.
fn Sequence::autonumber(
  self : Sequence,
  line : @mermaid.Line,
  rest : String,
) -> Unit raise @mermaid.ParseError {
  if rest == "off" {
    self.number = None
    return
  }
  let values = split_tokens(rest).map(token => {
    match @mermaid.parse_int(token) {
      Some(n) => n
      None =>
        line.error("Expected a number after `autonumber` but found `\{token}`.")
    }
  })
  self.number = Some(values.get(0).unwrap_or(1))
  self.number_step = values.get(1).unwrap_or(1)
}

///|
/// Invisible point on the lifeline of column `col` in the current row.
fn Sequence::anchor(self : Sequence, col : Int32) -> Int32 {
  let id = self.diagram.nodes[self.heads[col]].id
  self.diagram.add_node(
    "\{id}@\{self.row}",
    label="",
    shape=Hidden,
    subgraph=self.block(),
    place=Cell(col~, row=self.row, layer=0),
  )
}

///|
/// Add a message in the next row: a link between the lifelines of sender and
/// receiver, or a text on the lifeline when both are the same participant.
fn Sequence::message(
  self : Sequence,
  line : @mermaid.Line,
) -> Unit raise @mermaid.ParseError {
  guard parse_message(line.text) is Some(message) else {
    line.error(
      "Expected a message such as `Alice->>Bob: Hello` but found `\{line.text}`.",
    )
  }
  let from = self.participant(message.from)
  let to = self.participant(message.to)
  let text = wrap_text(@mermaid.clean_label(message.text), MESSAGE_WRAP)
  let label = match self.number {
    Some(number) => {
      self.number = Some(number + self.number_step)
      "\{number}. \{text}"
    }
    None => text
  }
  self.row += 1
  if from == to {
    let id = "\{message.from}@\{self.row}"
    let place = @mermaid.Place::Cell(col=from, row=self.row, layer=0)
    ignore(
      self.diagram.add_node(
        id,
        label="↻ \{label}",
        shape=Text,
        subgraph=self.block(),
        place~,
      ),
    )
    return
  }
  self.diagram.add_edge(
    self.anchor(from),
    self.anchor(to),
    label~,
    line=message.line,
    start=message.start,
    end=message.end,
  )
  let span = (from - to).abs().to_double()
  self.reach = @cmp.maximum(
    self.reach,
    (label_width(label) + 26.0) / span - HEAD_WIDTH,
  )
}

///|
/// Handle `Note right of A: text`, `Note left of A: text` and
/// `Note over A,B: text`. The note takes the next row, in the column of its
/// participant or in the middle column of the participants it covers.
fn Sequence::note(
  self : Sequence,
  line : @mermaid.Line,
  rest : String,
) -> Unit raise @mermaid.ParseError {
  let (position, text) = split_colon(rest)
  let lower = position.to_lower()
  guard ["right of", "left of", "over"]
    .iter()
    .find_first(prefix => lower.has_prefix(prefix))
    is Some(prefix) &&
    text is Some(text) else {
    line.error(
      "Expected a note such as `Note right of Alice: text` or `Note over Alice,Bob: text`.",
    )
  }
  let columns = position[prefix.length():]
    .split(",")
    .map(name => trimmed(name))
    .filter(name => name != "")
    .map(name => self.participant(name))
    .collect()
  if columns.is_empty() {
    line.error("Expected a participant name in the note position.")
  }
  let first = columns.fold(init=columns[0], @cmp.minimum)
  let last = columns.fold(init=columns[0], @cmp.maximum)
  self.row += 1
  ignore(
    self.diagram.add_node(
      "note@\{self.row}",
      label=wrap_text(@mermaid.clean_label(text), NOTE_WRAP),
      shape=Note,
      subgraph=self.block(),
      place=Cell(col=(first + last) / 2, row=self.row, layer=1),
    ),
  )
}

///|
/// Draw the lifelines down to a row below the last statement and set the
/// grid gaps so that message labels fit between two lifelines.
fn Sequence::finish(self : Sequence) -> Unit {
  self.row += 1
  for col, head in self.heads {
    let id = self.diagram.nodes[head].id
    let end = self.diagram.add_node(
      "\{id}@end",
      label="",
      shape=Hidden,
      place=Cell(col~, row=self.row, layer=0),
    )
    self.diagram.add_edge(head, end, line=Dotted, end=NoEnd)
  }
  self.diagram.col_gap = self.reach
  self.diagram.row_gap = 34.0
}
