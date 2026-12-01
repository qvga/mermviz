///|
/// Radians of rotation per CSS pixel of drag.
const TURN_PER_PIXEL : Double = 0.005

///|
/// Largest camera pitch: just short of looking straight down or up.
const MAX_PITCH : Double = 1.45

///|
/// Move the 3D orbit target so the scene follows a drag of (`dx`, `dy`)
/// pixels.
fn App::pan_camera(self : App, dx : Double, dy : Double) -> Unit {
  let camera = self.camera
  let units_per_pixel = camera.distance / focal_length(self.h, self.dense())
  let (sin_yaw, cos_yaw) = (@math.sin(camera.yaw), @math.cos(camera.yaw))
  let (sin_pitch, cos_pitch) = (
    @math.sin(camera.pitch),
    @math.cos(camera.pitch),
  )
  // Screen right and screen up as world directions.
  let right : Vec3 = { x: cos_yaw, y: 0.0, z: sin_yaw, }
  let up : Vec3 = {
    x: sin_pitch * sin_yaw,
    y: cos_pitch,
    z: -sin_pitch * cos_yaw,
  }
  camera.target = camera.target
    .minus(right.scale(dx * units_per_pixel))
    .plus(up.scale(dy * units_per_pixel))
}

///|
/// Zoom by `factor` (above 1 = closer) around screen point (`x`, `y`).
fn App::zoom_at(self : App, factor : Double, x : Double, y : Double) -> Unit {
  if self.spatial {
    self.camera.distance = clamp(self.camera.distance / factor, 50.0, 100000.0)
  } else {
    let zoom = clamp(self.zoom * factor, 0.05 * self.px, 20.0 * self.px)
    let applied = zoom / self.zoom
    // Keep the diagram point under the cursor in place.
    let cx = self.w / 2.0 + self.pan_x
    let cy = self.h / 2.0 + self.pan_y
    self.pan_x += (x - cx) * (1.0 - applied)
    self.pan_y += (y - cy) * (1.0 - applied)
    self.zoom = zoom
  }
}

///|
/// Apply the movement of one pointer from its last position to (`x`, `y`).
fn App::drag(self : App, id : Int32, x : Double, y : Double) -> Unit {
  guard self.pointers.search_by(entry => entry.0 == id) is Some(slot) else {
    return
  }
  let (_, last_x, last_y) = self.pointers[slot]
  let dx = x - last_x
  let dy = y - last_y
  if self.pointers.length() >= 2 {
    // Two fingers: the change of their distance zooms, their movement pans.
    let other = if slot == 0 { 1 } else { 0 }
    let (_, other_x, other_y) = self.pointers[other]
    let before = @math.hypot(last_x - other_x, last_y - other_y)
    let after = @math.hypot(x - other_x, y - other_y)
    if before > 1.0 && after > 1.0 {
      self.zoom_at(after / before, (x + other_x) / 2.0, (y + other_y) / 2.0)
    }
    self.pan(dx / 2.0, dy / 2.0)
  } else if self.panning || !self.spatial {
    self.pan(dx, dy)
  } else {
    let turn = TURN_PER_PIXEL / self.px
    self.camera.yaw += dx * turn
    self.camera.pitch = clamp(
      self.camera.pitch + dy * turn,
      -MAX_PITCH,
      MAX_PITCH,
    )
    self.dragged += dx * turn
  }
  self.pointers[slot] = (id, x, y)
}

///|
fn App::pan(self : App, dx : Double, dy : Double) -> Unit {
  if self.spatial {
    self.pan_camera(dx, dy)
  } else {
    self.pan_x += dx
    self.pan_y += dy
  }
}
