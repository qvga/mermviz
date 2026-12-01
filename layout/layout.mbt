///|
/// Positions and sizes of everything in a diagram, for the flat (2D) view
/// and for the spatial (3D) view.
pub struct Layout {
  diagram : @mermaid.Diagram
  /// Node width (`x`) and height (`y`).
  sizes : Array[Point]
  /// Node label split into lines.
  lines : Array[Array[String]]
  outlines : Array[Outline]
  /// Node centers in the flat view; the diagram starts at (0, 0).
  flat : Array[Point]
  /// Node centers in the spatial view, see `Layout::to_3d`.
  spatial : Array[Vec3]
  /// Per link: points between its two nodes that the flat route passes.
  routes : Array[Array[Point]]
  edge_labels : Array[Array[String]]
  edge_label_sizes : Array[Point]
  /// Per subgraph: its frame in the flat view, `None` when it has no nodes.
  clusters : Array[Rect?]
  /// Per subgraph: its nodes, including those of nested subgraphs.
  members : Array[Array[Int32]]
  /// Center of the diagram title in the flat view.
  title_at : Point
  width : Double
  height : Double
  /// True when links follow a flow direction and are drawn as S-curves.
  flowing : Bool
}

///|
/// Flat-view point as a 3D point: centered on the origin, y up, z = 0.
pub fn Layout::to_3d(self : Layout, point : Point) -> Vec3 {
  { x: point.x - self.width / 2.0, y: self.height / 2.0 - point.y, z: 0.0, }
}

///|
/// Unit vector of the flow direction in 3D.
pub fn Layout::flow_axis(self : Layout) -> Vec3 {
  match self.diagram.direction {
    TopDown => { x: 0.0, y: -1.0, z: 0.0, }
    BottomUp => { x: 0.0, y: 1.0, z: 0.0, }
    LeftRight => { x: 1.0, y: 0.0, z: 0.0, }
    RightLeft => { x: -1.0, y: 0.0, z: 0.0, }
  }
}

///|
/// Node centers before the diagram is moved to start at (0, 0).
priv struct Draft {
  centers : Array[Point]
  routes : Array[Array[Point]]
  /// (`u`, `w`) offsets for the spatial view, or the depth of each node.
  depth : Array[Depth]
  flowing : Bool
}

///|
priv enum Depth {
  /// Keep the flat position and move toward the viewer.
  Forward(Double)
  /// Replace the coordinate across the flow by `u` and move `w` forward.
  Across(u~ : Double, w~ : Double)
}

///|
/// Lay out `diagram`. `measure` returns the width of a line of text.
pub fn Layout::compute(
  diagram : @mermaid.Diagram,
  measure~ : Measure,
  arrangement~ : Arrangement = Golden,
) -> Layout {
  let nodes = diagram.nodes
  let lines = nodes.map(node => {
    if node.place is Auto {
      label_lines(node.label, FONT_NODE, measure)
    } else {
      node.label.split("\n").map(line => line.to_owned()).collect()
    }
  })
  let sizes = nodes.mapi((index, node) => {
    let text = text_block(lines[index], FONT_NODE, measure)
    let fitted = node_size(node.shape, text.x, text.y)
    match node.place {
      At(w~, h~, ..) =>
        Point::{
          x: if w > 0.0 {
            w
          } else {
            fitted.x
          },
          y: if h > 0.0 {
            h
          } else {
            fitted.y
          },
        }
      _ => fitted
    }
  })
  let edge_labels = diagram.edges.map(edge => {
    if edge.label == "" {
      []
    } else {
      edge.label.split("\n").map(line => line.to_owned()).collect()
    }
  })
  let edge_label_sizes = edge_labels.map(label => {
    if label.is_empty() {
      Point::{ x: 0.0, y: 0.0, }
    } else {
      let text = text_block(label, FONT_SMALL, measure)
      Point::{ x: text.x + SPACE_2, y: text.y + SPACE_1 / 2.0, }
    }
  })
  let draft = if nodes.all(node => node.place is Auto) {
    layered_draft(diagram, sizes, edge_label_sizes, arrangement)
  } else {
    placed_draft(diagram, sizes)
  }
  let members = subgraph_members(diagram)
  let clusters = cluster_rects(diagram, members, draft.centers, sizes, measure)
  // Bounds of everything that is drawn in the flat view.
  let bounds = Bounds()
  for index, center in draft.centers {
    bounds.add_box(center, sizes[index].x, sizes[index].y)
  }
  for cluster in clusters {
    if cluster is Some(rect) {
      bounds.add_rect(rect)
    }
  }
  for index, edge in diagram.edges {
    let path = [
      draft.centers[edge.from],
      ..draft.routes[index],
      draft.centers[edge.to],
    ]
    let middle = path[(path.length() - 1) / 2].lerp(
      path[path.length() / 2],
      0.5,
    )
    bounds.add_box(middle, edge_label_sizes[index].x, edge_label_sizes[index].y)
    if edge.from == edge.to {
      // Room for the loop that a self link draws beside its node.
      bounds.add_box(
        middle,
        sizes[edge.from].x + 2.0 * SPACE_5,
        sizes[edge.from].y,
      )
    }
  }
  if bounds.is_empty() {
    bounds.add_box({ x: 0.0, y: 0.0, }, 0.0, 0.0)
  }
  let content = bounds.to_rect()
  let title_size = if diagram.title == "" {
    Point::{ x: 0.0, y: 0.0, }
  } else {
    Point::{
      x: measure(diagram.title, FONT_TITLE),
      y: line_height(FONT_TITLE) + SPACE_2,
    }
  }
  let margin = SPACE_4
  let width = @cmp.maximum(content.w, title_size.x) + 2.0 * margin
  let height = content.h + title_size.y + 2.0 * margin
  let shift_x = (width - content.w) / 2.0 - content.x
  let shift_y = margin + title_size.y - content.y
  let moved = (point : Point) => Point::{
    x: point.x + shift_x,
    y: point.y + shift_y,
  }
  let flat = draft.centers.map(moved)
  let layout = Layout::{
    diagram,
    sizes,
    lines,
    outlines: nodes.mapi((index, node) => {
      outline(node.shape, sizes[index].x, sizes[index].y)
    }),
    flat,
    spatial: [],
    routes: draft.routes.map(route => route.map(moved)),
    edge_labels,
    edge_label_sizes,
    clusters: clusters.map(cluster => {
      cluster.map(rect => Rect::{
        ..rect,
        x: rect.x + shift_x,
        y: rect.y + shift_y,
      })
    }),
    members,
    title_at: { x: width / 2.0, y: margin + line_height(FONT_TITLE) / 2.0, },
    width,
    height,
    flowing: draft.flowing,
  }
  let horizontal = diagram.direction is (LeftRight | RightLeft)
  for index, point in flat {
    let base = layout.to_3d(point)
    layout.spatial.push(
      match draft.depth[index] {
        Forward(z) => { ..base, z, }
        Across(u~, w~) =>
          if horizontal {
            { x: base.x, y: -u, z: w, }
          } else {
            { x: u, y: base.y, z: w, }
          }
      },
    )
  }
  layout
}

///|
/// Layered layout for diagrams whose nodes all use `Place::Auto`.
fn layered_draft(
  diagram : @mermaid.Diagram,
  sizes : Array[Point],
  edge_label_sizes : Array[Point],
  arrangement : Arrangement,
) -> Draft {
  let graph = build_layers(diagram)
  let roots = diagram.nodes.map(node => root_subgraph(diagram, node.subgraph))
  let group = (vertex : Int32) => {
    if graph.is_real(vertex) {
      roots[vertex]
    } else {
      -1
    }
  }
  reduce_crossings(graph, group)
  let horizontal = diagram.direction is (LeftRight | RightLeft)
  // Size across the flow direction, and size along it.
  let breadth = (vertex : Int32) => {
    if !graph.is_real(vertex) {
      0.0
    } else if horizontal {
      sizes[vertex].y
    } else {
      sizes[vertex].x
    }
  }
  let order_coordinate = assign_order_coordinates(graph, (a, b) => {
    let gap = if !graph.is_real(a) || !graph.is_real(b) {
      SPACE_3
    } else if group(a) != group(b) {
      SPACE_5
    } else {
      SPACE_4
    }
    (breadth(a) + breadth(b)) / 2.0 + gap
  })
  // Size along the flow direction.
  let extent = (vertex : Int32) => {
    if !graph.is_real(vertex) {
      0.0
    } else if horizontal {
      sizes[vertex].x
    } else {
      sizes[vertex].y
    }
  }
  let tallest = graph.layers.map(layer => {
    layer.fold(init=0.0, (most, vertex) => @cmp.maximum(most, extent(vertex)))
  })
  let wrapped = if arrangement is Dense {
    wrap_ranks(graph, order_coordinate, breadth)
  } else {
    {
      across: order_coordinate.copy(),
      row: Array::make(graph.rank.length(), 0),
      rows: graph.layers.map(_ => 1),
    }
  }
  // A wrapped rank is as thick as all its rows together.
  let row_pitch = (rank : Int32) => tallest[rank] + SPACE_3
  let thickness = tallest.mapi((rank, size) => {
    size + (wrapped.rows[rank] - 1).to_double() * row_pitch(rank)
  })
  // A labeled link needs room for its label in the gap that holds its middle.
  let gap = Array::make(graph.layers.length(), SPACE_5)
  for index, edge in diagram.edges {
    let low = @cmp.minimum(graph.rank[edge.from], graph.rank[edge.to])
    let high = @cmp.maximum(graph.rank[edge.from], graph.rank[edge.to])
    if low < high {
      let label = edge_label_sizes[index]
      let extent = if horizontal { label.x } else { label.y }
      let middle = (low + high - 1) / 2
      gap[middle] = @cmp.maximum(gap[middle], SPACE_5 + extent / PHI)
    }
  }
  let rank_coordinate = assign_rank_coordinates(thickness, gap)
  let center = (vertex : Int32) => {
    let rank = graph.rank[vertex]
    let across = wrapped.across[vertex]
    let row = wrapped.row[vertex].to_double()
    let along = rank_coordinate[rank] +
      (row - (wrapped.rows[rank] - 1).to_double() / 2.0) * row_pitch(rank)
    match diagram.direction {
      TopDown => Point::{ x: across, y: along, }
      BottomUp => Point::{ x: across, y: -along, }
      LeftRight => Point::{ x: along, y: across, }
      RightLeft => Point::{ x: -along, y: across, }
    }
  }
  let count = diagram.nodes.length()
  // Spatial view: each node hangs below the node that links to it from the
  // nearest earlier rank.
  let parent = Array::make(count, -1)
  for edge in diagram.edges {
    let (upper, lower) = if graph.rank[edge.from] < graph.rank[edge.to] {
      (edge.from, edge.to)
    } else {
      (edge.to, edge.from)
    }
    if graph.rank[upper] < graph.rank[lower] &&
      (parent[lower] < 0 || graph.rank[upper] > graph.rank[parent[lower]]) {
      parent[lower] = upper
    }
  }
  let order = (0).until(count).collect()
  order.sort_by((a, b) => {
    let by_rank = graph.rank[a].compare(graph.rank[b])
    if by_rank != 0 {
      by_rank
    } else {
      order_coordinate[a].compare(order_coordinate[b])
    }
  })
  let footprint = sizes.map(size => {
    // A node turns to face the viewer, so its width sweeps a circle.
    (if horizontal { @cmp.maximum(size.x, size.y) } else { size.x }) / 2.0
  })
  let flat_reach = (0)
    .until(count)
    .fold(init=0.0, (most, node) => {
      @cmp.maximum(most, order_coordinate[node].abs() + footprint[node])
    })
  let spiral = (limit : Double) => {
    let compacted = compact(
      spiral_tree(parent, order, footprint),
      footprint,
      graph.rank,
      limit,
    )
    let placed = if horizontal {
      // Ranks run along x. A node that is far in front of its neighbor in
      // the next rank moves over it on screen when the camera is turned, so
      // the depth is kept within half a rank step to both sides.
      let ranks = rank_coordinate.length()
      let step = if ranks > 1 {
        (rank_coordinate[ranks - 1] - rank_coordinate[0]) /
        (ranks - 1).to_double()
      } else {
        0.0
      }
      let deepest = compacted.fold(init=0.0, (most, offset) => {
        @cmp.maximum(most, offset.1.abs())
      })
      let squeeze = if deepest > step / 2.0 && step > 0.0 {
        step / 2.0 / deepest
      } else {
        1.0
      }
      // Across the flow the nodes keep the order and spacing of the flat
      // layout (`u` points down, like the flat coordinate).
      let low = order_coordinate.fold(init=1.0e9, @cmp.minimum)
      let high = order_coordinate.fold(init=-1.0e9, @cmp.maximum)
      let across = order_coordinate.map(flat => flat - (low + high) / 2.0)
      fan_depths(
        Array::makei(count, node => (across[node], compacted[node].1 * squeeze)),
        graph.rank,
      )
    } else {
      compacted
    }
    placed.map(offset => Across(u=offset.0, w=offset.1))
  }
  let depth = match arrangement {
    // As wide as the flat layout: open, with room around every node.
    Golden => spiral(flat_reach)
    // Each row of a wrapped rank is one step nearer than the row before.
    Dense =>
      Array::makei(count, node => {
        let rows = wrapped.rows[graph.rank[node]]
        let row = wrapped.row[node]
        Forward((row.to_double() - (rows - 1).to_double() / 2.0) * SPACE_4)
      })
    Layers => layer_depths(diagram, graph.rank)
  }
  {
    centers: Array::makei(count, center),
    routes: graph.chains.map(chain => chain.map(center)),
    depth,
    flowing: true,
  }
}

///|
/// Layout for diagrams whose parser placed the nodes (`Cell` and `At`).
fn placed_draft(diagram : @mermaid.Diagram, sizes : Array[Point]) -> Draft {
  // Grid: every column is as wide as its widest node, every row as high as
  // its highest node.
  let col_width : Array[Double] = []
  let row_height : Array[Double] = []
  let grow = (extents : Array[Double], index : Int32, size : Double) => {
    while extents.length() <= index {
      extents.push(0.0)
    }
    extents[index] = @cmp.maximum(extents[index], size)
  }
  for index, node in diagram.nodes {
    if node.place is Cell(col~, row~, ..) {
      grow(col_width, col, sizes[index].x)
      grow(row_height, row, sizes[index].y)
    }
  }
  let centers_of = (extents : Array[Double], gap : Double) => {
    let centers : Array[Double] = []
    let mut start = 0.0
    for extent in extents {
      centers.push(start + extent / 2.0)
      start += extent + gap
    }
    centers
  }
  let col_center = centers_of(col_width, diagram.col_gap)
  let row_center = centers_of(row_height, diagram.row_gap)
  let centers : Array[Point] = []
  let depth : Array[Depth] = []
  for node in diagram.nodes {
    match node.place {
      Cell(col~, row~, layer~) => {
        centers.push({ x: col_center[col], y: row_center[row], })
        depth.push(Forward(layer.to_double() * SPACE_5))
      }
      At(x~, y~, z~, ..) => {
        let half = sizes[centers.length()].x / 2.0
        let x = match node.align {
          Center => x
          Start => x + half
          End => x - half
        }
        centers.push({ x, y, })
        depth.push(Forward(z))
      }
      Auto => {
        centers.push({ x: 0.0, y: 0.0, })
        depth.push(Forward(0.0))
      }
    }
  }
  { centers, routes: diagram.edges.map(_ => []), depth, flowing: false, }
}

///|
/// Outermost subgraph that contains `subgraph`, or -1.
fn root_subgraph(diagram : @mermaid.Diagram, subgraph : Int32) -> Int32 {
  for current = subgraph {
    if current < 0 || diagram.subgraphs[current].parent < 0 {
      break current
    }
    continue diagram.subgraphs[current].parent
  }
}

///|
/// Nodes of every subgraph, including the nodes of nested subgraphs.
fn subgraph_members(diagram : @mermaid.Diagram) -> Array[Array[Int32]] {
  let members : Array[Array[Int32]] = diagram.subgraphs.map(_ => [])
  for index, node in diagram.nodes {
    let mut current = node.subgraph
    while current >= 0 {
      members[current].push(index)
      current = diagram.subgraphs[current].parent
    }
  }
  members
}

///|
/// Frame around the nodes of each subgraph. An enclosing subgraph gets more
/// padding than the subgraphs inside it, and every frame has a title band.
fn cluster_rects(
  diagram : @mermaid.Diagram,
  members : Array[Array[Int32]],
  centers : Array[Point],
  sizes : Array[Point],
  measure : Measure,
) -> Array[Rect?] {
  // Number of subgraph levels nested inside each subgraph. A subgraph is
  // always declared after its parent, so one backward pass is enough.
  let nesting = Array::make(diagram.subgraphs.length(), 0)
  for index = diagram.subgraphs.length() - 1; index >= 0; index = index - 1 {
    let parent = diagram.subgraphs[index].parent
    if parent >= 0 && !members[index].is_empty() {
      nesting[parent] = @cmp.maximum(nesting[parent], nesting[index] + 1)
    }
  }
  diagram.subgraphs.mapi((index, subgraph) => {
    if members[index].is_empty() {
      return None
    }
    let bounds = Bounds()
    for node in members[index] {
      bounds.add_box(centers[node], sizes[node].x, sizes[node].y)
    }
    let inner = bounds.to_rect()
    let title_band = line_height(FONT_SMALL) + SPACE_1
    let padding = SPACE_3 + (SPACE_2 + title_band) * nesting[index].to_double()
    let w = @cmp.maximum(
      inner.w + 2.0 * padding,
      measure(subgraph.title, FONT_SMALL) + 2.0 * SPACE_3,
    )
    Some(Rect::{
      x: inner.x + inner.w / 2.0 - w / 2.0,
      y: inner.y - padding - title_band,
      w,
      h: inner.h + 2.0 * padding + title_band,
    })
  })
}

///|
/// Shrink the spiral arrangement toward its center until it reaches no
/// farther than `limit`. The spiral keeps its shape. Nodes of one rank that
/// come too close by this are pushed apart afterwards, so a single tight
/// pair cannot keep the whole arrangement wide.
fn compact(
  offsets : Array[(Double, Double)],
  footprint : Array[Double],
  rank : Array[Int32],
  limit : Double,
) -> Array[(Double, Double)] {
  let mut reach = 0.0
  for node, offset in offsets {
    reach = @cmp.maximum(
      reach,
      (offset.0 * offset.0 + offset.1 * offset.1).sqrt() + footprint[node],
    )
  }
  let smallest = if reach > 0.0 { limit / reach } else { 1.0 }
  let factor = @cmp.minimum(1.0, smallest)
  let placed = offsets.map(offset => (offset.0 * factor, offset.1 * factor))
  // Push apart nodes of one rank that still overlap. Each round moves both
  // nodes of a pair half of the missing distance.
  for _ in 0..<64 {
    for a in 0..<placed.length() {
      for b in (a + 1)..<placed.length() {
        if rank[a] != rank[b] {
          continue
        }
        let du = placed[a].0 - placed[b].0
        let dw = placed[a].1 - placed[b].1
        let distance = (du * du + dw * dw).sqrt()
        let wanted = footprint[a] + footprint[b] + SPACE_2
        if distance >= wanted {
          continue
        }
        // Nodes at the same point separate along the flat axis.
        let (nu, nw) = if distance < 1.0e-6 {
          (1.0, 0.0)
        } else {
          (du / distance, dw / distance)
        }
        let shift = (wanted - distance) / 2.0
        placed[a] = (placed[a].0 + nu * shift, placed[a].1 + nw * shift)
        placed[b] = (placed[b].0 - nu * shift, placed[b].1 - nw * shift)
      }
    }
  }
  placed
}

///|
/// Hand out the depths of every rank again so that a lower node is nearer
/// to the viewer. `offsets` are (`u`, `w`) pairs with `u` pointing down.
///
/// The camera looks down, so a nearer node appears lower on screen. With
/// the nearer depths on the lower nodes that shift widens the gap between
/// two neighbors of a rank; the other way round it would close the gap and
/// the nodes would cover each other.
fn fan_depths(
  offsets : Array[(Double, Double)],
  rank : Array[Int32],
) -> Array[(Double, Double)] {
  let by_rank : Map[Int32, Array[Int32]] = Map([])
  for node in 0..<offsets.length() {
    match by_rank.get(rank[node]) {
      Some(members) => members.push(node)
      None => by_rank[rank[node]] = [node]
    }
  }
  let placed = offsets.copy()
  for _, members in by_rank {
    members.sort_by((a, b) => offsets[a].0.compare(offsets[b].0))
    let depths = members.map(node => offsets[node].1)
    depths.sort()
    for k, node in members {
      placed[node] = (offsets[node].0, depths[k])
    }
  }
  placed
}

///|
/// How the nodes of a flow diagram are arranged in the spatial (3D) view.
/// Charts and grid diagrams place their own nodes and ignore it.
#derive(Eq, Debug)
pub(all) enum Arrangement {
  /// Appearance first: children on a golden-angle spiral around their
  /// parent, spread as wide as the flat layout. A horizontal flow keeps
  /// the flat order across the flow and takes only its depths from the
  /// spiral.
  Golden
  /// Density first, in the style of a hierarchic flowchart layout: ranks
  /// stay aligned along the flow, and a rank with more than three nodes is
  /// wrapped into several rows on a grid. This also changes the flat
  /// layout. In 3D each row of a wrapped rank is one step nearer.
  Dense
  /// Structure first: every node keeps its flat position, and each
  /// outermost subgraph is on its own depth plane. A diagram without
  /// subgraphs steps back by one plane per rank.
  Layers
}

///|
/// Depth of every node for `Arrangement::Layers`, centered on zero. Nodes
/// outside subgraphs are on the front plane.
fn layer_depths(
  diagram : @mermaid.Diagram,
  rank : Array[Int32],
) -> Array[Depth] {
  let roots = diagram.nodes.map(node => root_subgraph(diagram, node.subgraph))
  let grouped = roots.any(root => root >= 0)
  let (plane, spacing) = if grouped {
    // Number the planes in the order the subgraphs were declared.
    let used : Array[Int32] = []
    for root in roots {
      if !used.contains(root) {
        used.push(root)
      }
    }
    used.sort()
    (roots.map(root => used.search(root).unwrap_or(0)), SPACE_6)
  } else {
    (diagram.nodes.mapi((node, _) => rank[node]), SPACE_4)
  }
  let last = plane.fold(init=0, (most, index) => @cmp.maximum(most, index))
  plane.map(index => {
    Forward((last.to_double() / 2.0 - index.to_double()) * spacing)
  })
}

///|
/// Result of wrapping full ranks into several rows.
priv struct Wrapped {
  /// Coordinate across the flow of every vertex.
  across : Array[Double]
  /// Row of every vertex inside its rank; the first row is 0.
  row : Array[Int32]
  /// Number of rows of every rank.
  rows : Array[Int32]
}

///|
/// Wrap every rank that has more than three nodes into several rows, like
/// a long line of text: the nodes keep their order and are set on a grid
/// that has about PHI times more columns than rows and is centered where
/// the single row was. A rank of n nodes is then about sqrt(n) nodes wide
/// instead of n, and stays aligned and evenly spaced.
fn wrap_ranks(
  graph : Layered,
  order_coordinate : Array[Double],
  breadth : (Int32) -> Double,
) -> Wrapped {
  let wrapped = Wrapped::{
    across: order_coordinate.copy(),
    row: Array::make(graph.rank.length(), 0),
    rows: [],
  }
  for layer in graph.layers {
    let members = layer.filter(vertex => graph.is_real(vertex))
    let size = members.length()
    if size <= 3 {
      wrapped.rows.push(1)
      continue
    }
    let columns = (size.to_double() * PHI).sqrt().ceil().to_int()
    let rows = (size + columns - 1) / columns
    wrapped.rows.push(rows)
    let mut widest = 0.0
    let mut sum = 0.0
    for vertex in members {
      widest = @cmp.maximum(widest, breadth(vertex))
      sum += order_coordinate[vertex]
    }
    let cell = widest + SPACE_4
    let center = sum / size.to_double()
    for k, vertex in members {
      let row = k / columns
      let in_row = @cmp.minimum(columns, size - row * columns)
      // Odd rows are shifted by half a cell (a brick pattern), so a link to
      // a node in a later row passes between the nodes of the row before.
      let stagger = if row % 2 == 1 && in_row == columns { 0.5 } else { 0.0 }
      let column = (k % columns).to_double() -
        (in_row - 1).to_double() / 2.0 +
        stagger
      wrapped.across[vertex] = center + column * cell
      wrapped.row[vertex] = row
    }
  }
  wrapped
}
