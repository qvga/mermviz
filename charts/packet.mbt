///|
priv struct Field {
  /// First and last bit, both included.
  start : Int32
  end : Int32
  label : String
}

///|
const BITS_PER_ROW : Int32 = 32

///|
/// Width of one bit. It is wide enough for a three-letter flag name or a
/// three-digit bit number, which makes a full row 1088 units wide.
const BIT_WIDTH : Double = 34.0

///|
const FIELD_HEIGHT : Double = 34.0

///|
/// Distance between rows: the field, the bit numbers above it and a gap.
const PACKET_ROW : Double = 68.0

///|
/// Parse a packet diagram (`packet-beta`).
///
/// A row holds 32 bits. A field that crosses the end of a row is drawn as
/// one box per row. The fields are flat tiles of two alternating depths in
/// the 3D view.
pub fn parse_packet(
  source : @mermaid.Source,
) -> @mermaid.Diagram raise @mermaid.ParseError {
  let diagram = @mermaid.Diagram("packet")
  diagram.title = source.title
  let mut next_bit = 0
  let mut count = 0
  for line in statements(source) {
    if split_keyword(line.text) is ("title", rest) {
      diagram.title = @mermaid.clean_label(rest)
    } else if parse_field(line, next_bit) is Some(field) {
      add_field(diagram, field, count)
      next_bit = field.end + 1
      count += 1
    }
  }
  diagram
}

///|
/// Read `start-end: "Label"`, `bit: "Label"` or `+count: "Label"`, where the
/// last form starts at `next_bit`. Lines that do not start with a digit or
/// `+` are other statements and give `None`.
fn parse_field(
  line : @mermaid.Line,
  next_bit : Int32,
) -> Field? raise @mermaid.ParseError {
  guard line.text.get_char(0) is Some('0'..<='9' | '+') else { return None }
  guard line.text.split_once(":") is Some((bits, label)) else {
    line.error("Expected `start-end: \"Label\"`.")
  }
  let bit = (text : StringView) => {
    let value = parse_number(line, text)
    if value != value.floor() || value < 0.0 {
      line.error("`\{trimmed(text)}` is not a whole bit number.")
    }
    value.to_int()
  }
  let (start, end) = match (bits.strip_prefix("+"), bits.split_once("-")) {
    (Some(length), _) => (next_bit, next_bit + bit(length) - 1)
    (None, Some((start, end))) => (bit(start), bit(end))
    (None, None) => (bit(bits), bit(bits))
  }
  if end < start {
    line.error("A field must hold at least one bit.")
  }
  if start < next_bit {
    line.error(
      "This field starts at bit \{start}, but the field before it ends at bit \{next_bit - 1}.",
    )
  }
  Some({ start, end, label: @mermaid.clean_label(label.to_owned()), })
}

///|
/// Add one box per row that `field` covers, with its first and last bit
/// number above each box.
fn add_field(diagram : @mermaid.Diagram, field : Field, index : Int32) -> Unit {
  for row in (field.start / BITS_PER_ROW)..<=(field.end / BITS_PER_ROW) {
    let first = @cmp.maximum(field.start, row * BITS_PER_ROW)
    let last = @cmp.minimum(field.end, (row + 1) * BITS_PER_ROW - 1)
    // Left edge of a bit cell in this row.
    let left_of = (bit : Int32) => {
      (bit - row * BITS_PER_ROW).to_double() * BIT_WIDTH
    }
    let y = row.to_double() * PACKET_ROW
    add_box(
      diagram,
      field.label,
      x=(left_of(first) + left_of(last + 1)) / 2.0,
      y~,
      w=left_of(last + 1) - left_of(first),
      h=FIELD_HEIGHT,
      thickness=if index % 2 == 0 { SPACE_2 } else { SPACE_1 },
      tone=index,
    )
    |> ignore
    let numbers_y = y - FIELD_HEIGHT / 2.0 - LINE_PITCH / 2.0
    add_text(diagram, "\{first}", left_of(first) + BIT_WIDTH / 2.0, numbers_y)
    if last > first {
      add_text(diagram, "\{last}", left_of(last) + BIT_WIDTH / 2.0, numbers_y)
    }
  }
}
