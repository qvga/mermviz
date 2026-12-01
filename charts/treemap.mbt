///|
/// A section (with children) or a leaf (with a value).
priv struct TreeNode {
  name : String
  value : Double
  indent : Int32
  children : Array[TreeNode]
}

///|
/// Area that a node covers: the sum of its leaves.
fn TreeNode::weight(self : TreeNode) -> Double {
  if self.children.is_empty() {
    self.value
  } else {
    self.children.fold(init=0.0, (sum, child) => sum + child.weight())
  }
}

///|
/// Rectangle given by its top left corner and size.
priv struct Tile {
  x : Double
  y : Double
  w : Double
  h : Double
}

///|
const TREEMAP_WIDTH : Double = 680.0

///|
/// Height of the band at the top of a section that holds its name.
const SECTION_HEADER : Double = 26.0

///|
/// Free space between a section border and its children.
const SECTION_PADDING : Double = 5.0

///|
/// Distance toward the viewer between two nesting levels.
const TERRACE : Double = SPACE_3

///|
/// Parse a treemap (`treemap-beta`): quoted names nested by indentation,
/// where a line with `: value` is a leaf.
///
/// The area of a leaf is proportional to its value. In the 3D view every
/// nesting level is a terrace on top of its section.
pub fn parse_treemap(
  source : @mermaid.Source,
) -> @mermaid.Diagram raise @mermaid.ParseError {
  let diagram = @mermaid.Diagram("treemap")
  diagram.title = source.title
  let roots : Array[TreeNode] = []
  // The node of every open nesting level, outermost first.
  let open : Array[TreeNode] = []
  for line in statements(source) {
    if split_keyword(line.text) is ("title", rest) {
      diagram.title = @mermaid.clean_label(rest)
      continue
    }
    guard parse_tree_node(line) is Some(node) else { continue }
    while open.last() is Some(parent) && parent.indent >= node.indent {
      open.pop() |> ignore
    }
    match open.last() {
      Some(parent) => parent.children.push(node)
      None => roots.push(node)
    }
    open.push(node)
  }
  let area = Tile::{ x: 0.0, y: 0.0, w: TREEMAP_WIDTH, h: TREEMAP_WIDTH / PHI, }
  for index, placed in squarify(roots, area) {
    add_tree_node(diagram, placed.0, placed.1, 0, index)
  }
  diagram
}

///|
/// Read `"Name"` (section) or `"Name": value` (leaf); a `:::class` suffix is
/// dropped. Lines without a quoted name are other statements and give `None`.
fn parse_tree_node(line : @mermaid.Line) -> TreeNode? raise @mermaid.ParseError {
  guard take_quoted(line.text) is Some((name, rest)) else { return None }
  let rest = match rest.find(":::") {
    Some(class_at) => trimmed(rest[:class_at])
    None => rest
  }
  let value = match rest.strip_prefix(":") {
    Some(number) => parse_number(line, number)
    None => 0.0
  }
  if value < 0.0 {
    line.error("A treemap value cannot be negative.")
  }
  Some({ name, value, indent: line.indent, children: [], })
}

///|
/// Divide `area` among `nodes` in proportion to their weights with the
/// squarified treemap algorithm: the nodes are placed largest first in
/// strips along the shorter side, and a strip is closed as soon as one more
/// node would make its tiles less square. Nodes without weight are left out.
fn squarify(nodes : Array[TreeNode], area : Tile) -> Array[(TreeNode, Tile)] {
  let nodes = nodes.filter(node => node.weight() > 0.0)
  nodes.sort_by((a, b) => b.weight().compare(a.weight()))
  let total = nodes.fold(init=0.0, (sum, node) => sum + node.weight())
  let areas = nodes.map(node => node.weight() / total * area.w * area.h)
  let placed : Array[(TreeNode, Tile)] = []
  let mut free = area
  let mut start = 0
  while start < nodes.length() {
    let side = @cmp.minimum(free.w, free.h)
    // Largest ratio between the sides of a tile in a strip that holds the
    // tiles `start` to `last` and has the summed area `sum`.
    let worst = (sum : Double, last : Int32) => {
      let square = side * side
      @cmp.maximum(
        square * areas[start] / (sum * sum),
        sum * sum / (square * areas[last]),
      )
    }
    let mut end = start + 1
    let mut sum = areas[start]
    while end < nodes.length() &&
          worst(sum + areas[end], end) <= worst(sum, end - 1) {
      sum += areas[end]
      end += 1
    }
    let depth = sum / side
    let mut offset = 0.0
    for index in start..<end {
      let length = areas[index] / depth
      let tile = if free.w >= free.h {
        Tile::{ x: free.x, y: free.y + offset, w: depth, h: length, }
      } else {
        Tile::{ x: free.x + offset, y: free.y, w: length, h: depth, }
      }
      placed.push((nodes[index], tile))
      offset += length
    }
    free = if free.w >= free.h {
      { ..free, x: free.x + depth, w: free.w - depth, }
    } else {
      { ..free, y: free.y + depth, h: free.h - depth, }
    }
    start = end
  }
  placed
}

///|
/// Draw `node` in `tile`. A leaf is a box with its name and value. A
/// section is a tile with its name in a band at the top and its children
/// one terrace further forward. `tone` is the color of the top-level node.
fn add_tree_node(
  diagram : @mermaid.Diagram,
  node : TreeNode,
  tile : Tile,
  level : Int32,
  tone : Int32,
) -> Unit {
  // A gap of 2 units on every side separates neighboring tiles.
  let w = @cmp.maximum(1.0, tile.w - 4.0)
  let h = @cmp.maximum(1.0, tile.h - 4.0)
  let x = tile.x + tile.w / 2.0
  let y = tile.y + tile.h / 2.0
  let floor = level.to_double() * TERRACE
  let fits = (label : String, lines : Double) => {
    text_width(label) + SPACE_1 <= w && lines * LINE_PITCH <= h
  }
  if node.children.is_empty() {
    let full = "\{node.name}\n\{format_number(node.value)}"
    let label = if fits(full, 2.0) {
      full
    } else if fits(node.name, 1.0) {
      node.name
    } else {
      ""
    }
    add_box(diagram, label, x~, y~, w~, h~, floor~, thickness=TERRACE, tone~)
    |> ignore
    return
  }
  add_box(diagram, "", x~, y~, w~, h~, floor~, thickness=TERRACE, tone~)
  |> ignore
  // The name band is left out when the section is too small for it.
  let header = if fits(node.name, 1.0) && h > 2.0 * SECTION_HEADER {
    add_text(
      diagram,
      node.name,
      tile.x + SPACE_1,
      tile.y + 2.0 + SECTION_HEADER / 2.0,
      z=floor + TERRACE + SPACE_1,
      align=Left,
    )
    SECTION_HEADER
  } else {
    SECTION_PADDING
  }
  let inner = Tile::{
    x: tile.x + SECTION_PADDING,
    y: tile.y + header,
    w: @cmp.maximum(1.0, tile.w - 2.0 * SECTION_PADDING),
    h: @cmp.maximum(1.0, tile.h - header - SECTION_PADDING),
  }
  for placed in squarify(node.children, inner) {
    add_tree_node(diagram, placed.0, placed.1, level + 1, tone)
  }
}
