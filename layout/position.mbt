///|
/// Place items on a line as close as possible to their `desired` coordinates
/// (least squares) while keeping their order. `separation[k]` is the smallest
/// allowed distance between item `k - 1` and item `k`.
fn place_in_order(
  desired : Array[Double],
  separation : Array[Double],
) -> Array[Double] {
  // Subtracting the cumulative separation turns the problem into
  // "find a non-decreasing sequence closest to the targets", which the
  // pool-adjacent-violators method solves by merging neighbors that are out
  // of order into blocks that share their average.
  let offsets : Array[Double] = []
  for k in 0..<desired.length() {
    offsets.push(if k == 0 { 0.0 } else { offsets[k - 1] + separation[k] })
  }
  let block_sum : Array[Double] = []
  let block_size : Array[Int32] = []
  for k, value in desired {
    block_sum.push(value - offsets[k])
    block_size.push(1)
    while block_sum.length() > 1 {
      let last = block_sum.length() - 1
      let previous_mean = block_sum[last - 1] / block_size[last - 1].to_double()
      let last_mean = block_sum[last] / block_size[last].to_double()
      if previous_mean <= last_mean {
        break
      }
      block_sum[last - 1] += block_sum[last]
      block_size[last - 1] += block_size[last]
      ignore(block_sum.pop())
      ignore(block_size.pop())
    }
  }
  let result : Array[Double] = []
  for block, sum in block_sum {
    for _ in 0..<block_size[block] {
      result.push(
        sum / block_size[block].to_double() + offsets[result.length()],
      )
    }
  }
  result
}

///|
/// Coordinate of every vertex along its rank. Vertices keep the order found
/// by the crossing reduction and move toward their neighbors in other ranks,
/// which centers parents over children and straightens long links.
fn assign_order_coordinates(
  graph : Layered,
  separation : (Int32, Int32) -> Double,
) -> Array[Double] {
  let coordinate = Array::make(graph.rank.length(), 0.0)
  fn place(layer : Array[Int32], mode : Int32) -> Unit {
    // mode: 0 = keep current, 1 = up, 2 = down, 3 = up + down
    let desired = layer.map(vertex => {
      let mut sum = 0.0
      let mut count = 0
      if mode == 1 || mode == 3 {
        for neighbor in graph.up[vertex] {
          sum += coordinate[neighbor]
          count += 1
        }
      }
      if mode == 2 || mode == 3 {
        for neighbor in graph.down[vertex] {
          sum += coordinate[neighbor]
          count += 1
        }
      }
      if count == 0 {
        coordinate[vertex]
      } else {
        sum / count.to_double()
      }
    })
    let gaps = layer.mapi((k, vertex) => {
      if k == 0 {
        0.0
      } else {
        separation(layer[k - 1], vertex)
      }
    })
    for k, value in place_in_order(desired, gaps) {
      coordinate[layer[k]] = value
    }
  }

  let layers = graph.layers
  // Start with every rank packed tightly around zero.
  for layer in layers {
    place(layer, 0)
    let center = (coordinate[layer[0]] + coordinate[layer[layer.length() - 1]]) /
      2.0
    for vertex in layer {
      coordinate[vertex] -= center
    }
  }
  for _ in 0..<8 {
    for layer in layers {
      place(layer, 1)
    }
    for i = layers.length() - 1; i >= 0; i = i - 1 {
      place(layers[i], 2)
    }
  }
  for _ in 0..<6 {
    for layer in layers {
      place(layer, 3)
    }
  }
  coordinate
}

///|
/// Center coordinate of every rank along the flow direction.
/// `thickness[r]` is the size of the largest node in rank `r` and `gap[r]`
/// the free space between rank `r` and rank `r + 1`.
fn assign_rank_coordinates(
  thickness : Array[Double],
  gap : Array[Double],
) -> Array[Double] {
  let centers : Array[Double] = []
  for r, size in thickness {
    centers.push(
      if r == 0 {
        0.0
      } else {
        centers[r - 1] + thickness[r - 1] / 2.0 + gap[r - 1] + size / 2.0
      },
    )
  }
  centers
}
