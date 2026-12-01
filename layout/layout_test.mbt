///|
fn measure(text : String, font_size : Double) -> Double {
  @mermaid.estimate_text_width(text, font_size)
}

///|
fn flowchart(source : String) -> @layout.Layout raise {
  @layout.Layout::compute(
    @mermaid.parse_flowchart(@mermaid.Source::read(source)),
    measure~,
  )
}

///|
fn rounded(value : Double) -> Int32 {
  value.round().to_int()
}

///|
/// One line per node: flat center, size and spatial center, rounded.
fn describe(layout : @layout.Layout) -> String {
  let lines = ["size \{rounded(layout.width)} x \{rounded(layout.height)}"]
  for index, node in layout.diagram.nodes {
    let flat = layout.flat[index]
    let size = layout.sizes[index]
    let spatial = layout.spatial[index]
    lines.push(
      "\{node.id} flat (\{rounded(flat.x)}, \{rounded(flat.y)}) size \{rounded(size.x)} x \{rounded(size.y)} spatial (\{rounded(spatial.x)}, \{rounded(spatial.y)}, \{rounded(spatial.z)})",
    )
  }
  lines.join("\n")
}

///|
test "a chain is placed on one straight line in both views" {
  inspect(
    describe(flowchart("graph TD\n A --> B --> C")),
    content=(
      #|size 146 x 323
      #|A flat (73, 58) size 78 x 48 spatial (0, 103, 0)
      #|B flat (73, 162) size 78 x 48 spatial (0, 0, 0)
      #|C flat (73, 265) size 78 x 48 spatial (0, -103, 0)
    ),
  )
}

///|
test "short labels give nodes with the golden aspect" {
  let layout = flowchart("graph TD\n A[Go] --> B[Stop]")
  for size in layout.sizes {
    inspect((size.x / size.y * 1000.0).round() / 1000.0, content="1.618")
  }
}

///|
test "a long label is wrapped toward the golden aspect" {
  let layout = flowchart(
    "graph TD\n A[This label is long enough that it must be wrapped into several lines]",
  )
  inspect(
    layout.lines[0].join(" | "),
    content=(
      #|This label is long | enough that it | must be wrapped | into several lines
    ),
  )
}

///|
test "children are centered under their parent and spread in depth" {
  inspect(
    describe(flowchart("graph TD\n R --> A & B & C & D & E")),
    content=(
      #|size 596 x 220
      #|R flat (298, 58) size 78 x 48 spatial (0, 52, 0)
      #|A flat (73, 162) size 78 x 48 spatial (-43, -52, 46)
      #|B flat (186, 162) size 78 x 48 spatial (1, -52, -72)
      #|C flat (298, 162) size 78 x 48 spatial (60, -52, 100)
      #|D flat (410, 162) size 78 x 48 spatial (-135, -52, -9)
      #|E flat (523, 162) size 78 x 48 spatial (117, -52, -66)
    ),
  )
}

///|
test "left to right flow puts ranks along x" {
  inspect(
    describe(flowchart("graph LR\n A --> B\n A --> C")),
    content=(
      #|size 280 x 199
      #|A flat (73, 99) size 78 x 48 spatial (-67, 0, 0)
      #|B flat (207, 58) size 78 x 48 spatial (67, 41, -46)
      #|C flat (207, 141) size 78 x 48 spatial (67, -41, 46)
    ),
  )
}

///|
test "a link that skips a rank is routed around the node between" {
  let layout = flowchart("graph TD\n A --> B --> C\n A --> C")
  // The direct A --> C link gets one waypoint beside B.
  debug_inspect(
    layout.routes.map(route => route.map(p => (rounded(p.x), rounded(p.y)))),
    content=(
      #|[[], [], [(133, 162)]]
    ),
  )
}

///|
test "cycles and self links do not break the layout" {
  inspect(
    describe(flowchart("graph TD\n A --> B --> C --> A\n C --> C")),
    content=(
      #|size 256 x 323
      #|A flat (128, 58) size 78 x 48 spatial (0, 103, 0)
      #|B flat (98, 162) size 78 x 48 spatial (0, 0, 0)
      #|C flat (128, 265) size 78 x 48 spatial (0, -103, 0)
    ),
  )
}

///|
test "a subgraph frame encloses its nodes and its title band" {
  let layout = flowchart(
    "graph TD\n subgraph G [Group]\n A --> B\n end\n B --> C",
  )
  guard layout.clusters[0] is Some(frame) else { fail("no frame") }
  for node in [0, 1] {
    let center = layout.flat[node]
    let size = layout.sizes[node]
    assert_true(center.x - size.x / 2.0 > frame.x)
    assert_true(center.x + size.x / 2.0 < frame.x + frame.w)
    assert_true(center.y - size.y / 2.0 > frame.y)
    assert_true(center.y + size.y / 2.0 < frame.y + frame.h)
  }
  // C is outside the frame.
  assert_true(layout.flat[2].y > frame.y + frame.h)
}

///|
test "grid cells follow the largest node of each column and row" {
  let diagram = @mermaid.Diagram("test")
  ignore(diagram.add_node("a", place=Cell(col=0, row=0, layer=0)))
  ignore(
    diagram.add_node(
      "wide",
      label="a much wider label",
      place=Cell(col=0, row=1, layer=0),
    ),
  )
  ignore(diagram.add_node("b", place=Cell(col=1, row=1, layer=2)))
  ignore(
    diagram.add_node("bar", place=At(x=400.0, y=50.0, z=10.0, w=20.0, h=80.0)),
  )
  inspect(
    describe(@layout.Layout::compute(diagram, measure~)),
    content=(
      #|size 478 x 193
      #|a flat (127, 58) size 78 x 48 spatial (-112, 38, 0)
      #|wide flat (127, 135) size 186 x 48 spatial (-112, -38, 0)
      #|b flat (299, 135) size 78 x 48 spatial (60, -38, 110)
      #|bar flat (434, 84) size 20 x 80 spatial (195, 12, 10)
    ),
  )
}

///|
test "the spline passes through its waypoints" {
  let points : Array[@layout.Vec3] = [
    { x: 0.0, y: 0.0, z: 0.0, },
    { x: 10.0, y: 30.0, z: 0.0, },
    { x: 0.0, y: 60.0, z: 5.0, },
  ]
  let path = @layout.smooth_path(points, samples_per_span=4)
  debug_inspect(
    (path[0], path[4], path[8]),
    content=(
      #|({ x: 0, y: 0, z: 0 }, { x: 10, y: 30, z: 0 }, { x: 0, y: 60, z: 5 })
    ),
  )
}

///|
test "the distance to the border follows the node shape" {
  let square = @layout.outline(Diamond, 100.0, 100.0).points
  // Along an axis the diamond reaches its corner, on the diagonal its side.
  inspect(
    @layout.boundary_distance(square, 1.0, 0.0).round(),
    content=(
      #|50
    ),
  )
  inspect(
    @layout.boundary_distance(square, 1.0, 1.0).round(),
    content=(
      #|35
    ),
  )
  inspect(
    @layout.boundary_distance(square, 0.0, 0.0),
    content=(
      #|0
    ),
  )
}

///|
test "the dense arrangement is not wider than the golden arrangement" {
  let source = "graph TD\n R --> A & B & C & D & E\n A --> F & G"
  let diagram = @mermaid.parse_flowchart(@mermaid.Source::read(source))
  let reach = (arrangement : @layout.Arrangement) => {
    @layout.Layout::compute(diagram, measure~, arrangement~).spatial.fold(
      init=0.0,
      (most, p) => if p.x.abs() > most { p.x.abs() } else { most },
    )
  }
  assert_true(reach(Dense) <= reach(Golden))
}

///|
test "the layers arrangement puts each subgraph on its own depth plane" {
  let source = "graph TD\n subgraph one\n A --> B\n end\n subgraph two\n C\n end\n B --> C --> D"
  let layout = @layout.Layout::compute(
    @mermaid.parse_flowchart(@mermaid.Source::read(source)),
    measure~,
    arrangement=Layers,
  )
  // A and B share a plane, C has another one, D (no subgraph) is in front.
  inspect(
    layout.spatial.map(p => rounded(p.z)).map(z => "\{z}").join(" "),
    content=(
      #|0 0 -89 89
    ),
  )
  // Every node keeps its flat position.
  for index, point in layout.flat {
    let flat = layout.to_3d(point)
    assert_true(flat.x == layout.spatial[index].x)
    assert_true(flat.y == layout.spatial[index].y)
  }
}

///|
test "a right-angled route runs along the flow, across, and along the flow" {
  let down : @layout.Vec3 = { x: 0.0, y: -1.0, z: 0.0, }
  let path = @layout.elbow_path(
    [{ x: 0.0, y: 100.0, z: 0.0, }, { x: 60.0, y: 0.0, z: 20.0, }],
    down,
  )
  inspect(
    path
    .map(p => "(\{rounded(p.x)}, \{rounded(p.y)}, \{rounded(p.z)})")
    .join(" "),
    content=(
      #|(0, 100, 0) (0, 50, 0) (60, 50, 20) (60, 0, 20)
    ),
  )
  // Nodes straight below each other need no corner.
  inspect(
    @layout.elbow_path(
      [{ x: 0.0, y: 100.0, z: 0.0, }, { x: 0.0, y: 0.0, z: 0.0, }],
      down,
    ).length(),
    content=(
      #|2
    ),
  )
}

///|
test "rounded corners keep the ends and do not pass through the corner" {
  let corner : @layout.Vec3 = { x: 0.0, y: 0.0, z: 0.0, }
  let path = @layout.round_corners(
    [{ x: 0.0, y: 50.0, z: 0.0, }, corner, { x: 50.0, y: 0.0, z: 0.0, }],
    13.0,
  )
  assert_true(path[0] == { x: 0.0, y: 50.0, z: 0.0, })
  assert_true(path[path.length() - 1] == { x: 50.0, y: 0.0, z: 0.0, })
  assert_true(path.all(p => p != corner))
  // The arc starts one radius before the corner.
  assert_true(path[1] == { x: 0.0, y: 13.0, z: 0.0, })
}

///|
test "nodes of one rank are at different heights in a left to right flow" {
  let source =
    #|flowchart LR
    #|  root --- Research
    #|  root --- Design
    #|  root --- Engineering
    #|  root --- Marketing
    #|  Research --- Interviews
    #|  Research --- Review
    #|  Research --- Market
    #|  Design --- Wireframes
    #|  Design --- Language
    #|  Design --- Prototype
    #|  Engineering --- Backend
    #|  Engineering --- Frontend
    #|  Marketing --- Campaign
    #|  Marketing --- Press
    #|
  let layout = flowchart(source)
  let count = layout.diagram.nodes.length()
  for a in 0..<count {
    for b in (a + 1)..<count {
      // Nodes of one rank have the same x in a left to right flow.
      if rounded(layout.spatial[a].x) == rounded(layout.spatial[b].x) {
        let apart = (layout.spatial[a].y - layout.spatial[b].y).abs()
        let needed = (layout.sizes[a].y + layout.sizes[b].y) / 2.0
        assert_true(apart >= needed)
      }
    }
  }
}
