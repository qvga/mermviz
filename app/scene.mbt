///|
/// One thing to paint. Items are painted from far to near, so nearer items
/// cover the ones behind them.
priv struct Item {
  depth : Double
  draw : () -> Unit
}

///|
/// Everything one rendering pass needs.
priv struct Scene {
  layout : Layout
  view : View
  theme : Theme
  links : LinkStyle
  /// Cached resolved tone per node for the current layout and theme.
  node_tones : Array[Tone]
  /// Cached bounding sphere radius of `layout`.
  radius : Double
  /// Node centers in world space for the current depth setting.
  world : Array[Vec3]
  /// The same centers in yawed space.
  yawed : Array[Vec3]
  items : Array[Item]
}

///|
/// Paint order in the flat view, back to front.
const LAYER_CLUSTER : Double = 6.0

///|
const LAYER_LINK : Double = 5.0

///|
const LAYER_MARKER : Double = 4.0

///|
const LAYER_LINK_LABEL : Double = 3.0

///|
const LAYER_NODE : Double = 2.0

///|
const LAYER_TITLE : Double = 1.0

///|
fn Scene::Scene(
  layout : Layout,
  view : View,
  theme : Theme,
  links : LinkStyle,
  node_tones : Array[Tone],
  radius : Double,
) -> Scene {
  let world = layout.flat.mapi((index, point) => {
    layout.to_3d(point).lerp(layout.spatial[index], view.depth_t)
  })
  {
    layout,
    view,
    theme,
    links,
    node_tones,
    radius,
    world,
    yawed: world.map(point => view.to_yawed(point)),
    items: [],
  }
}

///|
/// Queue `draw`. In the 3D view `depth` orders the items; in the flat view
/// `layer` does, with `order` keeping items of one layer in sequence.
fn Scene::add(
  self : Scene,
  depth : Double,
  layer : Double,
  order : Int32,
  draw : () -> Unit,
) -> Unit {
  let depth = if self.view.ortho {
    layer - order.to_double() * 1.0e-6
  } else {
    depth
  }
  self.items.push({ depth, draw, })
}

///|
/// Displacement in yawed space of a point that is (`dx`, `dy`, `dz`) away
/// from a node center in the node's own frame (x right, y up, z out of the
/// face).
///
/// In a flow diagram every node turns to face the viewer, so its frame is
/// the yawed frame. A placed diagram (chart, grid) is one rigid object:
/// its nodes keep facing the diagram's front and turn with it.
fn Scene::offset(self : Scene, dx : Double, dy : Double, dz : Double) -> Vec3 {
  if self.layout.flowing {
    { x: dx, y: dy, z: dz, }
  } else {
    let view = self.view
    {
      x: dx * view.cos_yaw + dz * view.sin_yaw,
      y: dy,
      z: -dx * view.sin_yaw + dz * view.cos_yaw,
    }
  }
}

///|
/// Inverse of `offset`: a yawed-space displacement in the node's own frame.
fn Scene::to_node_frame(self : Scene, d : Vec3) -> Vec3 {
  if self.layout.flowing {
    d
  } else {
    let view = self.view
    {
      x: d.x * view.cos_yaw - d.z * view.sin_yaw,
      y: d.y,
      z: d.x * view.sin_yaw + d.z * view.cos_yaw,
    }
  }
}

///|
/// Color after fog: it fades toward the background with distance.
fn Scene::fog(self : Scene, color : Color, depth : Double) -> Color {
  color.mix(self.theme.background, 1.0 - self.view.presence(depth))
}

///|
/// Extrusion depth of node `index`; flat in the 2D view and for text.
fn Scene::thickness(self : Scene, index : Int32) -> Double {
  let node = self.layout.diagram.nodes[index]
  if self.view.ortho || node.shape is (Text | Hidden) {
    0.0
  } else if node.thickness > 0.0 {
    node.thickness
  } else {
    @layout.NODE_THICKNESS
  }
}

///|
fn trace(points : Array[Projected]) -> Unit {
  js_begin_path()
  for index, point in points {
    if index == 0 {
      js_move_to(point.x, point.y)
    } else {
      js_line_to(point.x, point.y)
    }
  }
}

///|
/// Paint the whole diagram for `view`.
fn render(
  layout : Layout,
  view : View,
  theme : Theme,
  links : LinkStyle,
  node_tones : Array[Tone],
  radius : Double,
) -> Unit {
  js_reset_transform()
  js_set_alpha(1.0)
  js_clear(view.w, view.h)
  if !view.transparent {
    js_set_fill(theme.background_css)
    js_fill_rect(0.0, 0.0, view.w, view.h)
  }
  let scene = Scene(layout, view, theme, links, node_tones, radius)
  if !view.ortho {
    scene.draw_ground()
  }
  scene.add_clusters()
  for index in 0..<layout.diagram.edges.length() {
    scene.add_link(index)
  }
  for index in 0..<layout.diagram.nodes.length() {
    scene.add_node(index)
  }
  scene.add_title()
  scene.items.sort_by((a, b) => b.depth.compare(a.depth))
  for item in scene.items {
    (item.draw)()
  }
  js_reset_transform()
  js_set_alpha(1.0)
}
