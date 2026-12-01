// Functions called by `web/app.js`. Positions and sizes are device pixels.

///|
/// Largest width or height of an exported image, in pixels.
const MAX_EXPORT_SIDE : Double = 8192.0

///|
/// The canvas was created or resized.
#export_name("resize")
pub fn resize(w : Double, h : Double, px : Double) -> Unit {
  app.w = @cmp.maximum(w, 1.0)
  app.h = @cmp.maximum(h, 1.0)
  app.px = px
  app.fit()
  js_request_frame()
}

///|
/// Parse and lay out pasted text (Mermaid source, or Markdown that contains
/// a mermaid block). Returns `ok|<summary>` or `error|<message>`; after an
/// error the previous diagram stays on screen. `fresh` is 1 when the text
/// is a new diagram (first load, sample) rather than an edit: the camera
/// then returns to its home position instead of keeping its angles.
#export_name("set_source")
pub fn set_source(text : String, fresh : Int32) -> String {
  let diagram = @diagrams.parse(text) catch {
    error => return "error|" + error.message()
  }
  let layout = compute_layout(diagram)
  app.set_layout(layout)
  app.fit()
  if fresh != 0 {
    app.camera = app.home_camera(layout)
    app.fling = 0.0
  }
  js_request_frame()
  let visible = diagram.nodes.filter(node => !(node.shape is Hidden)).length()
  "ok|\{diagram.kind} · \{visible} nodes · \{diagram.edges.length()} links"
}

///|
fn compute_layout(diagram : @mermaid.Diagram) -> Layout {
  Layout::compute(
    diagram,
    measure=(line, size) => js_measure(line, size),
    arrangement=app.arrangement,
  )
}

///|
/// Select how flow diagrams are arranged in the 3D view: 0 = golden
/// (appearance), 1 = dense (most readable content in view), 2 = layers
/// (one depth plane per subgraph). The camera moves to the home position
/// of the new arrangement.
#export_name("set_arrangement")
pub fn set_arrangement(mode : Int32) -> Unit {
  app.arrangement = match mode {
    1 => Dense
    2 => Layers
    _ => Golden
  }
  guard app.layout is Some(old) else { return }
  let layout = compute_layout(old.diagram)
  app.set_layout(layout)
  app.camera_tween = Some({
    from: app.camera,
    to: app.home_camera(layout),
    start: -1.0,
  })
  app.fling = 0.0
  app.fit_flat(layout)
  js_request_frame()
}

///|
/// Select how the links of flow diagrams are drawn: 0 = curved,
/// 1 = straight, 2 = right-angled with rounded corners.
#export_name("set_link_style")
pub fn set_link_style(mode : Int32) -> Unit {
  app.links = match mode {
    1 => Straight
    2 => Orthogonal
    _ => Curved
  }
  js_request_frame()
}

///|
/// Switch between the 3D view (1) and the flat 2D view (0).
#export_name("set_spatial")
pub fn set_spatial(on : Int32) -> Unit {
  app.spatial = on != 0
  js_request_frame()
}

///|
/// Move the nodes between the flat arrangement (0) and the spatial
/// arrangement (1), with an ease-out transition.
#export_name("set_depth")
pub fn set_depth(value : Double) -> Unit {
  app.depth_tween = Some({
    from: app.depth,
    to: clamp(value, 0.0, 1.0),
    start: -1.0,
  })
  js_request_frame()
}

///|
#export_name("set_auto_rotate")
pub fn set_auto_rotate(on : Int32) -> Unit {
  app.auto_rotate = on != 0
  js_request_frame()
}

///|
/// Select the dark (1) or light (0) color theme.
#export_name("set_theme")
pub fn set_theme(dark : Int32) -> Unit {
  app.theme = Theme(dark != 0)
  app.rebuild_tones()
  js_request_frame()
}

///|
/// Return to the default camera angles and show the whole diagram.
#export_name("reset_view")
pub fn reset_view() -> Unit {
  guard app.layout is Some(layout) else { return }
  let to = app.home_camera(layout)
  // Turn back the short way, also after several full turns.
  let turns = ((app.camera.yaw - to.yaw) / (2.0 * @math.PI)).round()
  let from = { ..app.camera, yaw: app.camera.yaw - turns * 2.0 * @math.PI, }
  app.camera_tween = Some({ from, to, start: -1.0, })
  app.fling = 0.0
  app.fit_flat(layout)
  js_request_frame()
}

///|
/// A pointer went down. `button` 0 rotates; other buttons, or `shift`, pan.
#export_name("pointer_down")
pub fn pointer_down(
  id : Int32,
  x : Double,
  y : Double,
  button : Int32,
  shift : Int32,
) -> Unit {
  match app.pointers.search_by(entry => entry.0 == id) {
    Some(slot) => app.pointers[slot] = (id, x, y)
    None => app.pointers.push((id, x, y))
  }
  app.panning = button != 0 || shift != 0
  app.camera_tween = None
  app.fling = 0.0
  app.dragged = 0.0
  js_request_frame()
}

///|
#export_name("pointer_move")
pub fn pointer_move(id : Int32, x : Double, y : Double) -> Unit {
  if app.pointers.any(entry => entry.0 == id) {
    app.drag(id, x, y)
    js_request_frame()
  }
}

///|
#export_name("pointer_up")
pub fn pointer_up(id : Int32) -> Unit {
  if app.pointers.search_by(entry => entry.0 == id) is Some(slot) {
    ignore(app.pointers.remove(slot))
  }
  js_request_frame()
}

///|
/// Mouse wheel at (`x`, `y`); a negative `delta` zooms in.
#export_name("wheel")
pub fn wheel(x : Double, y : Double, delta : Double) -> Unit {
  app.camera_tween = None
  app.zoom_at(@math.exp(-delta * 0.0015), x, y)
  js_request_frame()
}

///|
/// Paint one frame. `time` is in milliseconds.
#export_name("frame")
pub fn frame(time : Double) -> Unit {
  let moving = app.animate(time / 1000.0)
  if app.layout is Some(layout) {
    render(layout, app.view(), app.theme, app.links, app.node_tones, app.radius)
  }
  if moving {
    js_request_frame()
  }
}

///|
/// Save the diagram as a PNG file. `spatial` 0 saves the flat 2D diagram at
/// `scale` pixels per diagram unit; 1 saves the 3D view as it is on screen,
/// at `scale` times its CSS size. Returns an empty string, or the reason
/// why nothing was saved.
#export_name("export_png")
pub fn export_png(
  spatial : Int32,
  scale : Double,
  transparent : Int32,
) -> String {
  guard app.layout is Some(layout) else {
    return "There is no diagram to save."
  }
  let kind = layout.diagram.kind
  let transparent = transparent != 0
  if spatial != 0 {
    let factor = @cmp.minimum(
      scale / app.px,
      MAX_EXPORT_SIDE / @cmp.maximum(app.w, app.h),
    )
    let view = View::perspective(
      w=(app.w * factor).round(),
      h=(app.h * factor).round(),
      px=app.px * factor,
      camera=app.camera,
      depth_t=app.depth,
      transparent~,
      dense=app.dense(),
    )
    js_begin_export(view.w, view.h)
    render(layout, view, app.theme, app.links, app.node_tones, app.radius)
    js_end_export("\{kind}-3d.png")
  } else {
    let zoom = @cmp.minimum(
      scale,
      MAX_EXPORT_SIDE / @cmp.maximum(layout.width, layout.height),
    )
    let w = (layout.width * zoom).ceil()
    let h = (layout.height * zoom).ceil()
    js_begin_export(w, h)
    render(
      layout,
      View::flat(w~, h~, px=zoom, zoom~, cx=w / 2.0, cy=h / 2.0, transparent~),
      app.theme,
      app.links,
      app.node_tones,
      app.radius,
    )
    js_end_export("\{kind}-2d.png")
  }
  ""
}
