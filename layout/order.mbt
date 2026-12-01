///|
/// Position of every vertex inside its rank.
fn positions(graph : Layered, layers : Array[Array[Int32]]) -> Array[Int32] {
  let position = Array::make(graph.rank.length(), 0)
  for layer in layers {
    for index, vertex in layer {
      position[vertex] = index
    }
  }
  position
}

///|
/// Number of link segments that cross each other. `position` must match `layers`.
fn count_crossings(
  graph : Layered,
  layers : Array[Array[Int32]],
  position : Array[Int32],
) -> Int32 {
  let mut crossings = 0
  let segments : Array[(Int32, Int32)] = []
  for layer in layers {
    segments.clear()
    for vertex in layer {
      let upper = position[vertex]
      for lower in graph.down[vertex] {
        segments.push((upper, position[lower]))
      }
    }
    let count = segments.length()
    for i in 0..<count {
      let a = segments[i]
      for j in (i + 1)..<count {
        let b = segments[j]
        if (a.0 - b.0) * (a.1 - b.1) < 0 {
          crossings += 1
        }
      }
    }
  }
  crossings
}

///|
fn mean(values : Array[Double]) -> Double {
  values.fold(init=0.0, (sum, value) => sum + value) /
  values.length().to_double()
}

///|
/// Reorder one rank so that each vertex moves toward the average position of
/// its neighbors in the rank above (`use_upper`) or below. Members of the same
/// group stay next to each other; `group` is negative for vertices without one.
fn reorder_layer(
  graph : Layered,
  layer : Array[Int32],
  position : Array[Int32],
  weight : Array[Double],
  group_weight : Array[Double],
  group : (Int32) -> Int32,
  use_upper~ : Bool,
) -> Unit {
  let mut max_group = -1
  for vertex in layer {
    let neighbors = if use_upper {
      graph.up[vertex]
    } else {
      graph.down[vertex]
    }
    weight[vertex] = if neighbors.is_empty() {
      position[vertex].to_double()
    } else {
      let mut sum = 0.0
      for neighbor in neighbors {
        sum += position[neighbor].to_double()
      }
      sum / neighbors.length().to_double()
    }
    let g = group(vertex)
    if g > max_group {
      max_group = g
    }
  }
  if max_group >= 0 {
    let gsum = Array::make(max_group + 1, 0.0)
    let gcnt = Array::make(max_group + 1, 0)
    for vertex in layer {
      let g = group(vertex)
      if g >= 0 {
        gsum[g] += weight[vertex]
        gcnt[g] += 1
      }
    }
    for vertex in layer {
      let g = group(vertex)
      group_weight[vertex] = if g >= 0 {
        gsum[g] / gcnt[g].to_double()
      } else {
        weight[vertex]
      }
    }
  } else {
    for vertex in layer {
      group_weight[vertex] = weight[vertex]
    }
  }
  layer.sort_by((a, b) => {
    let by_group = group_weight[a].compare(group_weight[b])
    if by_group != 0 {
      return by_group
    }
    let ga = group(a)
    let gb = group(b)
    if ga != gb {
      return ga.compare(gb)
    }
    let by_weight = weight[a].compare(weight[b])
    if by_weight != 0 {
      by_weight
    } else {
      position[a].compare(position[b])
    }
  })
  for index, vertex in layer {
    position[vertex] = index
  }
}

///|
/// Reduce link crossings by sweeping down and up through the ranks and
/// keeping the order with the fewest crossings.
fn reduce_crossings(graph : Layered, group : (Int32) -> Int32) -> Unit {
  let layers = graph.layers.map(layer => layer.copy())
  let vertex_count = graph.rank.length()
  let position = positions(graph, layers)
  let weight = Array::make(vertex_count, 0.0)
  let group_weight = Array::make(vertex_count, 0.0)
  let layer_count = layers.length()
  // The first sweep also makes group members adjacent, so the starting
  // order only counts as a candidate when the diagram has no groups.
  let mut best_layers = graph.layers
  let mut best = @int.MAX_VALUE
  for sweep in 0..<24 {
    let downward = sweep % 2 == 0
    if downward {
      for index in 0..<layer_count {
        reorder_layer(
          graph,
          layers[index],
          position,
          weight,
          group_weight,
          group,
          use_upper=true,
        )
      }
    } else {
      for index = layer_count - 1; index >= 0; index = index - 1 {
        reorder_layer(
          graph,
          layers[index],
          position,
          weight,
          group_weight,
          group,
          use_upper=false,
        )
      }
    }
    let crossings = count_crossings(graph, layers, position)
    if crossings < best {
      best = crossings
      best_layers = layers.map(layer => layer.copy())
    }
    if best == 0 {
      break
    }
  }
  graph.layers = best_layers
}
