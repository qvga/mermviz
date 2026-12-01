///|
/// Seconds that view transitions take: 1 / PHI.
const TRANSITION : Double = 0.618

///|
/// Auto-rotation speed in radians per second (one turn in about 18 s).
const AUTO_SPIN : Double = 0.35

///|
/// A value that moves from `from` to `to` with ease-out timing.
priv struct Tween[T] {
  from : T
  to : T
  /// Time of the first frame of the transition; negative until that frame.
  mut start : Double
}

///|
/// Progress of the tween at time `now`, from 0 to 1 (not eased).
fn[T] Tween::progress(self : Tween[T], now : Double) -> Double {
  if self.start < 0.0 {
    self.start = now
  }
  clamp((now - self.start) / TRANSITION, 0.0, 1.0)
}

///|
/// The application state. There is one instance, `app`.
priv struct App {
  mut layout : Layout?
  /// Cached resolved tone per node for the current layout and theme.
  mut node_tones : Array[Tone]
  /// Cached bounding sphere radius of the current layout.
  mut radius : Double
  mut theme : Theme
  /// Canvas size in device pixels and device pixels per CSS pixel.
  mut w : Double
  mut h : Double
  mut px : Double
  /// True = 3D view, false = flat 2D view.
  mut spatial : Bool
  mut camera : Camera
  mut camera_tween : Tween[Camera]?
  /// 0 = flat arrangement, 1 = spatial arrangement (3D view only).
  mut depth : Double
  mut depth_tween : Tween[Double]?
  /// Flat view: pixels per diagram unit and offset of the diagram center
  /// from the canvas center.
  mut zoom : Double
  mut pan_x : Double
  mut pan_y : Double
  /// Pointers that are down, as (id, x, y).
  pointers : Array[(Int32, Double, Double)]
  /// True while the current drag moves the view instead of rotating it.
  mut panning : Bool
  mut auto_rotate : Bool
  /// Current auto-rotation speed; it eases toward its target.
  mut spin : Double
  /// Rotation speed left over from a drag; it decays after release.
  mut fling : Double
  /// Yaw change by dragging since the last frame.
  mut dragged : Double
  mut last_frame : Double
  /// Arrangement of flow diagrams in the 3D view.
  mut arrangement : @layout.Arrangement
  /// Link style of flow diagrams, in both views and in exports.
  mut links : LinkStyle
}

///|
let app : App = {
  layout: None,
  node_tones: [],
  radius: 0.0,
  theme: Theme(true),
  w: 1.0,
  h: 1.0,
  px: 1.0,
  spatial: true,
  camera: Camera(),
  camera_tween: None,
  depth: 1.0,
  depth_tween: None,
  zoom: 1.0,
  pan_x: 0.0,
  pan_y: 0.0,
  pointers: [],
  panning: false,
  auto_rotate: false,
  spin: 0.0,
  fling: 0.0,
  dragged: 0.0,
  last_frame: 0.0,
  arrangement: Golden,
  links: Curved,
}

///|
/// Recompute cached per-node tones for the active layout and theme.
fn App::rebuild_tones(self : App) -> Unit {
  self.node_tones = match self.layout {
    Some(layout) =>
      Array::makei(layout.diagram.nodes.length(), index => {
        self.theme.node_tone(layout, index)
      })
    None => []
  }
}

///|
/// Install a new layout and refresh its cached rendering metadata.
fn App::set_layout(self : App, layout : Layout) -> Unit {
  self.layout = Some(layout)
  self.radius = scene_radius(layout)
  self.rebuild_tones()
}

///|
/// True when the view favors density: narrower field of view, diagram
/// centered in the free area.
fn App::dense(self : App) -> Bool {
  self.arrangement is Dense
}

///|
/// Depth setting that the view is at or moving to.
fn App::depth_goal(self : App) -> Double {
  match self.depth_tween {
    Some(tween) => tween.to
    None => self.depth
  }
}

///|
/// Part of the canvas that the toolbars and the hint leave free, as
/// (left, top, right, bottom) in device pixels.
fn App::free_area(self : App) -> (Double, Double, Double, Double) {
  (
    @layout.SPACE_3 * self.px,
    @layout.SPACE_6 * self.px,
    self.w - @layout.SPACE_3 * self.px,
    self.h - @layout.SPACE_3 * self.px,
  )
}

///|
/// Camera that shows the whole diagram with the current angles. The orbit
/// target is the center of mass of the nodes, which the view draws on the
/// golden-section line of the canvas; the distance is the smallest one at
/// which every node is inside the free area.
fn App::fitted_camera(self : App, layout : Layout, angles : Camera) -> Camera {
  let goal = self.depth_goal()
  let dense = self.dense()
  let (sin_yaw, cos_yaw) = (@math.sin(angles.yaw), @math.cos(angles.yaw))
  let (sin_pitch, cos_pitch) = (
    @math.sin(angles.pitch),
    @math.cos(angles.pitch),
  )
  let cx = self.w / 2.0
  let cy = if dense {
    (self.h + (@layout.SPACE_6 - @layout.SPACE_3) * self.px) / 2.0
  } else {
    self.h / @layout.PHI
  }
  let focal = focal_length(self.h, dense)
  let yaw_of = (p : Vec3) => Vec3::{
    x: p.x * cos_yaw + p.z * sin_yaw,
    y: p.y,
    z: -p.x * sin_yaw + p.z * cos_yaw,
  }
  let n = layout.flat.length()
  let mut sum_x = 0.0
  let mut sum_y = 0.0
  let mut sum_z = 0.0
  let mut min_x = 1.0e9
  let mut min_y = 1.0e9
  let mut min_z = 1.0e9
  let mut max_x = -1.0e9
  let mut max_y = -1.0e9
  let mut max_z = -1.0e9
  // Precompute yawed node centers (relative to origin) and half-extents once.
  let yawed_centers : Array[Vec3] = Array(capacity=n)
  let half_ws : Array[Double] = Array(capacity=n)
  let half_hs : Array[Double] = Array(capacity=n)
  for index, point in layout.flat {
    let w = layout.to_3d(point).lerp(layout.spatial[index], goal)
    sum_x += w.x
    sum_y += w.y
    sum_z += w.z
    min_x = @cmp.minimum(min_x, w.x)
    min_y = @cmp.minimum(min_y, w.y)
    min_z = @cmp.minimum(min_z, w.z)
    max_x = @cmp.maximum(max_x, w.x)
    max_y = @cmp.maximum(max_y, w.y)
    max_z = @cmp.maximum(max_z, w.z)
    yawed_centers.push(yaw_of(w))
    let frame = if layout.diagram.nodes[index].subgraph >= 0 {
      @layout.SPACE_4
    } else {
      0.0
    }
    half_ws.push(layout.sizes[index].x / 2.0 + frame)
    half_hs.push(layout.sizes[index].y / 2.0 + frame)
  }
  let has_title = layout.diagram.title != ""
  let title_yawed = if has_title {
    yaw_of(layout.to_3d(layout.title_at))
  } else {
    { x: 0.0, y: 0.0, z: 0.0, }
  }
  let count = @cmp.maximum(1, n).to_double()
  let start : Vec3 = if dense && n > 0 {
    {
      x: (min_x + max_x) / 2.0,
      y: (min_y + max_y) / 2.0,
      z: (min_z + max_z) / 2.0,
    }
  } else {
    { x: sum_x / count, y: sum_y / count, z: sum_z / count, }
  }
  let (left, top, right, bottom) = self.free_area()
  let project_ok = (vx : Double, vy : Double, vz : Double, dist : Double) => {
    let py = vy * cos_pitch - vz * sin_pitch
    let pz = vy * sin_pitch + vz * cos_pitch
    let depth = @cmp.maximum(dist - pz, 1.0)
    if depth <= 20.0 {
      return false
    }
    let scale = focal / depth
    let sx = cx + vx * scale
    let sy = cy - py * scale
    sx >= left && sx <= right && sy >= top && sy <= bottom
  }
  let fits = (target_yawed : Vec3, distance : Double) => {
    if has_title {
      if !project_ok(
          title_yawed.x - target_yawed.x,
          title_yawed.y - target_yawed.y,
          title_yawed.z - target_yawed.z,
          distance,
        ) {
        return false
      }
    }
    for index in 0..<n {
      let c = yawed_centers[index]
      let vx = c.x - target_yawed.x
      let vy = c.y - target_yawed.y
      let vz = c.z - target_yawed.z
      let hw = half_ws[index]
      let hh = half_hs[index]
      if !project_ok(vx - hw, vy - hh, vz, distance) ||
        !project_ok(vx + hw, vy - hh, vz, distance) ||
        !project_ok(vx - hw, vy + hh, vz, distance) ||
        !project_ok(vx + hw, vy + hh, vz, distance) {
        return false
      }
    }
    true
  }
  // Smallest distance at which everything is in view, by bisection between
  // a distance that is too close and one that always fits.
  let radius = self.radius
  let closest = (target : Vec3) => {
    let target_yawed = yaw_of(target)
    let reach = radius + target.length()
    let mut near = reach * 0.05
    let mut far = reach * 60.0
    for _ in 0..<32 {
      let middle = (near + far) / 2.0
      if fits(target_yawed, middle) {
        far = middle
      } else {
        near = middle
      }
    }
    far
  }
  if !dense {
    return { ..angles, target: start, distance: closest(start), }
  }
  // Dense: perspective draws near parts larger and lower, so the middle of
  // the bounding box is not the middle of the picture. Move the target
  // until the picture is centered in the free area, fitting again each time.
  let screen_right : Vec3 = { x: cos_yaw, y: 0.0, z: sin_yaw, }
  let screen_up : Vec3 = {
    x: sin_pitch * sin_yaw,
    y: cos_pitch,
    z: -sin_pitch * cos_yaw,
  }
  let mut target = start
  let mut distance = closest(target)
  for _ in 0..<6 {
    let target_yawed = yaw_of(target)
    let mut low_x = 1.0e9
    let mut high_x = -1.0e9
    let mut low_y = 1.0e9
    let mut high_y = -1.0e9
    let include_pt = (vx : Double, vy : Double, vz : Double) => {
      let py = vy * cos_pitch - vz * sin_pitch
      let pz = vy * sin_pitch + vz * cos_pitch
      let depth = @cmp.maximum(distance - pz, 1.0)
      let scale = focal / depth
      let sx = cx + vx * scale
      let sy = cy - py * scale
      low_x = @cmp.minimum(low_x, sx)
      high_x = @cmp.maximum(high_x, sx)
      low_y = @cmp.minimum(low_y, sy)
      high_y = @cmp.maximum(high_y, sy)
    }
    if has_title {
      include_pt(
        title_yawed.x - target_yawed.x,
        title_yawed.y - target_yawed.y,
        title_yawed.z - target_yawed.z,
      )
    }
    for index in 0..<n {
      let c = yawed_centers[index]
      let vx = c.x - target_yawed.x
      let vy = c.y - target_yawed.y
      let vz = c.z - target_yawed.z
      let hw = half_ws[index]
      let hh = half_hs[index]
      include_pt(vx - hw, vy - hh, vz)
      include_pt(vx + hw, vy - hh, vz)
      include_pt(vx - hw, vy + hh, vz)
      include_pt(vx + hw, vy + hh, vz)
    }
    // Pixels that the picture must move right and down.
    let dx = (left + right - low_x - high_x) / 2.0
    let dy = (top + bottom - low_y - high_y) / 2.0
    let units_per_pixel = distance / focal
    target = target
      .minus(screen_right.scale(dx * units_per_pixel))
      .plus(screen_up.scale(dy * units_per_pixel))
    distance = closest(target)
  }
  { ..angles, target, distance, }
}

///|
/// Share of the node faces that other nodes cover on screen for `camera`.
/// With `readable`, the share of the canvas that shows uncovered node
/// faces instead: larger is better.
fn App::overlap(
  self : App,
  layout : Layout,
  camera : Camera,
  readable~ : Bool = false,
) -> Double {
  let view = View::perspective(
    w=self.w,
    h=self.h,
    px=self.px,
    camera~,
    depth_t=self.depth_goal(),
    transparent=false,
    dense=self.dense(),
  )
  // Screen rectangle of every visible node: (left, top, right, bottom).
  let boxes : Array[(Double, Double, Double, Double)] = []
  for index, node in layout.diagram.nodes {
    if node.shape is (Hidden | Text) {
      continue
    }
    let world = layout
      .to_3d(layout.flat[index])
      .lerp(layout.spatial[index], view.depth_t)
    let at = view.project(view.to_yawed(world))
    let half_w = layout.sizes[index].x / 2.0 * at.scale
    let half_h = layout.sizes[index].y / 2.0 * at.scale
    boxes.push((at.x - half_w, at.y - half_h, at.x + half_w, at.y + half_h))
  }
  let mut total = 0.0
  let mut covered = 0.0
  for i, a in boxes {
    total += (a.2 - a.0) * (a.3 - a.1)
    for b in boxes[i + 1:] {
      let w = @cmp.minimum(a.2, b.2) - @cmp.maximum(a.0, b.0)
      let h = @cmp.minimum(a.3, b.3) - @cmp.maximum(a.1, b.1)
      if w > 0.0 && h > 0.0 {
        covered += w * h
      }
    }
  }
  if readable {
    // Share of the canvas that shows node faces not covered by others.
    (total - covered) / (self.w * self.h)
  } else if total > 0.0 {
    covered / total
  } else {
    0.0
  }
}

///|
/// Camera for a diagram that is shown for the first time: the default
/// pitch, and the yaw near the default at which the nodes hide each other
/// least. Candidate yaws step away from the default by a quarter turn
/// divided by PHI^4 (about 13 degrees), nearest first.
fn App::home_camera(self : App, layout : Layout) -> Camera {
  let home = Camera()
  if self.dense() {
    // Dense: try yaws and pitches on a grid and keep the camera that shows
    // the largest uncovered node area once the diagram is fitted.
    let mut best = self.fitted_camera(layout, {
      ..home,
      yaw: -0.34,
      pitch: 0.2,
    })
    let mut best_area = self.overlap(layout, best, readable=true)
    for yaw_step in -3..<=3 {
      for pitch in [0.2, home.pitch] {
        let camera = self.fitted_camera(layout, {
          ..home,
          yaw: yaw_step.to_double() * 0.17,
          pitch,
        })
        let area = self.overlap(layout, camera, readable=true)
        if area > best_area * 1.02 {
          best = camera
          best_area = area
        }
      }
    }
    return best
  }
  let step = @math.PI / 2.0 / @math.pow(@layout.PHI, 4.0)
  let candidates = [0.0, 1.0, -1.0, 2.0, -2.0, 3.0, -3.0].map(k => {
    let camera = self.fitted_camera(layout, {
      ..home,
      yaw: home.yaw + k * step,
    })
    (camera, self.overlap(layout, camera))
  })
  let least = candidates.fold(init=1.0e9, (best, entry) => {
    @cmp.minimum(best, entry.1)
  })
  // The first candidate that is as good as the best one, so the default
  // angle wins when turning does not help.
  match candidates.search_by(entry => entry.1 <= least + 0.01) {
    Some(index) => candidates[index].0
    None => candidates[0].0
  }
}

///|
/// Show the whole diagram in the flat view, centered in the free area.
fn App::fit_flat(self : App, layout : Layout) -> Unit {
  let (left, top, right, bottom) = self.free_area()
  let fit = @cmp.minimum(
    (right - left) / layout.width,
    (bottom - top) / layout.height,
  )
  self.zoom = clamp(fit, 0.01, 1.5 * self.px)
  self.pan_x = (left + right - self.w) / 2.0
  self.pan_y = (top + bottom - self.h) / 2.0
}

///|
fn App::fit(self : App) -> Unit {
  guard self.layout is Some(layout) else { return }
  self.camera = self.fitted_camera(layout, self.camera)
  self.camera_tween = None
  self.fit_flat(layout)
}

///|
/// View of the on-screen canvas.
fn App::view(self : App) -> View {
  if self.spatial {
    View::perspective(
      w=self.w,
      h=self.h,
      px=self.px,
      camera=self.camera,
      depth_t=self.depth,
      transparent=false,
      dense=self.dense(),
    )
  } else {
    View::flat(
      w=self.w,
      h=self.h,
      px=self.px,
      zoom=self.zoom,
      cx=self.w / 2.0 + self.pan_x,
      cy=self.h / 2.0 + self.pan_y,
      transparent=false,
    )
  }
}

///|
/// Advance the transitions to time `now` (seconds). Returns true while
/// something is still moving and another frame is needed.
fn App::animate(self : App, now : Double) -> Bool {
  let dt = clamp(now - self.last_frame, 0.0, 0.05)
  self.last_frame = now
  let mut moving = false
  if self.camera_tween is Some(tween) {
    let progress = tween.progress(now)
    self.camera = tween.from.blend(tween.to, ease_out(progress))
    if progress >= 1.0 {
      self.camera_tween = None
    } else {
      moving = true
    }
  }
  if self.depth_tween is Some(tween) {
    let progress = tween.progress(now)
    self.depth = tween.from + (tween.to - tween.from) * ease_out(progress)
    if progress >= 1.0 {
      self.depth_tween = None
    } else {
      moving = true
    }
  }
  if !self.spatial {
    return moving
  }
  let dragging = !self.pointers.is_empty()
  if dragging {
    // Remember the drag speed; it becomes the fling when the drag ends.
    if dt > 0.0 {
      self.fling = self.dragged / dt
    }
    self.dragged = 0.0
    return moving
  }
  // Exponential approach: both speeds change fast first and then settle.
  let spin_goal = if self.auto_rotate { AUTO_SPIN } else { 0.0 }
  self.spin += (spin_goal - self.spin) * (1.0 - @math.exp(-dt / 0.5))
  self.fling *= @math.exp(-dt / 0.35)
  self.camera.yaw += (self.spin + self.fling) * dt
  moving ||
  self.auto_rotate ||
  self.spin.abs() > 1.0e-3 ||
  self.fling.abs() > 1.0e-3
}
