///|
/// Node silhouette as a closed polygon centered on the origin, plus extra
/// lines drawn on the face (the rim of a cylinder, the bars of a subroutine).
pub(all) struct Outline {
  points : Array[Point]
  decor : Array[Array[Point]]
}

///|
/// Size of a node that holds text of `text_w` x `text_h` diagram units.
/// Box shapes are widened to the golden aspect (width = PHI x height) when
/// the text is narrower than that; longer text keeps its own width.
pub fn node_size(
  shape : @mermaid.Shape,
  text_w : Double,
  text_h : Double,
) -> Point {
  let h = text_h + 2.0 * SPACE_2
  let w = @cmp.maximum(text_w + 2.0 * SPACE_3, h * PHI)
  let diagonal = (text_w * text_w + text_h * text_h).sqrt()
  let (w, h) = match shape {
    Rect | Rounded | Note => (w, h)
    Subroutine => (w + SPACE_3, h)
    Stadium | Asymmetric => (w + h / PHI / PHI, h)
    Cylinder => (w, h + SPACE_3)
    Circle => (diagonal + SPACE_3, diagonal + SPACE_3)
    DoubleCircle => (diagonal + SPACE_4, diagonal + SPACE_4)
    Diamond => {
      // The text box touches the diamond sides when tw / w + th / h = 1.
      // With w = PHI * h that gives h = tw / PHI + th.
      let h = text_w / PHI + text_h + SPACE_3
      (h * PHI, h)
    }
    Hexagon => (w + h / 2.0, h)
    Parallelogram | ParallelogramAlt | Trapezoid | TrapezoidAlt =>
      (w + h / PHI, h)
    Text => (text_w + SPACE_1, text_h + SPACE_1 / 2.0)
    Dot => (SPACE_3, SPACE_3)
    Hidden | Wedge(_, _) => (0.0, 0.0)
  }
  { x: w, y: h, }
}

///|
/// Points on an ellipse arc from angle `from` to `to` (radians, clockwise on
/// screen because y points down), both ends included.
fn arc(
  cx : Double,
  cy : Double,
  rx : Double,
  ry : Double,
  from : Double,
  to : Double,
  segments : Int32,
) -> Array[Point] {
  Array::makei(segments + 1, i => {
    let angle = from + (to - from) * i.to_double() / segments.to_double()
    { x: cx + rx * @math.cos(angle), y: cy + ry * @math.sin(angle), }
  })
}

///|
fn rounded_rect(w : Double, h : Double, radius : Double) -> Array[Point] {
  let r = @cmp.minimum(radius, @cmp.minimum(w, h) / 2.0)
  let x = w / 2.0 - r
  let y = h / 2.0 - r
  let quarter = @math.PI / 2.0
  let segments = if r > 8.0 { 8 } else { 3 }
  [
    ..arc(x, -y, r, r, -quarter, 0.0, segments),
    ..arc(x, y, r, r, 0.0, quarter, segments),
    ..arc(-x, y, r, r, quarter, 2.0 * quarter, segments),
    ..arc(-x, -y, r, r, 2.0 * quarter, 3.0 * quarter, segments),
  ]
}

///|
/// Outline of `shape` for a node of size `w` x `h`. Points run clockwise on
/// screen (y down).
pub fn outline(shape : @mermaid.Shape, w : Double, h : Double) -> Outline {
  let l = -w / 2.0
  let r = w / 2.0
  let t = -h / 2.0
  let b = h / 2.0
  let slant = h / PHI / PHI
  let full = 2.0 * @math.PI
  let polygon = (coordinates : Array[(Double, Double)]) => {
    coordinates.map(c => Point::{ x: c.0, y: c.1, })
  }
  match shape {
    Rect | Text => { points: rounded_rect(w, h, SPACE_1), decor: [], }
    Note => { points: rounded_rect(w, h, SPACE_1 / PHI), decor: [], }
    Hidden => { points: [], decor: [], }
    Dot =>
      { points: arc(0.0, 0.0, r, b, 0.0, full, 24)[1:].to_owned(), decor: [], }
    Wedge(from, to) =>
      if to - from >= full - 1.0e-6 {
        {
          points: arc(0.0, 0.0, r, b, 0.0, full, 64)[1:].to_owned(),
          decor: [],
        }
      } else {
        let steps = @cmp.maximum(2, ((to - from) / full * 64.0).ceil().to_int())
        {
          points: [{ x: 0.0, y: 0.0, }, ..arc(0.0, 0.0, r, b, from, to, steps)],
          decor: [],
        }
      }
    Rounded => { points: rounded_rect(w, h, SPACE_2), decor: [], }
    Stadium => { points: rounded_rect(w, h, h / 2.0), decor: [], }
    Subroutine => {
      let bar = (x : Double) => polygon([(x, t), (x, b)])
      let inset = SPACE_1
      {
        points: rounded_rect(w, h, SPACE_1 / PHI),
        decor: [bar(l + inset), bar(r - inset)],
      }
    }
    Cylinder => {
      let ry = SPACE_1
      {
        points: [
          ..arc(0.0, t + ry, r, ry, @math.PI, full, 16),
          ..arc(0.0, b - ry, r, ry, 0.0, @math.PI, 16),
        ],
        decor: [arc(0.0, t + ry, r, ry, 0.0, @math.PI, 16)],
      }
    }
    Circle =>
      { points: arc(0.0, 0.0, r, b, 0.0, full, 40)[1:].to_owned(), decor: [], }
    DoubleCircle =>
      {
        points: arc(0.0, 0.0, r, b, 0.0, full, 40)[1:].to_owned(),
        decor: [arc(0.0, 0.0, r - 5.0, b - 5.0, 0.0, full, 40)],
      }
    Diamond =>
      { points: polygon([(0.0, t), (r, 0.0), (0.0, b), (l, 0.0)]), decor: [], }
    Hexagon => {
      let inset = h / 4.0
      {
        points: polygon([
          (l + inset, t),
          (r - inset, t),
          (r, 0.0),
          (r - inset, b),
          (l + inset, b),
          (l, 0.0),
        ]),
        decor: [],
      }
    }
    Parallelogram =>
      {
        points: polygon([(l + slant, t), (r, t), (r - slant, b), (l, b)]),
        decor: [],
      }
    ParallelogramAlt =>
      {
        points: polygon([(l, t), (r - slant, t), (r, b), (l + slant, b)]),
        decor: [],
      }
    Trapezoid =>
      {
        points: polygon([(l + slant, t), (r - slant, t), (r, b), (l, b)]),
        decor: [],
      }
    TrapezoidAlt =>
      {
        points: polygon([(l, t), (r, t), (r - slant, b), (l + slant, b)]),
        decor: [],
      }
    Asymmetric =>
      {
        points: polygon([(l, t), (r, t), (r, b), (l, b), (l + h / 4.0, 0.0)]),
        decor: [],
      }
  }
}

///|
/// Distance from the origin to the polygon border along direction (`dx`, `dy`).
/// The direction does not need to be normalized. Returns 0 when it is zero.
pub fn boundary_distance(
  points : Array[Point],
  dx : Double,
  dy : Double,
) -> Double {
  let length = (dx * dx + dy * dy).sqrt()
  if length < 1.0e-9 {
    return 0.0
  }
  let ux = dx / length
  let uy = dy / length
  let mut best = 0.0
  for i, a in points {
    let b = points[(i + 1) % points.length()]
    let ex = b.x - a.x
    let ey = b.y - a.y
    let denominator = ux * ey - uy * ex
    if denominator.abs() < 1.0e-12 {
      continue
    }
    // Solve t * u = a + s * e for the ray parameter t and edge parameter s.
    let t = (a.x * ey - a.y * ex) / denominator
    let s = (a.x * uy - a.y * ux) / denominator
    if t > best && s >= -1.0e-9 && s <= 1.0 + 1.0e-9 {
      best = t
    }
  }
  best
}
