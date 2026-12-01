///|
/// Sample a natural cubic spline through `points`. The curve passes through
/// every point with continuous direction and continuous curvature, so there
/// is no kink at a waypoint. Two points give a straight line.
pub fn smooth_path(
  points : Array[Vec3],
  samples_per_span~ : Int32 = 12,
) -> Array[Vec3] {
  let n = points.length()
  if n < 3 {
    return points.copy()
  }
  // Parameter = distance along the polyline, so uneven spacing does not
  // cause overshoot.
  let span = Array::make(n - 1, 0.0)
  for i in 0..<(n - 1) {
    span[i] = @cmp.maximum(points[i + 1].minus(points[i]).length(), 1.0e-6)
  }
  // Factor the tridiagonal spline matrix once and solve for x, y and z together.
  let c = Array::make(n, 0.0)
  let dx = Array::make(n, 0.0)
  let dy = Array::make(n, 0.0)
  let dz = Array::make(n, 0.0)
  for i in 1..<(n - 1) {
    let h0 = span[i - 1]
    let h1 = span[i]
    let pivot = 2.0 * (h0 + h1) - h0 * c[i - 1]
    c[i] = h1 / pivot
    let rx = 6.0 *
      (
        (points[i + 1].x - points[i].x) / h1 -
        (points[i].x - points[i - 1].x) / h0
      )
    let ry = 6.0 *
      (
        (points[i + 1].y - points[i].y) / h1 -
        (points[i].y - points[i - 1].y) / h0
      )
    let rz = 6.0 *
      (
        (points[i + 1].z - points[i].z) / h1 -
        (points[i].z - points[i - 1].z) / h0
      )
    dx[i] = (rx - h0 * dx[i - 1]) / pivot
    dy[i] = (ry - h0 * dy[i - 1]) / pivot
    dz[i] = (rz - h0 * dz[i - 1]) / pivot
  }
  let mx = Array::make(n, 0.0)
  let my = Array::make(n, 0.0)
  let mz = Array::make(n, 0.0)
  for i = n - 2; i >= 1; i = i - 1 {
    mx[i] = dx[i] - c[i] * mx[i + 1]
    my[i] = dy[i] - c[i] * my[i + 1]
    mz[i] = dz[i] - c[i] * mz[i + 1]
  }
  let path : Array[Vec3] = Array(capacity=(n - 1) * samples_per_span + 1)
  path.push(points[0])
  let inv_steps = 1.0 / samples_per_span.to_double()
  for i in 0..<(n - 1) {
    let h = span[i]
    let h2_6 = h * h / 6.0
    let p0 = points[i]
    let p1 = points[i + 1]
    for step in 1..<=samples_per_span {
      let b = step.to_double() * inv_steps
      let a = 1.0 - b
      let fa = (a * a * a - a) * h2_6
      let fb = (b * b * b - b) * h2_6
      path.push({
        x: a * p0.x + b * p1.x + fa * mx[i] + fb * mx[i + 1],
        y: a * p0.y + b * p1.y + fa * my[i] + fb * my[i + 1],
        z: a * p0.z + b * p1.z + fa * mz[i] + fb * mz[i + 1],
      })
    }
  }
  path
}

///|
/// Sample an S-shaped cubic Bezier from `from` to `to` that leaves and
/// arrives along `axis` (a unit vector). The handle length is the distance
/// along `axis` divided by PHI^2.
pub fn s_curve(
  from : Vec3,
  to : Vec3,
  axis : Vec3,
  samples~ : Int32 = 20,
) -> Array[Vec3] {
  let delta = to.minus(from)
  let along = delta.x * axis.x + delta.y * axis.y + delta.z * axis.z
  let handle = axis.scale(along / PHI / PHI)
  let c1 = from.plus(handle)
  let c2 = to.minus(handle)
  Array::makei(samples + 1, i => {
    let t = i.to_double() / samples.to_double()
    let s = 1.0 - t
    from
    .scale(s * s * s)
    .plus(c1.scale(3.0 * s * s * t))
    .plus(c2.scale(3.0 * s * t * t))
    .plus(to.scale(t * t * t))
  })
}

///|
/// Right-angled route through `points`, as in an organization chart: every
/// leg first runs along `axis` (a unit vector, the flow direction) for half
/// of its length, then across, then along `axis` again. Legs that leave one
/// node therefore share their first part.
pub fn elbow_path(points : Array[Vec3], axis : Vec3) -> Array[Vec3] {
  let path = [points[0]]
  for index in 1..<points.length() {
    let from = points[index - 1]
    let to = points[index]
    let delta = to.minus(from)
    let along = delta.x * axis.x + delta.y * axis.y + delta.z * axis.z
    let first = from.plus(axis.scale(along / 2.0))
    let second = to.minus(axis.scale(along / 2.0))
    // A leg along the flow has no part across it and needs no corners.
    let corners = if second.minus(first).length() > 1.0e-6 {
      [first, second, to]
    } else {
      [to]
    }
    for point in corners {
      // Skip corners that coincide, as on a leg that is already straight.
      if point.minus(path[path.length() - 1]).length() > 1.0e-6 {
        path.push(point)
      }
    }
  }
  path
}

///|
/// Replace every corner of the polyline `points` by an arc that starts and
/// ends `radius` away from the corner, or half a leg away when the leg is
/// shorter than twice the radius.
pub fn round_corners(
  points : Array[Vec3],
  radius : Double,
  samples~ : Int32 = 6,
) -> Array[Vec3] {
  if points.length() < 3 {
    return points.copy()
  }
  let path = [points[0]]
  for index in 1..<(points.length() - 1) {
    let corner = points[index]
    let before = points[index - 1].minus(corner)
    let after = points[index + 1].minus(corner)
    let before_len = before.length()
    let after_len = after.length()
    let enter = corner.plus(
      before.scale(@cmp.minimum(radius, before_len / 2.0) / before_len),
    )
    let leave = corner.plus(
      after.scale(@cmp.minimum(radius, after_len / 2.0) / after_len),
    )
    // Quadratic Bezier from `enter` to `leave` with the corner as handle.
    for step in 0..<=samples {
      let t = step.to_double() / samples.to_double()
      let s = 1.0 - t
      path.push(
        enter
        .scale(s * s)
        .plus(corner.scale(2.0 * s * t))
        .plus(leave.scale(t * t)),
      )
    }
  }
  path.push(points[points.length() - 1])
  path
}
