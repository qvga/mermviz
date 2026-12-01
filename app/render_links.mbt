///|
/// True when yawed-space point `p` is inside node `node` (with a small gap).
fn Scene::inside(self : Scene, node : Int32, p : Vec3) -> Bool {
  if self.layout.diagram.nodes[node].shape is Hidden {
    return false
  }
  let d = self.to_node_frame(p.minus(self.yawed[node]))
  // A link starts at the rim of the face, also when it leaves toward or
  // away from the viewer; only far in front or behind is it outside.
  if d.z.abs() > @layout.SPACE_5 {
    return false
  }
  let border = @layout.boundary_distance(
    self.layout.outlines[node].points,
    d.x,
    -d.y,
  )
  let limit = border + 2.0
  d.x * d.x + d.y * d.y < limit * limit
}

///|
/// Cut the part of `path` that starts inside node `node` off its beginning.
/// Returns `None` when the whole path is inside the node.
fn Scene::trim_start(
  self : Scene,
  path : Array[Vec3],
  node : Int32,
) -> Array[Vec3]? {
  guard path.search_by(p => !self.inside(node, p)) is Some(first) else {
    return None
  }
  if first == 0 {
    return Some(path)
  }
  // Find the border between the last inside and the first outside point.
  let mut inside = path[first - 1]
  let mut outside = path[first]
  for _ in 0..<10 {
    let middle = inside.lerp(outside, 0.5)
    if self.inside(node, middle) {
      inside = middle
    } else {
      outside = middle
    }
  }
  Some([outside, ..path[first:]])
}

///|
/// Cut the part of `path` that ends inside node `node` off its end.
/// Returns `None` when the whole path is inside the node.
fn Scene::trim_end(
  self : Scene,
  path : Array[Vec3],
  node : Int32,
) -> Array[Vec3]? {
  let mut last = path.length() - 1
  while last >= 0 && self.inside(node, path[last]) {
    last -= 1
  }
  if last < 0 {
    return None
  }
  if last == path.length() - 1 {
    return Some(path)
  }
  let mut outside = path[last]
  let mut inside = path[last + 1]
  for _ in 0..<10 {
    let middle = inside.lerp(outside, 0.5)
    if self.inside(node, middle) {
      inside = middle
    } else {
      outside = middle
    }
  }
  Some([..path[:last + 1], outside])
}

///|
/// Points at equal distances of `step` along `path`, ends included.
fn resample(path : Array[Vec3], step : Double) -> Array[Vec3] {
  let result = [path[0]]
  let mut needed = step
  for index in 1..<path.length() {
    let from = path[index - 1]
    let to = path[index]
    let length = to.minus(from).length()
    let mut walked = 0.0
    while length - walked >= needed {
      walked += needed
      result.push(from.lerp(to, walked / length))
      needed = step
    }
    needed -= length - walked
  }
  // Replace a last point that is very close to the end by the end itself.
  if needed > step * 0.5 && result.length() > 1 {
    ignore(result.pop())
  }
  result.push(path[path.length() - 1])
  result
}

///|
/// Center line of link `index` in yawed space, from border to border.
fn Scene::link_path(self : Scene, index : Int32) -> Array[Vec3]? {
  let edge = self.layout.diagram.edges[index]
  let layout = self.layout
  let step = if edge.line is Dotted {
    @layout.SPACE_1 / 2.0
  } else {
    @layout.SPACE_2
  }
  let yawed = if edge.from == edge.to {
    // A self link is a loop beside the node.
    let c = self.yawed[edge.from]
    let half = layout.sizes[edge.from].x / 2.0
    let reach = @layout.SPACE_4
    let rise = @layout.SPACE_2
    @layout.smooth_path([
      { ..c, x: c.x + half - rise, },
      { ..c, x: c.x + half + reach * 0.6, y: c.y + rise * 1.4, },
      { ..c, x: c.x + half + reach, },
      { ..c, x: c.x + half + reach * 0.6, y: c.y - rise * 1.4, },
      { ..c, x: c.x + half - rise, },
    ])
  } else {
    let from = self.world[edge.from]
    let to = self.world[edge.to]
    let route = layout.routes[index]
    let world = if !route.is_empty() {
      // Waypoints keep the flat route; in the spatial view they move onto
      // the straight line between the two nodes.
      let spatial_from = layout.spatial[edge.from]
      let spatial_to = layout.spatial[edge.to]
      let waypoints = route.mapi((k, point) => {
        let along = (k + 1).to_double() / (route.length() + 1).to_double()
        layout
        .to_3d(point)
        .lerp(spatial_from.lerp(spatial_to, along), self.view.depth_t)
      })
      [from, ..waypoints, to]
    } else {
      [from, to]
    }
    // Only flow diagrams have a link style: in a chart or grid, links are
    // axes, grid lines and data lines, which must stay straight.
    let world = if !layout.flowing {
      world
    } else {
      match self.links {
        Curved =>
          if world.length() > 2 {
            @layout.smooth_path(world)
          } else {
            @layout.s_curve(from, to, layout.flow_axis())
          }
        Straight => world
        Orthogonal =>
          @layout.round_corners(
            @layout.elbow_path(world, layout.flow_axis()),
            @layout.SPACE_2,
          )
      }
    }
    world.map(point => self.view.to_yawed(point))
  }
  guard self.trim_start(yawed, edge.from) is Some(trimmed) else { return None }
  guard self.trim_end(trimmed, edge.to) is Some(trimmed) else { return None }
  Some(resample(trimmed, step))
}

///|
/// Queue link `index`: line pieces, end markers and label.
fn Scene::add_link(self : Scene, index : Int32) -> Unit {
  let edge = self.layout.diagram.edges[index]
  if edge.line is Invisible {
    return
  }
  guard self.link_path(index) is Some(path) else { return }
  let points = path.map(point => self.view.project(point))
  if points.any(point => point.depth < 20.0 && !self.view.ortho) {
    return
  }
  // Color at `t` along the link (0 at its start, 1 at its end). A link of a
  // flow diagram runs from the color of its source to the color of its
  // target; axes and data lines of a chart have one color.
  let (start_color, end_color) = if edge.tone >= 0 {
    let stroke = self.theme.tone(edge.tone).stroke
    (stroke, stroke)
  } else if self.layout.flowing {
    let calm = 1.0 / @layout.PHI / @layout.PHI / @layout.PHI
    (
      self.node_tones[edge.from].stroke.mix(self.theme.line, calm),
      self.node_tones[edge.to].stroke.mix(self.theme.line, calm),
    )
  } else {
    (self.theme.line, self.theme.line)
  }
  let pieces = (points.length() - 1).to_double()
  let weight = match edge.line {
    Thick => @layout.PHI * @layout.PHI
    _ => @layout.PHI
  }
  let width = (scale : Double) => {
    @cmp.maximum(0.6 * self.view.px, weight * scale)
  }
  for i in 0..<(points.length() - 1) {
    // A dotted line paints every second piece.
    if edge.line is Dotted && i % 2 == 1 {
      continue
    }
    let a = points[i]
    let b = points[i + 1]
    let depth = (a.depth + b.depth) / 2.0
    let color = start_color.mix(end_color, (i.to_double() + 0.5) / pieces)
    self.add(depth, LAYER_LINK, index, () => {
      js_set_stroke(self.fog(color, depth).css())
      js_set_line_width(width((a.scale + b.scale) / 2.0))
      js_begin_path()
      js_move_to(a.x, a.y)
      js_line_to(b.x, b.y)
      js_stroke()
    })
  }
  let last = points.length() - 1
  if last >= 1 {
    self.add_marker(index, edge.end, points[last], points[last - 1], end_color)
    self.add_marker(index, edge.start, points[0], points[1], start_color)
    // A port: a dot where a link without a start marker leaves its node.
    if self.layout.flowing && edge.start is NoEnd && !(edge.end is NoEnd) {
      let port = points[0]
      self.add(port.depth - 0.5, LAYER_MARKER, index, () => {
        js_begin_path()
        js_circle(
          port.x,
          port.y,
          @layout.SPACE_1 / @layout.PHI * 0.7 * port.scale,
        )
        js_set_fill(self.fog(start_color, port.depth).css())
        js_fill()
      })
    }
  }
  if !self.layout.edge_labels[index].is_empty() {
    self.add_link_label(index, points[points.length() / 2])
  }
}

///|
/// Queue the marker at one end of a link. `tip` is the end of the line and
/// `before` the point before it, which gives the direction.
fn Scene::add_marker(
  self : Scene,
  index : Int32,
  marker : @mermaid.EdgeEnd,
  tip : Projected,
  before : Projected,
  color : Color,
) -> Unit {
  if marker is NoEnd {
    return
  }
  let dx = tip.x - before.x
  let dy = tip.y - before.y
  let length = (dx * dx + dy * dy).sqrt()
  if length < 1.0e-6 {
    return
  }
  // Unit vector along the link and its normal, in screen space.
  let ux = dx / length
  let uy = dy / length
  let unit = tip.scale
  // Marker point `along` units behind the tip and `side` units beside it.
  let at = (along : Double, side : Double) => Projected::{
    ..tip,
    x: tip.x - ux * along * unit - uy * side * unit,
    y: tip.y - uy * along * unit + ux * side * unit,
  }
  let long = @layout.SPACE_2
  let wide = @layout.SPACE_1 / @layout.PHI
  // The back of an arrow head is notched, which gives it a swept shape.
  let notch = long / @layout.PHI
  // Slightly nearer than the line end, so the marker covers it.
  self.add(tip.depth - 0.5, LAYER_MARKER, index, () => {
    let stroke = self.fog(color, tip.depth).css()
    js_set_stroke(stroke)
    js_set_line_width(@cmp.maximum(0.6 * self.view.px, @layout.PHI * unit))
    let fill_color = if marker is (Triangle | DiamondOpen) {
      self.theme.background_css
    } else {
      stroke
    }
    let draw_tri = (p0 : Projected, p1 : Projected, p2 : Projected) => {
      js_begin_path()
      js_move_to(p0.x, p0.y)
      js_line_to(p1.x, p1.y)
      js_line_to(p2.x, p2.y)
      js_close_path()
      js_set_fill(fill_color)
      js_fill()
      js_stroke()
    }
    match marker {
      Arrow => {
        let p0 = at(0.0, 0.0)
        let p1 = at(long * 1.1, wide * 1.15)
        let p2 = at(notch, 0.0)
        let p3 = at(long * 1.1, -wide * 1.15)
        js_begin_path()
        js_move_to(p0.x, p0.y)
        js_line_to(p1.x, p1.y)
        js_line_to(p2.x, p2.y)
        js_line_to(p3.x, p3.y)
        js_close_path()
        js_set_fill(stroke)
        js_fill()
        js_set_line_width(@cmp.maximum(0.5 * self.view.px, unit))
        js_stroke()
      }
      Triangle =>
        draw_tri(at(0.0, 0.0), at(long, wide * 1.4), at(long, -wide * 1.4))
      Diamond | DiamondOpen => {
        let p0 = at(0.0, 0.0)
        let p1 = at(long * 0.7, wide)
        let p2 = at(long * 1.4, 0.0)
        let p3 = at(long * 0.7, -wide)
        js_begin_path()
        js_move_to(p0.x, p0.y)
        js_line_to(p1.x, p1.y)
        js_line_to(p2.x, p2.y)
        js_line_to(p3.x, p3.y)
        js_close_path()
        js_set_fill(fill_color)
        js_fill()
        js_stroke()
      }
      CircleEnd => {
        let center = at(wide, 0.0)
        js_begin_path()
        js_circle(center.x, center.y, wide * unit)
        js_set_fill(stroke)
        js_fill()
      }
      Cross => {
        let a = at(0.0, wide)
        let b = at(2.0 * wide, -wide)
        js_begin_path()
        js_move_to(a.x, a.y)
        js_line_to(b.x, b.y)
        js_stroke()
        let c = at(0.0, -wide)
        let d = at(2.0 * wide, wide)
        js_begin_path()
        js_move_to(c.x, c.y)
        js_line_to(d.x, d.y)
        js_stroke()
      }
      NoEnd => ()
    }
  })
}

///|
/// Queue the label of link `index`. It faces the viewer, centered on `at`.
fn Scene::add_link_label(self : Scene, index : Int32, at : Projected) -> Unit {
  self.add(at.depth - 1.0, LAYER_LINK_LABEL, index, () => {
    let size = self.layout.edge_label_sizes[index]
    let font = @layout.FONT_SMALL * at.scale
    if font < 2.5 {
      return
    }
    let plate = @layout.outline(Rounded, size.x * at.scale, size.y * at.scale)
    js_begin_path()
    for i, point in plate.points {
      if i == 0 {
        js_move_to(at.x + point.x, at.y + point.y)
      } else {
        js_line_to(at.x + point.x, at.y + point.y)
      }
    }
    js_close_path()
    // A chip: a little lighter (dark theme) or darker (light theme) than
    // the background, with a hairline border.
    js_set_alpha(0.9)
    js_set_fill(self.theme.background.mix(self.theme.text, 0.08).css())
    js_fill()
    js_set_alpha(0.3 * self.view.presence(at.depth))
    js_set_stroke(self.theme.line.css())
    js_set_line_width(@cmp.maximum(0.75 * self.view.px, 0.8 * at.scale))
    js_stroke()
    js_set_alpha(1.0)
    js_set_fill(self.fog(self.theme.text, at.depth).css())
    js_set_font(font, 500)
    let lines = self.layout.edge_labels[index]
    let pitch = @layout.line_height(@layout.FONT_SMALL) * at.scale
    for k, line in lines {
      let offset = (k.to_double() - (lines.length() - 1).to_double() / 2.0) *
        pitch
      js_fill_text(line, at.x, at.y + offset, 0)
    }
  })
}

///|
/// How the links of a flow diagram are drawn.
priv enum LinkStyle {
  /// Smooth curves that leave and arrive along the flow direction.
  Curved
  /// Straight lines; a link that skips ranks bends at its waypoints.
  Straight
  /// Right-angled routes with rounded corners.
  Orthogonal
}
