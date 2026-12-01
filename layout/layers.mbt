///|
/// Graph split into ranks. Vertices `0..<real_count` are diagram nodes; the
/// rest are helper vertices placed where a long link crosses a rank.
priv struct Layered {
  real_count : Int32
  rank : Array[Int32]
  /// Neighbors in the previous rank.
  up : Array[Array[Int32]]
  /// Neighbors in the next rank.
  down : Array[Array[Int32]]
  mut layers : Array[Array[Int32]]
  /// Per diagram link: its helper vertices, ordered from `from` to `to`.
  chains : Array[Array[Int32]]
}

///|
fn Layered::is_real(self : Layered, vertex : Int32) -> Bool {
  vertex < self.real_count
}

///|
fn Layered::add_vertex(self : Layered, rank : Int32) -> Int32 {
  self.rank.push(rank)
  self.up.push([])
  self.down.push([])
  self.rank.length() - 1
}

///|
fn Layered::connect(self : Layered, upper : Int32, lower : Int32) -> Unit {
  self.down[upper].push(lower)
  self.up[lower].push(upper)
}

///|
/// Rank the nodes and split every link into segments between adjacent ranks.
fn build_layers(diagram : @mermaid.Diagram) -> Layered {
  let node_count = diagram.nodes.length()
  // Self links do not constrain ranks.
  let links = diagram.edges.map(edge => Link::{
    from: edge.from,
    to: edge.to,
    min_len: if edge.from == edge.to {
      0
    } else {
      edge.min_len
    },
  })
  let ranked = [
    ..links.filter(link => link.from != link.to),
    ..subgraph_order_links(diagram),
  ]
  let reversed = find_back_links(node_count, ranked)
  let acyclic = ranked.mapi((index, link) => {
    if reversed[index] {
      Link::{ from: link.to, to: link.from, min_len: link.min_len, }
    } else {
      link
    }
  })
  let rank = assign_ranks(node_count, acyclic)
  let graph = Layered::{
    real_count: node_count,
    rank,
    up: Array::makei(node_count, _ => []),
    down: Array::makei(node_count, _ => []),
    layers: [],
    chains: [],
  }
  for link in links {
    let (upper, lower) = if rank[link.from] <= rank[link.to] {
      (link.from, link.to)
    } else {
      (link.to, link.from)
    }
    let chain : Array[Int32] = []
    if upper != lower {
      let mut previous = upper
      for r in (rank[upper] + 1)..<rank[lower] {
        let helper = graph.add_vertex(r)
        graph.connect(previous, helper)
        chain.push(helper)
        previous = helper
      }
      graph.connect(previous, lower)
    }
    if upper != link.from {
      chain.rev_in_place()
    }
    graph.chains.push(chain)
  }
  graph.layers = initial_layers(graph)
  graph
}

///|
/// Fill the ranks in depth-first order, which keeps each subtree together
/// and gives the crossing reduction a good starting point.
fn initial_layers(graph : Layered) -> Array[Array[Int32]] {
  let rank_count = graph.rank.fold(init=0, (most, r) => {
    @cmp.maximum(most, r + 1)
  })
  let layers : Array[Array[Int32]] = Array::makei(rank_count, _ => [])
  let visited = Array::make(graph.rank.length(), false)
  fn visit(vertex : Int32) -> Unit {
    if visited[vertex] {
      return
    }
    visited[vertex] = true
    layers[graph.rank[vertex]].push(vertex)
    for next in graph.down[vertex] {
      visit(next)
    }
  }

  for vertex in 0..<graph.rank.length() {
    visit(vertex)
  }
  layers
}

///|
/// Extra ranking constraints that keep subgraph frames apart: when a link
/// leaves one outermost subgraph and enters another one (or a node outside
/// any subgraph), every node of the first is ranked before every node of
/// the second. These links are not drawn.
fn subgraph_order_links(diagram : @mermaid.Diagram) -> Array[Link] {
  let sub_count = diagram.subgraphs.length()
  if sub_count == 0 {
    return []
  }
  let roots = diagram.nodes.map(node => root_subgraph(diagram, node.subgraph))
  let members : Array[Array[Int32]] = Array::makei(sub_count, _ => [])
  for node, root in roots {
    if root >= 0 {
      members[root].push(node)
    }
  }
  // Each node belongs to one disjoint bucket: either its root subgraph
  // `0..<sub_count`, or its own singleton bucket `sub_count + node`.
  let bucket_count = sub_count + diagram.nodes.length()
  let bucket_of = (node : Int32) => {
    if roots[node] >= 0 {
      roots[node]
    } else {
      sub_count + node
    }
  }
  let seen_targets : Array[Array[Int32]] = Array::makei(bucket_count, _ => [])
  let extra : Array[Link] = []
  for edge in diagram.edges {
    if roots[edge.from] == roots[edge.to] || edge.from == edge.to {
      continue
    }
    let bf = bucket_of(edge.from)
    let bt = bucket_of(edge.to)
    if seen_targets[bf].contains(bt) {
      continue
    }
    seen_targets[bf].push(bt)
    let froms = if roots[edge.from] >= 0 {
      members[roots[edge.from]]
    } else {
      [edge.from]
    }
    let tos = if roots[edge.to] >= 0 {
      members[roots[edge.to]]
    } else {
      [edge.to]
    }
    for from in froms {
      for to in tos {
        extra.push({ from, to, min_len: 1, })
      }
    }
  }
  extra
}
