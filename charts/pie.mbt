///|
priv struct Slice {
  label : String
  value : Double
}

///|
/// Radius of the pie in diagram units.
const PIE_RADIUS : Double = 144.0

///|
/// Parse a pie chart (`pie [showData] [title X]`, lines `"Label" : value`).
///
/// Slices run clockwise from 12 o'clock in source order. A slice is thicker
/// in the 3D view the larger its value is.
pub fn parse_pie(
  source : @mermaid.Source,
) -> @mermaid.Diagram raise @mermaid.ParseError {
  let diagram = @mermaid.Diagram("pie")
  diagram.title = source.title
  let mut show_data = false
  let slices : Array[Slice] = []
  for line in [source.header, ..statements(source)] {
    let text = match line.text.strip_prefix("showData") {
      Some(rest) => {
        show_data = true
        trimmed(rest)
      }
      None => line.text
    }
    match split_keyword(text) {
      ("title", rest) => diagram.title = @mermaid.clean_label(rest)
      _ => if parse_slice(line, text) is Some(slice) { slices.push(slice) }
    }
  }
  let total = slices.fold(init=0.0, (sum, slice) => sum + slice.value)
  guard total > 0.0 else {
    source.header.error(
      "A pie chart needs a slice with a value above zero, for example `\"Dogs\" : 40`.",
    )
  }
  add_slices(diagram, slices, total)
  let entries = slices.mapi((index, slice) => {
    let share = percentage(slice.value / total)
    let text = if show_data {
      "\{slice.label}  \{share} (\{format_number(slice.value)})"
    } else {
      "\{slice.label}  \{share}"
    }
    (text, index)
  })
  add_legend(diagram, entries, left=PIE_RADIUS + SPACE_5, center_y=0.0)
  diagram
}

///|
/// Read `"Label" : value`. Lines that do not start with a quoted label are
/// other statements and give `None`.
fn parse_slice(
  line : @mermaid.Line,
  text : String,
) -> Slice? raise @mermaid.ParseError {
  guard take_quoted(text) is Some((label, rest)) else { return None }
  guard rest.strip_prefix(":") is Some(number) else {
    line.error("Expected `\"Label\" : value`.")
  }
  let value = parse_number(line, number)
  if value < 0.0 {
    line.error("A slice value cannot be negative.")
  }
  Some({ label, value, })
}

///|
/// Share of the whole as text with at most one decimal, for example `12.5%`.
fn percentage(fraction : Double) -> String {
  format_number((fraction * 1000.0).round() / 10.0) + "%"
}

///|
/// Add one wedge per slice around (0, 0), and the percentage on every slice
/// that is wide enough to hold it.
fn add_slices(
  diagram : @mermaid.Diagram,
  slices : Array[Slice],
  total : Double,
) -> Unit {
  let largest = slices.fold(init=0.0, (most, slice) => {
    @cmp.maximum(most, slice.value)
  })
  let mut angle = -@math.PI / 2.0
  for index, slice in slices {
    let fraction = slice.value / total
    let sweep = 2.0 * @math.PI * fraction
    let thickness = SPACE_2 + SPACE_5 * slice.value / largest
    if slice.value > 0.0 {
      add_box(
        diagram,
        "",
        x=0.0,
        y=0.0,
        w=2.0 * PIE_RADIUS,
        h=2.0 * PIE_RADIUS,
        thickness~,
        tone=index,
        shape=Wedge(angle, angle + sweep),
      )
      |> ignore
    }
    if fraction >= 0.06 {
      let middle = angle + sweep / 2.0
      let distance = PIE_RADIUS / PHI
      add_text(
        diagram,
        percentage(fraction),
        distance * @math.cos(middle),
        distance * @math.sin(middle),
        z=thickness + SPACE_1,
      )
    }
    angle += sweep
  }
}
