///|
/// Offsets for `count` items on a phyllotaxis (sunflower) spiral: item `k`
/// sits at angle `k * GOLDEN_ANGLE` and radius proportional to `sqrt(k)`.
/// Neighbors end up about `spacing` apart, no two items share a direction,
/// and the offsets are shifted so that their center is the origin.
/// `turn` rotates the whole pattern.
fn spiral_offsets(
  count : Int32,
  spacing : Double,
  turn : Double,
) -> Array[(Double, Double)] {
  let unit = spacing / PHI
  let raw = Array::makei(count, k => {
    let radius = unit * (k.to_double() + 0.5).sqrt()
    let angle = turn + k.to_double() * GOLDEN_ANGLE
    (radius * @math.cos(angle), radius * @math.sin(angle))
  })
  let center_u = mean(raw.map(offset => offset.0))
  let center_w = mean(raw.map(offset => offset.1))
  raw.map(offset => (offset.0 - center_u, offset.1 - center_w))
}

///|
/// Positions across the flow direction for the 3D view, as (`u`, `w`) pairs:
/// `u` is the axis that the flat layout uses inside a rank and `w` is depth.
///
/// Each node hangs below the node that links to it from the nearest earlier
/// rank (`parent`, -1 for roots). The children of one parent are spread on a
/// golden-angle spiral that is centered under the parent and scaled so that
/// their subtrees do not overlap. `footprint[v]` is the space node `v` needs
/// around its center and `order` lists the nodes parents-first.
fn spiral_tree(
  parent : Array[Int32],
  order : Array[Int32],
  footprint : Array[Double],
) -> Array[(Double, Double)] {
  let count = parent.length()
  let children : Array[Array[Int32]] = Array::makei(count, _ => [])
  let roots : Array[Int32] = []
  for node in order {
    if parent[node] < 0 {
      roots.push(node)
    } else {
      children[parent[node]].push(node)
    }
  }
  // Radius of the disc that holds a node together with its whole subtree.
  let reach = footprint.copy()
  let offsets : Array[Array[(Double, Double)]] = Array::makei(count, _ => [])
  let spread = (members : Array[Int32], gap : Double, turn : Double) => {
    let widest = members.fold(init=0.0, (most, node) => {
      @cmp.maximum(most, reach[node])
    })
    spiral_offsets(members.length(), 2.0 * widest + gap, turn)
  }
  let extent = (members : Array[Int32], placed : Array[(Double, Double)]) => {
    let mut farthest = 0.0
    for k, offset in placed {
      let distance = (offset.0 * offset.0 + offset.1 * offset.1).sqrt()
      farthest = @cmp.maximum(farthest, distance + reach[members[k]])
    }
    farthest
  }
  let depth = Array::make(count, 0)
  for node in order {
    if parent[node] >= 0 {
      depth[node] = depth[parent[node]] + 1
    }
  }
  for node in order.rev() {
    if children[node].length() > 0 {
      // Each generation is turned by the golden angle against the one above.
      let turn = (depth[node] + 1).to_double() * GOLDEN_ANGLE
      offsets[node] = spread(children[node], SPACE_4, turn)
      reach[node] = @cmp.maximum(
        reach[node],
        extent(children[node], offsets[node]),
      )
    }
  }
  let position = Array::make(count, (0.0, 0.0))
  // Roots often share their descendants (several sources feeding one
  // node), so spacing them by their largest subtree would scatter them.
  // They are spaced by the average subtree; `compact` separates any nodes
  // that end up too close.
  let average = mean(roots.map(root => reach[root]))
  for k, offset in spiral_offsets(roots.length(), 2.0 * average + SPACE_5, 0.0) {
    position[roots[k]] = offset
  }
  for node in order {
    for k, child in children[node] {
      position[child] = (
        position[node].0 + offsets[node][k].0,
        position[node].1 + offsets[node][k].1,
      )
    }
  }
  position
}
