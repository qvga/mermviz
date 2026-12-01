///|
priv struct RadarAxis {
  id : String
  label : String
}

///|
priv struct RadarCurve {
  label : String
  values : Array[Double]
}

///|
/// Distance from the center to the tip of an axis.
const RADAR_RADIUS : Double = 200.0

///|
/// Number of straight pieces that approximate a graticule circle.
const RING_SEGMENTS : Int32 = 32

///|
/// Parse a radar chart (`radar-beta`).
///
/// The axes are spokes from the center, the graticule is a set of rings,
/// and every curve is a closed outline. Curves are stacked toward the
/// viewer in the 3D view, the first curve at the back.
pub fn parse_radar(
  source : @mermaid.Source,
) -> @mermaid.Diagram raise @mermaid.ParseError {
  let diagram = @mermaid.Diagram("radar")
  diagram.title = source.title
  let axes : Array[RadarAxis] = []
  let curves : Array[RadarCurve] = []
  let mut low = 0.0
  let mut high : Double? = None
  let mut ticks = 5
  let mut polygon = false
  let mut show_legend = true
  for line in statements(source) {
    let (keyword, rest) = split_keyword(line.text)
    match keyword {
      "title" => diagram.title = @mermaid.clean_label(rest)
      "axis" => axes.append(split_list(rest).map(parse_radar_axis))
      "curve" =>
        for item in split_list(rest) {
          curves.push(parse_radar_curve(line, item, axes))
        }
      "min" => low = parse_number(line, rest)
      "max" => high = Some(parse_number(line, rest))
      "ticks" => ticks = @cmp.maximum(1, parse_number(line, rest).to_int())
      "graticule" => polygon = rest == "polygon"
      "showLegend" => show_legend = rest != "false"
      _ => ()
    }
  }
  if axes.is_empty() {
    return diagram
  }
  let largest = curves.fold(init=low, (most, curve) => {
    curve.values.fold(init=most, @cmp.maximum)
  })
  let high = match high {
    Some(high) if high > low => high
    _ => if largest > low { largest } else { low + 1.0 }
  }
  let count = axes.length()
  // Point at `share` of the radius on the axis with index `axis`. The first
  // axis points up and the others follow clockwise.
  let spoke = (axis : Double, share : Double) => {
    let angle = 2.0 * @math.PI * axis / count.to_double() - @math.PI / 2.0
    let radius = RADAR_RADIUS * share
    (radius * @math.cos(angle), radius * @math.sin(angle))
  }
  let ring_points = if polygon { count } else { RING_SEGMENTS }
  for ring in 1..<=ticks {
    let share = ring.to_double() / ticks.to_double()
    add_polygon(
      diagram,
      Array::makei(ring_points, index => {
        spoke(
          index.to_double() * count.to_double() / ring_points.to_double(),
          share,
        )
      }),
      line=Dotted,
    )
  }
  let right_edge = add_radar_axes(diagram, axes, spoke)
  for index, curve in curves {
    add_polygon(
      diagram,
      curve.values.mapi((axis, value) => {
        let share = (value - low) / (high - low)
        spoke(axis.to_double(), @cmp.minimum(1.0, @cmp.maximum(0.0, share)))
      }),
      z=SPACE_3 * (index + 1).to_double(),
      line=Thick,
      tone=index,
    )
  }
  if show_legend {
    add_legend(
      diagram,
      curves.mapi((index, curve) => (curve.label, index)),
      left=right_edge + SPACE_4,
      center_y=0.0,
    )
  }
  diagram
}

///|
/// Read an axis item: `id["Label"]` or `id`.
fn parse_radar_axis(item : String) -> RadarAxis {
  match item.find("[") {
    Some(open) =>
      {
        id: trimmed(item[:open]),
        label: @mermaid.clean_label(between(item, "[", "]").unwrap_or("")),
      }
    None => { id: item, label: item, }
  }
}

///|
/// Read a curve item: `id["Label"]{1, 2, 3}` with one value per axis in
/// axis order, or `id{ a: 1, b: 2 }` with a value per axis id.
fn parse_radar_curve(
  line : @mermaid.Line,
  item : String,
  axes : Array[RadarAxis],
) -> RadarCurve raise @mermaid.ParseError {
  guard item.find("{") is Some(brace) && between(item, "{", "}") is Some(list) else {
    line.error("Expected `curve id{1, 2, 3}` with the values in braces.")
  }
  let head = parse_radar_axis(trimmed(item[:brace]))
  let entries = split_list(list)
  let values = if entries.all(entry => entry.contains(":")) {
    let pairs : Array[(String, Double)] = []
    for entry in entries {
      if entry.split_once(":") is Some((axis, value)) {
        let key = trimmed(axis)
        let num = parse_number(line, value)
        match pairs.search_by(pair => pair.0 == key) {
          Some(i) => pairs[i] = (key, num)
          None => pairs.push((key, num))
        }
      }
    }
    axes.map(axis => {
      match pairs.search_by(pair => pair.0 == axis.id) {
        Some(i) => pairs[i].1
        None =>
          line.error("Curve `\{head.id}` has no value for axis `\{axis.id}`.")
      }
    })
  } else {
    entries.map(entry => parse_number(line, entry))
  }
  if values.length() != axes.length() {
    line.error(
      "Curve `\{head.id}` has \{values.length()} values, but the chart has \{axes.length()} axes. Declare the axes before the curves.",
    )
  }
  { label: head.label, values, }
}

///|
/// Draw a spoke and a label per axis. Returns the x coordinate of the right
/// edge of the labels, so that a legend can be placed clear of them.
fn add_radar_axes(
  diagram : @mermaid.Diagram,
  axes : Array[RadarAxis],
  spoke : (Double, Double) -> (Double, Double),
) -> Double {
  let center = add_anchor(diagram, 0.0, 0.0)
  let mut right_edge = RADAR_RADIUS
  for index, axis in axes {
    let (x, y) = spoke(index.to_double(), 1.0)
    add_line(diagram, center, add_anchor(diagram, x, y))
    // Move the label outward from the tip by its own half size in the
    // direction of the spoke, so that it does not cover the tip.
    let half = text_width(axis.label) / 2.0
    let label_x = x / RADAR_RADIUS * (RADAR_RADIUS + SPACE_2 + half)
    let label_y = y / RADAR_RADIUS * (RADAR_RADIUS + SPACE_3)
    add_text(diagram, axis.label, label_x, label_y)
    right_edge = @cmp.maximum(right_edge, label_x + half)
  }
  right_edge
}
