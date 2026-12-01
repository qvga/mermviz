///|
/// 2D point in diagram units. The y axis points down, as on a canvas.
#derive(Eq, Debug)
pub(all) struct Point {
  x : Double
  y : Double
}

///|
pub fn Point::lerp(self : Point, other : Point, t : Double) -> Point {
  { x: self.x + (other.x - self.x) * t, y: self.y + (other.y - self.y) * t, }
}

///|
pub fn Point::distance(self : Point, other : Point) -> Double {
  let dx = other.x - self.x
  let dy = other.y - self.y
  (dx * dx + dy * dy).sqrt()
}

///|
/// 3D point in diagram units. The y axis points up and z points to the viewer.
#derive(Eq, Debug)
pub(all) struct Vec3 {
  x : Double
  y : Double
  z : Double
}

///|
pub fn Vec3::plus(self : Vec3, other : Vec3) -> Vec3 {
  { x: self.x + other.x, y: self.y + other.y, z: self.z + other.z, }
}

///|
pub fn Vec3::minus(self : Vec3, other : Vec3) -> Vec3 {
  { x: self.x - other.x, y: self.y - other.y, z: self.z - other.z, }
}

///|
pub fn Vec3::scale(self : Vec3, factor : Double) -> Vec3 {
  { x: self.x * factor, y: self.y * factor, z: self.z * factor, }
}

///|
pub fn Vec3::lerp(self : Vec3, other : Vec3, t : Double) -> Vec3 {
  self.plus(other.minus(self).scale(t))
}

///|
pub fn Vec3::length(self : Vec3) -> Double {
  (self.x * self.x + self.y * self.y + self.z * self.z).sqrt()
}

///|
/// Axis-aligned rectangle given by its top-left corner and size.
#derive(Eq, Debug)
pub(all) struct Rect {
  x : Double
  y : Double
  w : Double
  h : Double
}

///|
/// Smallest and largest coordinates seen so far on both axes.
priv struct Bounds {
  mut min_x : Double
  mut min_y : Double
  mut max_x : Double
  mut max_y : Double
}

///|
fn Bounds::Bounds() -> Bounds {
  {
    min_x: @double.infinity,
    min_y: @double.infinity,
    max_x: @double.neg_infinity,
    max_y: @double.neg_infinity,
  }
}

///|
fn Bounds::add_box(
  self : Bounds,
  center : Point,
  w : Double,
  h : Double,
) -> Unit {
  self.min_x = @cmp.minimum(self.min_x, center.x - w / 2.0)
  self.max_x = @cmp.maximum(self.max_x, center.x + w / 2.0)
  self.min_y = @cmp.minimum(self.min_y, center.y - h / 2.0)
  self.max_y = @cmp.maximum(self.max_y, center.y + h / 2.0)
}

///|
fn Bounds::add_rect(self : Bounds, rect : Rect) -> Unit {
  self.add_box(
    { x: rect.x + rect.w / 2.0, y: rect.y + rect.h / 2.0, },
    rect.w,
    rect.h,
  )
}

///|
fn Bounds::is_empty(self : Bounds) -> Bool {
  self.min_x > self.max_x
}

///|
fn Bounds::to_rect(self : Bounds) -> Rect {
  {
    x: self.min_x,
    y: self.min_y,
    w: self.max_x - self.min_x,
    h: self.max_y - self.min_y,
  }
}
