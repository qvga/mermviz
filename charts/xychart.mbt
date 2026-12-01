///|
priv enum SeriesKind {
  Bar
  Line
}

///|
priv struct Series {
  kind : SeriesKind
  name : String
  values : Array[Double]
}

///|
priv struct Axis {
  mut title : String
  mut categories : Array[String]
  /// Lowest and highest value when the axis declares `low --> high`.
  mut range : (Double, Double)?
}

///|
/// Plot area: x from 0 to `PLOT_WIDTH`, y from 0 (top) to `PLOT_HEIGHT`.
const PLOT_WIDTH : Double = 550.0

///|
const PLOT_HEIGHT : Double = 340.0

///|
/// Maps band positions and data values to plot coordinates for a vertical
/// or a horizontal chart.
priv struct Frame {
  horizontal : Bool
  low : Double
  high : Double
  bands : Int32
}

///|
/// Length of the axis that holds the categories.
fn Frame::category_length(self : Frame) -> Double {
  if self.horizontal {
    PLOT_HEIGHT
  } else {
    PLOT_WIDTH
  }
}

///|
/// Width of the slot of one category.
fn Frame::band(self : Frame) -> Double {
  self.category_length() / self.bands.to_double()
}

///|
/// Plot coordinates of `value` at distance `along` on the category axis.
/// Values outside the axis range are moved to its nearest end.
fn Frame::point(
  self : Frame,
  along : Double,
  value : Double,
) -> (Double, Double) {
  let clamped = @cmp.minimum(self.high, @cmp.maximum(self.low, value))
  let share = (clamped - self.low) / (self.high - self.low)
  if self.horizontal {
    (share * PLOT_WIDTH, along)
  } else {
    (along, PLOT_HEIGHT * (1.0 - share))
  }
}

///|
/// Parse an XY chart (`xychart-beta [horizontal]`) with any number of `bar`
/// and `line` series.
///
/// Bar series stand on the chart plane, one step further forward per
/// series; line series float in front of the bars in the 3D view.
pub fn parse_xychart(
  source : @mermaid.Source,
) -> @mermaid.Diagram raise @mermaid.ParseError {
  let diagram = @mermaid.Diagram("xychart")
  diagram.title = source.title
  let x_axis = Axis::{ title: "", categories: [], range: None, }
  let y_axis = Axis::{ title: "", categories: [], range: None, }
  let series : Array[Series] = []
  for line in statements(source) {
    let (keyword, rest) = split_keyword(line.text)
    match keyword {
      "title" => diagram.title = @mermaid.clean_label(rest)
      "x-axis" => parse_axis(line, rest, x_axis)
      "y-axis" => parse_axis(line, rest, y_axis)
      "bar" => series.push(parse_series(line, rest, Bar))
      "line" => series.push(parse_series(line, rest, Line))
      _ => ()
    }
  }
  let bands = series.fold(init=x_axis.categories.length(), (most, one) => {
    @cmp.maximum(most, one.values.length())
  })
  if bands == 0 {
    return diagram
  }
  let (low, high, step) = value_scale(y_axis.range, series)
  let frame = Frame::{
    horizontal: source.header.text.contains("horizontal"),
    low,
    high,
    bands,
  }
  add_value_axis(diagram, frame, ticks_between(low, high, step))
  add_category_axis(diagram, frame, category_labels(x_axis, bands))
  add_axis_titles(diagram, frame, x_axis.title, y_axis.title)
  add_bars(diagram, frame, series)
  add_line_series(diagram, frame, series)
  let named : Array[(String, Int32)] = []
  for index, one in series {
    if one.name != "" {
      named.push((one.name, index))
    }
  }
  add_legend(
    diagram,
    named,
    left=PLOT_WIDTH + SPACE_4,
    center_y=PLOT_HEIGHT / 2.0,
  )
  diagram
}

///|
/// Read the text after `x-axis` / `y-axis`: an optional title followed by
/// `[a, b, c]` categories or by a `low --> high` range.
fn parse_axis(
  line : @mermaid.Line,
  rest : String,
  axis : Axis,
) -> Unit raise @mermaid.ParseError {
  let (quoted, tail) = match take_quoted(rest) {
    Some((title, tail)) => (Some(title), tail)
    None => (None, rest)
  }
  let plain_title = match (tail.find("["), tail.find("-->")) {
    (Some(open), _) => {
      axis.categories = split_list(between(tail, "[", "]").unwrap_or("")).map(
        @mermaid.clean_label,
      )
      tail[:open].to_owned()
    }
    (None, Some(arrow)) => {
      let left = trimmed(tail[:arrow])
      let (title, low) = match left.rev_split_once(" ") {
        Some((title, low)) => (title.to_owned(), low.to_owned())
        None => ("", left)
      }
      let low = parse_number(line, low)
      let high = parse_number(line, tail[arrow + 3:])
      if low >= high {
        line.error("An axis range must go from a lower to a higher value.")
      }
      axis.range = Some((low, high))
      title
    }
    (None, None) => tail
  }
  axis.title = quoted.unwrap_or(@mermaid.clean_label(plain_title))
}

///|
/// Read the text after `bar` / `line`: an optional quoted name and the
/// values in square brackets.
fn parse_series(
  line : @mermaid.Line,
  rest : String,
  kind : SeriesKind,
) -> Series raise @mermaid.ParseError {
  let (name, tail) = take_quoted(rest).unwrap_or(("", rest))
  guard between(tail, "[", "]") is Some(list) else {
    line.error(
      "Expected a list of numbers in square brackets, for example `[1, 2, 3]`.",
    )
  }
  let values = split_list(list).map(item => parse_number(line, item))
  { kind, name, values, }
}

///|
/// Lowest value, highest value and tick step of the value axis. Without a
/// declared range, the range covers all data and zero and ends on ticks.
fn value_scale(
  declared : (Double, Double)?,
  series : Array[Series],
) -> (Double, Double, Double) {
  if declared is Some((low, high)) {
    return (low, high, nice_step(high - low))
  }
  let values = series.map(one => one.values).flatten()
  let low = values.fold(init=0.0, @cmp.minimum)
  let high = values.fold(init=0.0, @cmp.maximum)
  let high = if high == low { low + 1.0 } else { high }
  let step = nice_step(high - low)
  ((low / step).floor() * step, (high / step).ceil() * step, step)
}

///|
/// One label per band: the declared categories, the values of a numeric
/// x range spread evenly over the bands, or the numbers 1, 2, 3 ...
fn category_labels(axis : Axis, bands : Int32) -> Array[String] {
  Array::makei(bands, index => {
    match (axis.categories.get(index), axis.range) {
      (Some(name), _) => name
      (None, Some((low, high))) if axis.categories.is_empty() => {
        let share = if bands > 1 {
          index.to_double() / (bands - 1).to_double()
        } else {
          0.0
        }
        format_number(low + (high - low) * share)
      }
      (None, _) => if axis.categories.is_empty() { "\{index + 1}" } else { "" }
    }
  })
}

///|
/// Draw the value axis with a tick label and a grid line per tick. The grid
/// line at zero is solid, the others are dotted.
fn add_value_axis(
  diagram : @mermaid.Diagram,
  frame : Frame,
  ticks : Array[Double],
) -> Unit {
  let length = frame.category_length()
  // A horizontal chart has its value axis at the bottom edge.
  let axis_at = if frame.horizontal { length } else { 0.0 }
  add_segment(
    diagram,
    frame.point(axis_at, frame.low),
    frame.point(axis_at, frame.high),
  )
  for tick in ticks {
    let (x, y) = frame.point(axis_at, tick)
    if frame.horizontal {
      add_text(diagram, format_number(tick), x, y + SPACE_3)
    } else {
      add_text(diagram, format_number(tick), x - SPACE_1, y, align=Right)
    }
    if tick != frame.low {
      add_segment(
        diagram,
        frame.point(0.0, tick),
        frame.point(length, tick),
        line=if tick == 0.0 { Solid } else { Dotted },
      )
    }
  }
}

///|
/// Draw the category axis and its labels. When the labels of a vertical
/// chart are wider than a band, only every n-th label is shown.
fn add_category_axis(
  diagram : @mermaid.Diagram,
  frame : Frame,
  labels : Array[String],
) -> Unit {
  add_segment(
    diagram,
    frame.point(0.0, frame.low),
    frame.point(frame.category_length(), frame.low),
  )
  let widest = labels.fold(init=0.0, (most, label) => {
    @cmp.maximum(most, text_width(label))
  })
  let every = if frame.horizontal {
    1
  } else {
    @cmp.maximum(1, ((widest + SPACE_1) / frame.band()).ceil().to_int())
  }
  for index, label in labels {
    if label == "" || index % every != 0 {
      continue
    }
    let center = (index.to_double() + 0.5) * frame.band()
    if frame.horizontal {
      add_text(diagram, label, -SPACE_1, center, align=Right)
    } else {
      add_text(diagram, label, center, PLOT_HEIGHT + SPACE_3)
    }
  }
}

///|
/// Put the title of the axis that runs left to right below the plot, and
/// the title of the axis that runs bottom to top above its upper end.
fn add_axis_titles(
  diagram : @mermaid.Diagram,
  frame : Frame,
  x_title : String,
  y_title : String,
) -> Unit {
  let (below, above) = if frame.horizontal {
    (y_title, x_title)
  } else {
    (x_title, y_title)
  }
  if below != "" {
    add_text(diagram, below, PLOT_WIDTH / 2.0, PLOT_HEIGHT + SPACE_5)
  }
  if above != "" {
    add_text(diagram, above, 0.0, -SPACE_4)
  }
}

///|
/// Draw the bar series. The bars of one category stand side by side, and
/// each series stands one step further forward in the 3D view.
fn add_bars(
  diagram : @mermaid.Diagram,
  frame : Frame,
  series : Array[Series],
) -> Unit {
  let bar_series = series.filter(one => one.kind is Bar).length()
  let group = frame.band() / PHI
  let breadth = group / bar_series.to_double()
  let mut slot = 0
  for tone, one in series {
    guard one.kind is Bar else { continue }
    for index, value in one.values {
      let along = (index.to_double() + 0.5) * frame.band() -
        group / 2.0 +
        (slot.to_double() + 0.5) * breadth
      let (x0, y0) = frame.point(along, 0.0)
      let (x1, y1) = frame.point(along, value)
      // A bar without length keeps a hairline so that its size is not
      // replaced by the label size.
      let length = @cmp.maximum(1.0, (x1 - x0).abs() + (y1 - y0).abs())
      let (w, h) = if frame.horizontal {
        (length, breadth)
      } else {
        (breadth, length)
      }
      add_box(
        diagram,
        "",
        x=(x0 + x1) / 2.0,
        y=(y0 + y1) / 2.0,
        w~,
        h~,
        floor=SPACE_2 * slot.to_double(),
        thickness=SPACE_4,
        tone~,
      )
      |> ignore
    }
    slot += 1
  }
}

///|
/// Draw the line series: a small circle per value, joined by straight
/// lines. Each series floats further in front of the bars in the 3D view.
fn add_line_series(
  diagram : @mermaid.Diagram,
  frame : Frame,
  series : Array[Series],
) -> Unit {
  let mut floor = 2.0 * SPACE_5
  for tone, one in series {
    guard one.kind is Line else { continue }
    let points = one.values.mapi((index, value) => {
      let (x, y) = frame.point((index.to_double() + 0.5) * frame.band(), value)
      add_box(
        diagram,
        "",
        x~,
        y~,
        w=SPACE_2,
        h=SPACE_2,
        floor~,
        thickness=SPACE_1,
        tone~,
        shape=Circle,
      )
    })
    for index in 1..<points.length() {
      add_line(diagram, points[index - 1], points[index], tone~)
    }
    floor += SPACE_3
  }
}
