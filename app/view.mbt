///|
using @layout {type Vec3, type Point, type Layout}

///|
/// Field of view of the 3D camera, top to bottom: 38 degrees keeps the
/// perspective gentle.
const FIELD_OF_VIEW : Double = 0.6632

///|
/// Field of view of the dense arrangement: 24 degrees. Far nodes shrink
/// less, so more labels stay readable at once.
const FIELD_OF_VIEW_DENSE : Double = 0.42

///|
/// Screen position of a point, its distance from the camera and the number
/// of pixels that one diagram unit covers at that distance.
priv struct Projected {
  x : Double
  y : Double
  depth : Double
  scale : Double
}

///|
/// Camera and canvas for one rendering pass.
priv struct View {
  w : Double
  h : Double
  /// Device pixels per CSS pixel; used for the thinnest allowed lines.
  px : Double
  /// True for the flat 2D view, false for the 3D perspective view.
  ortho : Bool
  /// Screen point that the diagram center is drawn at.
  cx : Double
  cy : Double
  /// 2D view: pixels per diagram unit.
  zoom : Double
  /// 3D view: point the camera orbits, its distance and the focal length.
  target : Vec3
  distance : Double
  focal : Double
  sin_yaw : Double
  cos_yaw : Double
  sin_pitch : Double
  cos_pitch : Double
  /// 0 = nodes at their flat positions, 1 = at their spatial positions.
  depth_t : Double
  transparent : Bool
}

///|
fn View::flat(
  w~ : Double,
  h~ : Double,
  px~ : Double,
  zoom~ : Double,
  cx~ : Double,
  cy~ : Double,
  transparent~ : Bool,
) -> View {
  {
    w,
    h,
    px,
    ortho: true,
    cx,
    cy,
    zoom,
    target: { x: 0.0, y: 0.0, z: 0.0, },
    distance: 1.0,
    focal: 1.0,
    sin_yaw: 0.0,
    cos_yaw: 1.0,
    sin_pitch: 0.0,
    cos_pitch: 1.0,
    depth_t: 0.0,
    transparent,
  }
}

///|
/// Perspective view. The orbit target is drawn on the lower golden-section
/// line of the canvas (at 1 / PHI of the height), which leaves the larger
/// part of the canvas above the diagram's center.
fn View::perspective(
  w~ : Double,
  h~ : Double,
  px~ : Double,
  camera~ : Camera,
  depth_t~ : Double,
  transparent~ : Bool,
  dense~ : Bool,
) -> View {
  {
    w,
    h,
    px,
    ortho: false,
    cx: w / 2.0,
    // Dense: the middle of the area that the toolbars leave free.
    cy: if dense {
      (h + (@layout.SPACE_6 - @layout.SPACE_3) * px) / 2.0
    } else {
      h / @layout.PHI
    },
    zoom: 1.0,
    target: camera.target,
    distance: camera.distance,
    focal: focal_length(h, dense),
    sin_yaw: @math.sin(camera.yaw),
    cos_yaw: @math.cos(camera.yaw),
    sin_pitch: @math.sin(camera.pitch),
    cos_pitch: @math.cos(camera.pitch),
    depth_t,
    transparent,
  }
}

///|
fn focal_length(canvas_height : Double, dense : Bool) -> Double {
  let field = if dense { FIELD_OF_VIEW_DENSE } else { FIELD_OF_VIEW }
  canvas_height / 2.0 / @math.tan(field / 2.0)
}

///|
/// World point relative to the orbit target, turned by the camera yaw.
/// Nodes always face the camera sideways, so their geometry is built in
/// this space: x = right, y = up, z = toward the camera (before pitch).
fn View::to_yawed(self : View, point : Vec3) -> Vec3 {
  let d = point.minus(self.target)
  {
    x: d.x * self.cos_yaw + d.z * self.sin_yaw,
    y: d.y,
    z: -d.x * self.sin_yaw + d.z * self.cos_yaw,
  }
}

///|
/// Camera position in yawed space.
fn View::eye(self : View) -> Vec3 {
  {
    x: 0.0,
    y: self.distance * self.sin_pitch,
    z: self.distance * self.cos_pitch,
  }
}

///|
/// Project a point in yawed space to the screen.
fn View::project(self : View, v : Vec3) -> Projected {
  if self.ortho {
    return {
      x: self.cx + v.x * self.zoom,
      y: self.cy - v.y * self.zoom,
      depth: 1.0,
      scale: self.zoom,
    }
  }
  let y = v.y * self.cos_pitch - v.z * self.sin_pitch
  let z = v.y * self.sin_pitch + v.z * self.cos_pitch
  let depth = @cmp.maximum(self.distance - z, 1.0)
  let scale = self.focal / depth
  { x: self.cx + v.x * scale, y: self.cy - y * scale, depth, scale, }
}

///|
/// The one depth-cue curve: 1 at the orbit target and nearer, then falling
/// with 1 / distance exactly like the perspective scale. Fog, shadow
/// opacity and label opacity all use this value, and line widths use the
/// perspective scale itself, so every cue fades at the same rate.
fn View::presence(self : View, depth : Double) -> Double {
  if self.ortho {
    1.0
  } else {
    clamp(self.distance / depth, 0.0, 1.0)
  }
}

///|
/// Orbit camera of the 3D view. Angles are in radians.
priv struct Camera {
  mut yaw : Double
  mut pitch : Double
  mut distance : Double
  mut target : Vec3
}

///|
/// Default camera angles: a quarter turn divided by PHI^2 sideways
/// (about 34 degrees) and by PHI^3 downward (about 21 degrees).
fn Camera::Camera() -> Camera {
  let quarter = @math.PI / 2.0
  let phi = @layout.PHI
  {
    yaw: -quarter / phi / phi,
    pitch: quarter / phi / phi / phi,
    distance: 1000.0,
    target: { x: 0.0, y: 0.0, z: 0.0, },
  }
}

///|
/// Camera between `self` and `other`; `t` runs from 0 to 1.
fn Camera::blend(self : Camera, other : Camera, t : Double) -> Camera {
  let between = (a : Double, b : Double) => a + (b - a) * t
  {
    yaw: between(self.yaw, other.yaw),
    pitch: between(self.pitch, other.pitch),
    distance: between(self.distance, other.distance),
    target: self.target.lerp(other.target, t),
  }
}

///|
/// Ease-out timing: fast start, gentle stop. `t` runs from 0 to 1.
fn ease_out(t : Double) -> Double {
  let rest = 1.0 - clamp(t, 0.0, 1.0)
  1.0 - rest * rest * rest
}
