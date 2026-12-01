///|
using @mermaid {trimmed}

///|
fn split_keyword(text : String) -> (String, String) {
  @mermaid.split_word(text)
}

///|
fn statement_lines(source : @mermaid.Source) -> Array[@mermaid.Line] {
  source.body_lines()
}

///|
/// Remove one pair of double or single quotes around `text`.
fn unquote(text : String) -> String {
  for quote in ["\"", "'"] {
    if text.length() >= 2 &&
      text.strip_prefix(quote) is Some(rest) &&
      rest.strip_suffix(quote) is Some(inner) {
      return inner.to_owned()
    }
  }
  text
}

///|
/// Grid cell that is `along` steps along the main axis of a diagram and
/// `across` steps across it. The main axis runs left to right when
/// `horizontal` is true and top to bottom otherwise.
fn oriented_cell(
  horizontal : Bool,
  along~ : Int32,
  across~ : Int32,
  layer~ : Int32,
) -> @mermaid.Place {
  if horizontal {
    Cell(col=along, row=across, layer~)
  } else {
    Cell(col=across, row=along, layer~)
  }
}

///|
/// Free space between two grid lines that each hold a subgraph frame, so
/// that neighboring frames do not touch.
const FRAME_GAP : Double = 55.0
