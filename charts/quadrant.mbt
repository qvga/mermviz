///|
/// Side length of one quadrant tile.
const QUADRANT_SIDE : Double = 233.0

///|
priv struct QuadrantPoint {
  name : String
  x : Double
  y : Double
}

///|
/// Parse a quadrant chart (`quadrantChart`).
///
/// The four quadrants are flat tiles; the points float above them in the
/// 3D view.
pub fn parse_quadrant(
  source : @mermaid.Source,
) -> @mermaid.Diagram raise @mermaid.ParseError {
  let diagram = @mermaid.Diagram("quadrantChart")
  diagram.title = source.title
  // Quadrant texts in the order 1 (top right), 2, 3, 4.
  let quadrants = ["", "", "", ""]
  let mut x_axis = ("", "")
  let mut y_axis = ("", "")
  let points : Array[QuadrantPoint] = []
  for line in statements(source) {
    let (keyword, rest) = split_keyword(line.text)
    match keyword {
      "title" => diagram.title = @mermaid.clean_label(rest)
      "x-axis" => x_axis = parse_axis_ends(rest)
      "y-axis" => y_axis = parse_axis_ends(rest)
      "quadrant-1" => quadrants[0] = @mermaid.clean_label(rest)
      "quadrant-2" => quadrants[1] = @mermaid.clean_label(rest)
      "quadrant-3" => quadrants[2] = @mermaid.clean_label(rest)
      "quadrant-4" => quadrants[3] = @mermaid.clean_label(rest)
      "classDef" => ()
      _ => if parse_quadrant_point(line) is Some(point) { points.push(point) }
    }
  }
  add_quadrant_tiles(diagram, quadrants)
  add_quadrant_axis_labels(diagram, x_axis, y_axis)
  let side = 2.0 * QUADRANT_SIDE
  for point in points {
    let x = point.x * side
    let y = (1.0 - point.y) * side
    add_box(
      diagram,
      "",
      x~,
      y~,
      w=SPACE_2,
      h=SPACE_2,
      floor=SPACE_4,
      tone=4,
      shape=Circle,
    )
    |> ignore
    add_text(diagram, point.name, x, y + SPACE_3, z=SPACE_4)
  }
  diagram
}

///|
/// Read `Low --> High` into its two texts; the second one may be missing.
fn parse_axis_ends(rest : String) -> (String, String) {
  match rest.split_once("-->") {
    Some((low, high)) =>
      (
        @mermaid.clean_label(low.to_owned()),
        @mermaid.clean_label(high.to_owned()),
      )
    None => (@mermaid.clean_label(rest), "")
  }
}

///|
/// Read `Name: [x, y]`, optionally with `:::class` after the name and with
/// styling after the closing bracket. Other lines give `None`.
fn parse_quadrant_point(
  line : @mermaid.Line,
) -> QuadrantPoint? raise @mermaid.ParseError {
  let text = line.text
  guard text.find("[") is Some(open) else { return None }
  guard text[:open].trim_end(chars=" \t").strip_suffix(":") is Some(head) else {
    return None
  }
  guard text[open:].find("]") is Some(length) else {
    line.error("Expected `Name: [x, y]` with a closing bracket.")
  }
  let coordinates = split_list(text[open + 1:open + length].to_owned())
  guard coordinates is [x, y] else {
    line.error("A point needs two values, for example `Name: [0.3, 0.6]`.")
  }
  let x = parse_number(line, x)
  let y = parse_number(line, y)
  if x < 0.0 || x > 1.0 || y < 0.0 || y > 1.0 {
    line.error("Point values must be between 0 and 1.")
  }
  let name = match head.find(":::") {
    Some(class_at) => head[:class_at]
    None => head
  }
  Some({ name: @mermaid.clean_label(name.to_owned()), x, y, })
}

///|
/// Add the four tiles and their texts. Each text stands at the top of its
/// tile so that it stays clear of most points.
fn add_quadrant_tiles(
  diagram : @mermaid.Diagram,
  quadrants : Array[String],
) -> Unit {
  let near = QUADRANT_SIDE / 2.0
  let far = QUADRANT_SIDE * 1.5
  let centers = [(far, near), (near, near), (near, far), (far, far)]
  for index, center in centers {
    add_box(
      diagram,
      "",
      x=center.0,
      y=center.1,
      w=QUADRANT_SIDE,
      h=QUADRANT_SIDE,
      thickness=SPACE_1,
      tone=index,
    )
    |> ignore
    if quadrants[index] != "" {
      add_text(
        diagram,
        quadrants[index],
        center.0,
        center.1 - near + SPACE_3,
        z=SPACE_2,
      )
    }
  }
}

///|
/// Add the axis texts: the x axis below the tiles, the y axis left of them.
/// With two texts each one is centered on its half of the axis.
fn add_quadrant_axis_labels(
  diagram : @mermaid.Diagram,
  x_axis : (String, String),
  y_axis : (String, String),
) -> Unit {
  let side = 2.0 * QUADRANT_SIDE
  let below = side + SPACE_3
  let (x_low, x_high) = x_axis
  if x_high == "" {
    add_text(diagram, x_low, side / 2.0, below)
  } else {
    add_text(diagram, x_low, side / 4.0, below)
    add_text(diagram, x_high, side * 0.75, below)
  }
  let (y_low, y_high) = y_axis
  if y_high == "" {
    add_text(diagram, y_low, -SPACE_2, side / 2.0, align=Right)
  } else {
    add_text(diagram, y_low, -SPACE_2, side * 0.75, align=Right)
    add_text(diagram, y_high, -SPACE_2, side / 4.0, align=Right)
  }
}
