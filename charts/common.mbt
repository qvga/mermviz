///|
/// Font size of node labels in diagram units.
const FONT : Double = 16.5

///|
/// Distance between the baselines of two label lines.
const LINE_PITCH : Double = 23.0

///|
/// Spacing scale shared with the layout: each step is the sum of the two
/// steps before it.
const SPACE_1 : Double = 8.0

///|
const SPACE_2 : Double = 13.0

///|
const SPACE_3 : Double = 21.0

///|
const SPACE_4 : Double = 34.0

///|
const SPACE_5 : Double = 55.0

///|
/// Golden ratio, used for the proportions of plot areas.
const PHI : Double = 1.618033988749895

///|
using @mermaid {trimmed}

///|
fn statements(source : @mermaid.Source) -> Array[@mermaid.Line] {
  source.body_lines()
}

///|
fn split_keyword(text : String) -> (String, String) {
  @mermaid.split_word(text)
}

///|
/// Read a decimal number. Raises when `text` is not a finite number.
fn parse_number(
  line : @mermaid.Line,
  text : StringView,
) -> Double raise @mermaid.ParseError {
  let text = trimmed(text)
  match @mermaid.parse_double(text) {
    Some(value) => value
    None => line.error("`\{text}` is not a number.")
  }
}

///|
/// Text of a number for labels: at most six decimals, no trailing zeros.
fn format_number(value : Double) -> String {
  @mermaid.format_number(value, decimals=6)
}

///|
/// When `text` starts with a double-quoted string, return the text inside
/// the quotes and the trimmed text after the closing quote.
fn take_quoted(text : String) -> (String, String)? {
  guard text.strip_prefix("\"") is Some(rest) else { return None }
  guard rest.split_once("\"") is Some((inside, tail)) else { return None }
  Some((@mermaid.clean_label(inside.to_owned()), trimmed(tail)))
}

///|
/// Text between the first `open` and the last `close` character.
fn between(text : String, open : String, close : String) -> String? {
  guard text.find(open) is Some(start) else { return None }
  guard text.rev_find(close) is Some(end) else { return None }
  guard end > start else { return None }
  Some(text[start + open.length():end].to_owned())
}

///|
/// Split at commas that are outside quotes, brackets and braces. Items are
/// trimmed and empty items are dropped.
fn split_list(text : String) -> Array[String] {
  let items : Array[String] = []
  let current : Array[Char] = []
  let mut depth = 0
  let mut quoted = false
  let flush = () => {
    let item = trimmed(String::from_array(current))
    if item != "" {
      items.push(item)
    }
    current.clear()
  }
  for c in text {
    if c == '"' {
      quoted = !quoted
    } else if !quoted {
      match c {
        '[' | '{' | '(' => depth += 1
        ']' | '}' | ')' => depth -= 1
        ',' if depth <= 0 => {
          flush()
          continue
        }
        _ => ()
      }
    }
    current.push(c)
  }
  flush()
  items
}

///|
/// Smallest step of the form 1, 2, 2.5 or 5 times a power of ten that
/// divides `range` into at most five intervals.
fn nice_step(range : Double) -> Double {
  let raw = range / 5.0
  let magnitude = @math.pow(10.0, @math.log10(raw).floor())
  let candidates = [1.0, 2.0, 2.5, 5.0, 10.0]
  for factor in candidates {
    if factor * magnitude >= raw * (1.0 - 1.0e-9) {
      return factor * magnitude
    }
  }
  10.0 * magnitude
}

///|
/// Multiples of `step` from `low` to `high`, both ends included when they
/// are multiples.
fn ticks_between(low : Double, high : Double, step : Double) -> Array[Double] {
  let first = (low / step - 1.0e-9).ceil().to_int()
  let last = (high / step + 1.0e-9).floor().to_int()
  Array::makei(@cmp.maximum(0, last - first + 1), i => {
    (first + i).to_double() * step
  })
}

///|
/// Width of the widest line of `label` at the node font size.
fn text_width(label : String) -> Double {
  label
  .split("\n")
  .fold(init=0.0, (widest, line) => {
    @cmp.maximum(widest, @mermaid.estimate_text_width(line.to_owned(), FONT))
  })
}

///|
/// Which point of a text the given x coordinate refers to.
priv enum Align {
  Center
  Left
  Right
}

///|
/// Add a label without a box. `x` is the left edge, center or right edge of
/// the text according to `align`; `y` is its vertical center. An empty
/// label adds nothing.
fn add_text(
  diagram : @mermaid.Diagram,
  label : String,
  x : Double,
  y : Double,
  z~ : Double = 0.0,
  align~ : Align = Center,
) -> Unit {
  if label == "" {
    return
  }
  let id = "text\{diagram.nodes.length()}"
  diagram.add_node(
    id,
    label~,
    shape=Text,
    place=At(x~, y~, z~, w=0.0, h=0.0),
    align=match align {
      Center => @mermaid.Align::Center
      Left => Start
      Right => End
    },
  )
  |> ignore
}

///|
/// Add an invisible point that links can start or end at.
fn add_anchor(
  diagram : @mermaid.Diagram,
  x : Double,
  y : Double,
  z~ : Double = 0.0,
) -> Int32 {
  let id = "anchor\{diagram.nodes.length()}"
  diagram.add_node(
    id,
    label="",
    shape=Hidden,
    place=At(x~, y~, z~, w=0.0, h=0.0),
  )
}

///|
/// Extrusion depth that the renderer uses for a node without `thickness`.
const DEFAULT_THICKNESS : Double = 13.0

///|
/// Add a box with its center at (`x`, `y`) and return its node index.
/// `floor` is the height of its back face in the 3D view, so boxes of
/// different `thickness` stand on the same plane.
fn add_box(
  diagram : @mermaid.Diagram,
  label : String,
  x~ : Double,
  y~ : Double,
  w~ : Double,
  h~ : Double,
  floor~ : Double = 0.0,
  thickness~ : Double = DEFAULT_THICKNESS,
  tone~ : Int32 = -1,
  shape~ : @mermaid.Shape = Rect,
) -> Int32 {
  let id = "box\{diagram.nodes.length()}"
  diagram.add_node(
    id,
    label~,
    shape~,
    place=At(x~, y~, z=floor + thickness / 2.0, w~, h~),
    thickness~,
    tone~,
  )
}

///|
/// Add a plain line (no arrow head) between two nodes.
fn add_line(
  diagram : @mermaid.Diagram,
  from : Int32,
  to : Int32,
  line~ : @mermaid.LineStyle = Solid,
  tone~ : Int32 = -1,
) -> Unit {
  diagram.add_edge(from, to, line~, end=NoEnd, tone~)
}

///|
/// Add a straight line between two points.
fn add_segment(
  diagram : @mermaid.Diagram,
  from : (Double, Double),
  to : (Double, Double),
  line~ : @mermaid.LineStyle = Solid,
) -> Unit {
  let start = add_anchor(diagram, from.0, from.1)
  let end = add_anchor(diagram, to.0, to.1)
  add_line(diagram, start, end, line~)
}

///|
/// Add a closed outline through `points`.
fn add_polygon(
  diagram : @mermaid.Diagram,
  points : Array[(Double, Double)],
  z~ : Double = 0.0,
  line~ : @mermaid.LineStyle = Solid,
  tone~ : Int32 = -1,
) -> Unit {
  let corners = points.map(point => add_anchor(diagram, point.0, point.1, z~))
  for index, corner in corners {
    add_line(
      diagram,
      corner,
      corners[(index + 1) % corners.length()],
      line~,
      tone~,
    )
  }
}

///|
/// Add a legend: one row per entry with a color swatch of the entry tone and
/// its text. `left` is the left edge and `center_y` the vertical center of
/// the block of rows.
fn add_legend(
  diagram : @mermaid.Diagram,
  entries : Array[(String, Int32)],
  left~ : Double,
  center_y~ : Double,
) -> Unit {
  let pitch = SPACE_4
  let top = center_y - pitch * (entries.length() - 1).to_double() / 2.0
  for row, entry in entries {
    let y = top + pitch * row.to_double()
    add_box(
      diagram,
      "",
      x=left + SPACE_2 / 2.0,
      y~,
      w=SPACE_2,
      h=SPACE_2,
      tone=entry.1,
    )
    |> ignore
    add_text(diagram, entry.0, left + SPACE_2 + SPACE_1, y, align=Left)
  }
}
