///|
/// Link reduced to what the layered layout needs.
priv struct Link {
  from : Int32
  to : Int32
  min_len : Int32
}

///|
/// Mark the links that close a cycle. Following every other link in its own
/// direction and the marked links backwards gives a graph without cycles.
fn find_back_links(node_count : Int32, links : Array[Link]) -> Array[Bool] {
  let outgoing : Array[Array[Int32]] = Array::makei(node_count, _ => [])
  for index, link in links {
    outgoing[link.from].push(index)
  }
  let reversed = Array::make(links.length(), false)
  // 0 = not visited, 1 = on the current path, 2 = finished
  let state = Array::make(node_count, 0)
  fn visit(node : Int32) -> Unit {
    state[node] = 1
    for index in outgoing[node] {
      let next = links[index].to
      if state[next] == 1 {
        reversed[index] = true
      } else if state[next] == 0 {
        visit(next)
      }
    }
    state[node] = 2
  }

  for node in 0..<node_count {
    if state[node] == 0 {
      visit(node)
    }
  }
  reversed
}

///|
/// Give each node a rank so that every link points from a lower rank to a
/// higher rank and spans at least `min_len` ranks. `links` must be acyclic.
fn assign_ranks(node_count : Int32, links : Array[Link]) -> Array[Int32] {
  let outgoing : Array[Array[Link]] = Array::makei(node_count, _ => [])
  let incoming_count = Array::make(node_count, 0)
  for link in links {
    outgoing[link.from].push(link)
    incoming_count[link.to] += 1
  }
  let is_source = incoming_count.map(count => count == 0)
  let rank = Array::make(node_count, 0)
  let order = (0).until(node_count).filter(node => is_source[node]).collect()
  // `order` grows while it is read: it becomes a topological order.
  let mut next = 0
  while next < order.length() {
    let node = order[next]
    next += 1
    for link in outgoing[node] {
      rank[link.to] = @cmp.maximum(rank[link.to], rank[node] + link.min_len)
      incoming_count[link.to] -= 1
      if incoming_count[link.to] == 0 {
        order.push(link.to)
      }
    }
  }
  // Move each source down next to its nearest target, so that a late entry
  // point is not placed in the first rank far from the nodes it links to.
  for node in order {
    if is_source[node] && outgoing[node].length() > 0 {
      rank[node] = outgoing[node].fold(init=@int.MAX_VALUE, (lowest, link) => {
        @cmp.minimum(lowest, rank[link.to] - link.min_len)
      })
    }
  }
  rank
}
