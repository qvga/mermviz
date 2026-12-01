///|
/// Draw the floor of the 3D view: dots on a sunflower (phyllotaxis) spiral
/// below the diagram, and a soft shadow under every node. Both fade with
/// the same depth-cue curve as the fog.
fn Scene::draw_ground(self : Scene) -> Unit {
  let layout = self.layout
  let floor = -layout.height / 2.0 - @layout.SPACE_5
  let reach = self.radius * @layout.PHI
  let ink_css = if self.theme.dark { "rgb(255,255,255)" } else { "rgb(0,0,0)" }
  // Dot k is at angle k * golden angle and radius spacing * sqrt(k).
  let ratio = reach / @layout.SPACE_4
  let count = @cmp.minimum(1500, (ratio * ratio).to_int())
  let spacing = reach / count.to_double().sqrt()
  let inv_count = if count > 0 { 1.0 / count.to_double() } else { 0.0 }
  let cos_step = @math.cos(@layout.GOLDEN_ANGLE)
  let sin_step = @math.sin(@layout.GOLDEN_ANGLE)
  let mut cos_a = 1.0
  let mut sin_a = 0.0
  js_set_fill(ink_css)
  for k in 1..<count {
    let next_cos = cos_a * cos_step - sin_a * sin_step
    let next_sin = sin_a * cos_step + cos_a * sin_step
    cos_a = next_cos
    sin_a = next_sin
    if (k & 255) == 0 {
      let inv = 1.0 / (cos_a * cos_a + sin_a * sin_a).sqrt()
      cos_a *= inv
      sin_a *= inv
    }
    let radius = spacing * k.to_double().sqrt()
    let dot = self.view.project(
      self.view.to_yawed({ x: radius * cos_a, y: floor, z: radius * sin_a, }),
    )
    if dot.depth < 20.0 {
      continue
    }
    let edge_fade = 1.0 - k.to_double() * inv_count
    js_set_alpha(0.3 * self.view.presence(dot.depth) * edge_fade)
    js_begin_path()
    js_circle(dot.x, dot.y, @cmp.maximum(0.5 * self.view.px, 1.6 * dot.scale))
    js_fill()
  }
  js_set_fill("rgb(0,0,0)")
  // Precompute 20-gon unit circle directions once for flowing node shadows.
  let unit_x : Array[Double] = []
  let unit_z : Array[Double] = []
  if layout.flowing {
    for i in 0..<20 {
      let angle = i.to_double() / 20.0 * 2.0 * @math.PI
      unit_x.push(@math.cos(angle))
      unit_z.push(@math.sin(angle))
    }
  }
  let rim : Array[Projected] = []
  let strength = if self.theme.dark { 0.34 } else { 0.13 }
  for index, center in self.world {
    let node = layout.diagram.nodes[index]
    // Pie slices share one center: they cast one shadow, not one each.
    let flat = layout.flat[index]
    if node.shape is (Hidden | Text) ||
      (
        node.shape is Wedge(_, _) &&
        layout.flat[:index].any(other => other == flat)
      ) {
      continue
    }
    // A node that turns to face the viewer casts a disc; a node of a rigid
    // diagram casts the footprint of its slab.
    let radius = layout.sizes[index].x / 2.0
    let on_floor = (dx : Double, dz : Double) => {
      self.view.project(
        self.view.to_yawed({ x: center.x + dx, y: floor, z: center.z + dz, }),
      )
    }
    rim.clear()
    let mut visible = true
    if layout.flowing {
      for i in 0..<20 {
        let p = on_floor(radius * unit_x[i], radius * unit_z[i])
        if p.depth < 20.0 {
          visible = false
          break
        }
        rim.push(p)
      }
    } else {
      let half = @cmp.maximum(self.thickness(index), @layout.SPACE_1) / 2.0
      let c0 = on_floor(-radius, -half)
      let c1 = on_floor(radius, -half)
      let c2 = on_floor(radius, half)
      let c3 = on_floor(-radius, half)
      if c0.depth < 20.0 ||
        c1.depth < 20.0 ||
        c2.depth < 20.0 ||
        c3.depth < 20.0 {
        visible = false
      } else {
        rim.push(c0)
        rim.push(c1)
        rim.push(c2)
        rim.push(c3)
      }
    }
    if !visible {
      continue
    }
    // Shadows of higher nodes are lighter.
    let height = center.y - floor
    let softness = reach / (reach + height * @layout.PHI)
    js_set_alpha(strength * self.view.presence(rim[0].depth) * softness)
    trace(rim)
    js_close_path()
    js_fill()
  }
  js_set_alpha(1.0)
}

///|
/// Radius of the sphere around the origin that holds every node in both
/// the flat and the spatial arrangement.
fn scene_radius(layout : Layout) -> Double {
  let mut radius = (layout.width * layout.width + layout.height * layout.height).sqrt() /
    2.0
  for index, spatial in layout.spatial {
    let size = layout.sizes[index]
    radius = @cmp.maximum(
      radius,
      spatial.length() + @cmp.maximum(size.x, size.y) / 2.0,
    )
  }
  radius
}

///|
/// Queue the subgraph frames: rounded rectangles in the flat view, boxes
/// around the member nodes in the 3D view.
fn Scene::add_clusters(self : Scene) -> Unit {
  let layout = self.layout
  for index, subgraph in layout.diagram.subgraphs {
    guard layout.clusters[index] is Some(frame) else { continue }
    let tone = self.theme.tone(subgraph_tone(layout.diagram, index))
    let title_font = @layout.FONT_SMALL
    if self.view.ortho {
      self.add(0.0, LAYER_CLUSTER, index, () => {
        let center = self.view.project(
          layout.to_3d({
            x: frame.x + frame.w / 2.0,
            y: frame.y + frame.h / 2.0,
          }),
        )
        let zoom = self.view.zoom
        let outline = @layout.outline(Rounded, frame.w * zoom, frame.h * zoom)
        js_begin_path()
        for i, point in outline.points {
          if i == 0 {
            js_move_to(center.x + point.x, center.y + point.y)
          } else {
            js_line_to(center.x + point.x, center.y + point.y)
          }
        }
        js_close_path()
        let stroke_css = tone.stroke.css()
        js_set_alpha(0.07)
        js_set_fill(stroke_css)
        js_fill()
        js_set_alpha(0.55)
        js_set_stroke(stroke_css)
        js_set_line_width(@cmp.maximum(0.75 * self.view.px, zoom))
        js_stroke()
        js_set_alpha(1.0)
        js_set_fill(tone.stroke.mix(self.theme.text, 0.5).css())
        js_set_font(title_font * zoom, 650)
        js_fill_text(
          subgraph.title,
          center.x - (frame.w / 2.0 - @layout.SPACE_2) * zoom,
          center.y -
          (
            frame.h / 2.0 -
            @layout.line_height(title_font) / 2.0 -
            @layout.SPACE_1 / 2.0
          ) *
          zoom,
          1,
        )
      })
    } else {
      self.add_cluster_box(index, tone)
    }
  }
}

///|
/// Queue the 3D box around the nodes of subgraph `index`: six translucent
/// faces and a title above the box.
fn Scene::add_cluster_box(self : Scene, index : Int32, tone : Tone) -> Unit {
  let layout = self.layout
  let members = layout.members[index]
  // Enclosing subgraphs get more padding, so nested boxes do not coincide.
  let mut has_nested = false
  for other, subgraph in layout.diagram.subgraphs {
    if subgraph.parent == index && !layout.members[other].is_empty() {
      has_nested = true
      break
    }
  }
  let padding = @layout.SPACE_3 +
    (if has_nested { @layout.SPACE_3 } else { 0.0 })
  let mut low : Vec3 = { x: 1.0e9, y: 1.0e9, z: 1.0e9, }
  let mut high : Vec3 = { x: -1.0e9, y: -1.0e9, z: -1.0e9, }
  for node in members {
    let center = self.world[node]
    let size = layout.sizes[node]
    // The node turns around its vertical axis: in the spatial view it can
    // reach half its width in x and z; flat, it only has its thickness.
    let turn = if layout.flowing {
      @layout.NODE_THICKNESS / 2.0 +
      (size.x / 2.0 - @layout.NODE_THICKNESS / 2.0) * self.view.depth_t
    } else {
      self.thickness(node) / 2.0
    }
    low = {
      x: @cmp.minimum(low.x, center.x - size.x / 2.0 - padding),
      y: @cmp.minimum(low.y, center.y - size.y / 2.0 - padding),
      z: @cmp.minimum(low.z, center.z - turn - padding),
    }
    high = {
      x: @cmp.maximum(high.x, center.x + size.x / 2.0 + padding),
      y: @cmp.maximum(high.y, center.y + size.y / 2.0 + padding),
      z: @cmp.maximum(high.z, center.z + turn + padding),
    }
  }
  let corners : Array[Projected] = Array::makei(8, bit => {
    self.view.project(
      self.view.to_yawed({
        x: if (bit & 1) != 0 {
          high.x
        } else {
          low.x
        },
        y: if (bit & 2) != 0 {
          high.y
        } else {
          low.y
        },
        z: if (bit & 4) != 0 {
          high.z
        } else {
          low.z
        },
      }),
    )
  })
  for c in corners {
    if c.depth < 20.0 {
      return
    }
  }
  let stroke_css = tone.stroke.css()
  let face_indices : FixedArray[(Int32, Int32, Int32, Int32)] = [
    (0, 1, 3, 2),
    (4, 5, 7, 6),
    (0, 4, 6, 2),
    (1, 5, 7, 3),
    (0, 1, 5, 4),
    (2, 3, 7, 6),
  ]
  for quad in face_indices {
    let p0 = corners[quad.0]
    let p1 = corners[quad.1]
    let p2 = corners[quad.2]
    let p3 = corners[quad.3]
    let depth = (p0.depth + p1.depth + p2.depth + p3.depth) / 4.0
    self.add(depth, LAYER_CLUSTER, index, () => {
      let presence = self.view.presence(depth)
      js_begin_path()
      js_move_to(p0.x, p0.y)
      js_line_to(p1.x, p1.y)
      js_line_to(p2.x, p2.y)
      js_line_to(p3.x, p3.y)
      js_close_path()
      js_set_alpha(0.05 * presence)
      js_set_fill(stroke_css)
      js_fill()
      js_set_alpha(0.4 * presence)
      js_set_stroke(stroke_css)
      js_set_line_width(@cmp.maximum(0.6 * self.view.px, p0.scale))
      js_stroke()
      js_set_alpha(1.0)
    })
  }
  let title = layout.diagram.subgraphs[index].title
  let anchor = self.view.project(
    self.view.to_yawed({
      x: (low.x + high.x) / 2.0,
      y: high.y + @layout.SPACE_2,
      z: (low.z + high.z) / 2.0,
    }),
  )
  self.add(anchor.depth, LAYER_CLUSTER, index, () => {
    let font = @layout.FONT_SMALL * anchor.scale
    if font >= 2.5 {
      js_set_fill(
        self.fog(tone.stroke.mix(self.theme.text, 0.5), anchor.depth).css(),
      )
      js_set_font(font, 650)
      js_fill_text(title, anchor.x, anchor.y, 0)
    }
  })
}

///|
/// Queue the diagram title above the diagram.
fn Scene::add_title(self : Scene) -> Unit {
  let title = self.layout.diagram.title
  if title == "" {
    return
  }
  let at = self.view.project(
    self.view.to_yawed(self.layout.to_3d(self.layout.title_at)),
  )
  self.add(at.depth, LAYER_TITLE, 0, () => {
    let font = @layout.FONT_TITLE * at.scale
    if font >= 2.5 {
      js_set_fill(self.fog(self.theme.text, at.depth).css())
      js_set_font(font, 650)
      js_fill_text(title, at.x, at.y, 0)
    }
  })
}
