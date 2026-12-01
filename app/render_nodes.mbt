///|
/// Direction of the light in yawed space: from the upper left, in front.
let light : Vec3 = { x: -0.35, y: 0.8, z: 0.5, }

///|
/// Precomputed length of `light` (`sqrt(0.35^2 + 0.8^2 + 0.5^2)`).
const LIGHT_LENGTH : Double = 1.0062305898749053

///|
/// Trace an outline polyline projected onto a node face without allocating an
/// intermediate array.
fn trace_face_points(
  points : Array[Point],
  project : (Point) -> Projected,
) -> Unit {
  js_begin_path()
  for index, point in points {
    let p = project(point)
    if index == 0 {
      js_move_to(p.x, p.y)
    } else {
      js_line_to(p.x, p.y)
    }
  }
}

///|
/// Queue node `index`: its extruded sides, its face and its label.
fn Scene::add_node(self : Scene, index : Int32) -> Unit {
  let node = self.layout.diagram.nodes[index]
  if node.shape is Hidden {
    return
  }
  let center = self.yawed[index]
  let middle = self.view.project(center)
  if !self.view.ortho && middle.depth < 20.0 {
    return
  }
  // Point of the node for an outline point (outline y is down) at `z`
  // out of the face plane.
  let corner = (point : Point, z : Double) => {
    self.view.project(center.plus(self.offset(point.x, -point.y, z)))
  }
  // Paint order: a pie slice is ordered by the middle of the slice (all
  // slices share one center), and text is painted slightly later than a
  // box at the same distance, so a label on a box stays visible.
  let order_depth = match node.shape {
    Wedge(from, to) => {
      let reach = self.layout.sizes[index].x / 3.0
      let angle = (from + to) / 2.0
      corner({ x: reach * @math.cos(angle), y: reach * @math.sin(angle), }, 0.0).depth
    }
    Text => middle.depth - @layout.SPACE_3
    _ => middle.depth
  }
  self.add(order_depth, LAYER_NODE, index, () => {
    let tone = self.node_tones[index]
    let half = self.thickness(index) / 2.0
    let outline = self.layout.outlines[index]
    // The face that looks at the camera: the front (1), or the back (-1)
    // when a rigid diagram is seen from behind.
    let normal = self.offset(0.0, 0.0, 1.0)
    let to_eye = self.view.eye().minus(center)
    let facing = if self.view.ortho ||
      normal.x * to_eye.x + normal.y * to_eye.y + normal.z * to_eye.z >= 0.0 {
      1.0
    } else {
      -1.0
    }
    let stroke_css = self.fog(tone.stroke, middle.depth).css()
    let line_width = @cmp.maximum(0.75 * self.view.px, 1.3 * middle.scale)
    let face_z = facing * half
    if !(node.shape is Text) {
      if half > 0.0 {
        self.draw_sides(index, tone, half)
      }
      // The face is lit from above: its color runs from the upper edge to
      // the lower edge on a slight diagonal.
      let size = self.layout.sizes[index]
      let lean = size.x / @layout.PHI / @layout.PHI / 2.0
      let upper = corner({ x: -lean, y: -size.y / 2.0, }, face_z)
      let lower = corner({ x: lean, y: size.y / 2.0, }, face_z)
      let presence = self.view.presence(middle.depth)
      let (from, to) = if node.shape is Dot {
        (tone.stroke, tone.stroke.mix(tone.fill_to, 0.5))
      } else {
        (tone.fill, tone.fill_to)
      }
      trace_face_points(outline.points, point => corner(point, face_z))
      js_close_path()
      // Nodes of a flow diagram stand free: in the dark theme they glow in
      // their own color, in the light theme they cast a soft shadow.
      if self.layout.flowing {
        if self.theme.dark {
          js_set_shadow(
            tone.stroke.css_alpha(0.45 * presence),
            @layout.SPACE_4 * middle.scale,
            0.0,
          )
        } else {
          js_set_shadow(
            tone.stroke.mix(black, 0.6).css_alpha(0.3 * presence),
            @layout.SPACE_3 * middle.scale,
            @layout.SPACE_1 * middle.scale,
          )
        }
      }
      js_fill_linear(
        upper.x,
        upper.y,
        lower.x,
        lower.y,
        self.fog(from, middle.depth).css(),
        self.fog(to, middle.depth).css(),
      )
      js_fill()
      js_no_shadow()
      // Gloss: a sheen that fades out toward the middle of the face.
      let sheen = if self.theme.dark { 0.17 } else { 0.55 }
      js_fill_linear(
        upper.x,
        upper.y,
        (upper.x + lower.x) / 2.0,
        (upper.y + lower.y) / 2.0,
        white.css_alpha(sheen * presence),
        white.css_alpha(0.0),
      )
      js_fill()
      // Rim light: the outline is bright at the top and sinks into the
      // face color at the bottom.
      js_stroke_linear(
        upper.x,
        upper.y,
        lower.x,
        lower.y,
        self.fog(tone.stroke.mix(white, 0.35), middle.depth).css(),
        self.fog(tone.stroke.mix(tone.fill_to, 0.6), middle.depth).css(),
      )
      js_set_line_width(line_width)
      js_stroke()
      for decor in outline.decor {
        trace_face_points(decor, point => corner(point, face_z))
        js_stroke()
      }
    }
    // The label is drawn in the plane of the face: map label units to the
    // screen with the affine transform that the face's axes project to.
    // On the back face the x axis is reversed, so the text is not mirrored.
    let origin = corner({ x: 0.0, y: 0.0, }, face_z)
    if @layout.FONT_NODE * origin.scale < 2.5 {
      return
    }
    let right = corner({ x: facing, y: 0.0, }, face_z)
    let down = corner({ x: 0.0, y: 1.0, }, face_z)
    js_set_transform(
      right.x - origin.x,
      right.y - origin.y,
      down.x - origin.x,
      down.y - origin.y,
      origin.x,
      origin.y,
    )
    let text = if node.shape is Text { self.theme.text } else { tone.text }
    js_set_fill(self.fog(text, middle.depth).css())
    js_set_stroke(stroke_css)
    js_set_line_width(1.0)
    draw_label(self.layout.lines[index], self.layout.sizes[index].x)
    js_reset_transform()
  })
}

///|
/// Draw label lines centered on the origin, in label units. A rule line
/// becomes a horizontal line across `width`; lines before the first rule
/// are a heading (bold, centered), lines after it are left-aligned.
fn draw_label(lines : Array[String], width : Double) -> Unit {
  let pitch = @layout.line_height(@layout.FONT_NODE)
  let top = -pitch * lines.length().to_double() / 2.0
  let has_rule = lines.contains(@layout.RULE)
  let mut after_rule = false
  let mut last_weight = -1
  for index, line in lines {
    let y = top + pitch * (index.to_double() + 0.5)
    if line == @layout.RULE {
      after_rule = true
      js_begin_path()
      js_move_to(-width / 2.0, y)
      js_line_to(width / 2.0, y)
      js_stroke()
    } else if after_rule {
      if last_weight != 400 {
        js_set_font(@layout.FONT_NODE, 400)
        last_weight = 400
      }
      js_fill_text(line, -width / 2.0 + @layout.SPACE_2, y, 1)
    } else {
      let weight = if has_rule { 650 } else { 500 }
      if last_weight != weight {
        js_set_font(@layout.FONT_NODE, weight)
        last_weight = weight
      }
      js_fill_text(line, 0.0, y, 0)
    }
  }
}

///|
/// Draw the side faces of node `index` that face the camera. Each side is
/// shaded by the angle between its normal and the light.
fn Scene::draw_sides(
  self : Scene,
  index : Int32,
  tone : Tone,
  half : Double,
) -> Unit {
  let center = self.yawed[index]
  let points = self.layout.outlines[index].points
  let n = points.length()
  let eye = self.view.eye()
  let base = tone.fill_to.mix(tone.stroke, 1.0 / @layout.PHI / @layout.PHI)
  let seam_width = 0.75 * self.view.px
  let at = (point : Point, z : Double) => {
    self.view.project(center.plus(self.offset(point.x, -point.y, z)))
  }
  for i, a in points {
    let b = points[(i + 1) % n]
    // Edge direction in the node frame (outline y is down, frame y is up).
    let ex = b.x - a.x
    let ey = a.y - b.y
    let length = (ex * ex + ey * ey).sqrt()
    if length < 1.0e-9 {
      continue
    }
    // The outline runs clockwise, so the outward normal is to the left.
    let normal = self.offset(-ey / length, ex / length, 0.0)
    let middle = center.plus(
      self.offset((a.x + b.x) / 2.0, -(a.y + b.y) / 2.0, 0.0),
    )
    let to_eye = eye.minus(middle)
    if normal.x * to_eye.x + normal.y * to_eye.y + normal.z * to_eye.z <= 0.0 {
      continue
    }
    let lit = (normal.x * light.x + normal.y * light.y + normal.z * light.z) /
      LIGHT_LENGTH
    let shaded = if lit >= 0.0 {
      base.mix(white, lit * 0.25)
    } else {
      base.mix(black, -lit * 0.35)
    }
    let q0 = at(a, half)
    let q1 = at(b, half)
    let q2 = at(b, -half)
    let q3 = at(a, -half)
    let color = self.fog(shaded, q0.depth).css()
    js_begin_path()
    js_move_to(q0.x, q0.y)
    js_line_to(q1.x, q1.y)
    js_line_to(q2.x, q2.y)
    js_line_to(q3.x, q3.y)
    js_close_path()
    js_set_fill(color)
    js_fill()
    // A hairline in the same color closes the seams between neighbors.
    js_set_stroke(color)
    js_set_line_width(seam_width)
    js_stroke()
  }
}
