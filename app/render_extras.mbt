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
    js_set_alpha(0.24 * self.view.presence(dot.depth) * edge_fade)
    js_begin_path()
    js_circle(dot.x, dot.y, @cmp.maximum(0.5 * self.view.px, 1.6 * dot.scale))
    js_fill()
  }
  // Under every node: a soft shadow and, on top of it, a pool of light in
  // the color of the node, as if the node lit the floor.
  let shade = if self.theme.dark { 0.32 } else { 0.14 }
  let pool = (if self.theme.dark { 0.2 } else { 0.11 }) *
    (if layout.flowing { 1.0 } else { 1.0 / @layout.PHI / @layout.PHI })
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
    // A node that turns to face the viewer lights a disc; a node of a
    // rigid diagram lights the footprint of its slab.
    let radius = layout.sizes[index].x / 2.0
    let (reach_x, reach_z) = if layout.flowing {
      (radius * @layout.PHI, radius * @layout.PHI)
    } else {
      (
        radius * 1.25,
        @cmp.maximum(self.thickness(index), @layout.SPACE_2) * @layout.PHI,
      )
    }
    let on_floor = (dx : Double, dz : Double) => {
      self.view.project(
        self.view.to_yawed({ x: center.x + dx, y: floor, z: center.z + dz, }),
      )
    }
    let origin = on_floor(0.0, 0.0)
    let along_x = on_floor(reach_x, 0.0)
    let along_z = on_floor(0.0, reach_z)
    if origin.depth < 20.0 || along_x.depth < 20.0 || along_z.depth < 20.0 {
      continue
    }
    // Higher nodes cast a lighter shadow.
    let height = center.y - floor
    let softness = reach / (reach + height * @layout.PHI)
    let strength = self.view.presence(origin.depth) * softness
    // The unit circle of this transform is the lit ellipse on the floor.
    js_set_transform(
      along_x.x - origin.x,
      along_x.y - origin.y,
      along_z.x - origin.x,
      along_z.y - origin.y,
      origin.x,
      origin.y,
    )
    js_begin_path()
    js_circle(0.0, 0.0, 1.0)
    js_fill_radial(
      0.0,
      0.0,
      1.0,
      black.css_alpha(shade * strength),
      black.css_alpha(0.0),
    )
    js_fill()
    let glow = self.node_tones[index].stroke
    js_fill_radial(
      0.0,
      0.0,
      1.0,
      glow.css_alpha(pool * strength),
      glow.css_alpha(0.0),
    )
    js_fill()
  }
  js_reset_transform()
  js_set_alpha(1.0)
}

///|
/// Paint two wide, faint glows on the background: one in the first palette
/// color from the upper left, one in the second from the lower right. Their
/// centers are on the golden-section lines of the canvas.
fn draw_backdrop(view : View, theme : Theme) -> Unit {
  let minor = 1.0 / @layout.PHI / @layout.PHI
  let reach = @cmp.maximum(view.w, view.h) / @layout.PHI
  let strength = if theme.dark { 0.15 } else { 0.13 }
  let glows = [
    (view.w * minor / @layout.PHI, view.h * minor / @layout.PHI, 0),
    (view.w * (1.0 - minor / @layout.PHI), view.h * (1.0 - minor / 2.0), 1),
  ]
  for glow in glows {
    let color = theme.tone(glow.2).stroke
    js_fill_radial(
      glow.0,
      glow.1,
      reach,
      color.css_alpha(strength),
      color.css_alpha(0.0),
    )
    js_fill_rect(0.0, 0.0, view.w, view.h)
  }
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
        // The panel is tinted most at its title and fades out downward.
        js_fill_linear(
          center.x,
          center.y - frame.h * zoom / 2.0,
          center.x,
          center.y + frame.h * zoom / 2.0,
          tone.stroke.css_alpha(0.16),
          tone.stroke.css_alpha(0.03),
        )
        js_fill()
        js_set_alpha(0.4)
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
      // Tinted glass: the faces carry the color, the edges are hairlines.
      js_set_alpha(0.075 * presence)
      js_set_fill(stroke_css)
      js_fill()
      js_set_alpha(0.26 * presence)
      js_set_stroke(stroke_css)
      js_set_line_width(@cmp.maximum(0.6 * self.view.px, 0.8 * p0.scale))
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
