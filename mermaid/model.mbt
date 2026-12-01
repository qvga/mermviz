///|
/// Flow direction declared in the diagram header (`graph TD`, `flowchart LR`, ...).
#derive(Eq, Debug)
pub(all) enum Direction {
  TopDown
  BottomUp
  LeftRight
  RightLeft
}

///|
#derive(Eq, Debug)
pub(all) enum Shape {
  Rect
  Rounded
  Stadium
  Subroutine
  Cylinder
  Circle
  DoubleCircle
  Diamond
  Hexagon
  Parallelogram
  ParallelogramAlt
  Trapezoid
  TrapezoidAlt
  Asymmetric
  /// Label without a box.
  Text
  /// Rectangle drawn in the note color.
  Note
  /// Small filled circle without a label (start of a state diagram).
  Dot
  /// Invisible point with no size. Use it as an anchor for links.
  Hidden
  /// Pie slice between two angles in radians, measured clockwise on screen
  /// from the positive x axis. The node size is the pie diameter.
  Wedge(Double, Double)
}

///|
#derive(Eq, Debug)
pub(all) enum LineStyle {
  Solid
  Dotted
  Thick
  Invisible
}

///|
/// Marker drawn at one end of an edge.
#derive(Eq, Debug)
pub(all) enum EdgeEnd {
  NoEnd
  Arrow
  CircleEnd
  Cross
  /// Hollow triangle (inheritance).
  Triangle
  /// Filled diamond (composition).
  Diamond
  /// Hollow diamond (aggregation).
  DiamondOpen
}

///|
/// Colors taken from `style`, `classDef` and `class` statements.
/// Values are kept as the CSS color text written in the diagram.
#derive(Eq, Debug)
pub(all) struct NodeStyle {
  mut fill : String?
  mut stroke : String?
  mut color : String?
}

///|
pub fn NodeStyle::NodeStyle() -> NodeStyle {
  { fill: None, stroke: None, color: None, }
}

///|
/// Copy every color that `other` defines onto `self`.
pub fn NodeStyle::merge(self : NodeStyle, other : NodeStyle) -> Unit {
  if other.fill is Some(_) {
    self.fill = other.fill
  }
  if other.stroke is Some(_) {
    self.stroke = other.stroke
  }
  if other.color is Some(_) {
    self.color = other.color
  }
}

///|
/// Where a node is drawn.
#derive(Eq, Debug)
pub(all) enum Place {
  /// Position chosen by the layered graph layout. A diagram must use `Auto`
  /// for all nodes or for none.
  Auto
  /// Cell of a grid. Column widths and row heights follow the largest node
  /// in them. `layer` moves the node toward the viewer in the 3D view.
  Cell(col~ : Int32, row~ : Int32, layer~ : Int32)
  /// Center at (`x`, `y`) in diagram units with y pointing down; `z` is the
  /// distance toward the viewer in the 3D view. A `w` or `h` of zero or less
  /// means "fit the label".
  At(x~ : Double, y~ : Double, z~ : Double, w~ : Double, h~ : Double)
}

///|
/// Which edge of a node the x coordinate of `Place::At` refers to.
#derive(Eq, Debug)
pub(all) enum Align {
  /// x is the center of the node.
  Center
  /// x is the left edge: the node extends to the right.
  Start
  /// x is the right edge: the node extends to the left.
  End
}

///|
#derive(Debug)
pub(all) struct Node {
  id : String
  /// Display text. Lines are separated by `\n`. A line that is exactly `---`
  /// is drawn as a horizontal rule, and the lines after the first rule are
  /// left-aligned (class members, entity attributes).
  mut label : String
  mut shape : Shape
  /// Index into `Diagram::subgraphs`, or -1 when the node is at top level.
  mut subgraph : Int32
  style : NodeStyle
  mut place : Place
  /// Extrusion depth in the 3D view; zero or less selects the default.
  mut thickness : Double
  /// Palette index for the node color, or -1 to follow the subgraph.
  mut tone : Int32
  /// Horizontal anchor of a `Place::At` node. The layout measures the label,
  /// so aligned text does not depend on a width estimate.
  mut align : Align
}

///|
#derive(Debug)
pub(all) struct Edge {
  from : Int32
  to : Int32
  label : String
  line : LineStyle
  start : EdgeEnd
  end : EdgeEnd
  /// Minimum number of ranks the edge spans (`-->` is 1, `--->` is 2).
  min_len : Int32
  /// Palette index for the line color, or -1 for the default.
  tone : Int32
}

///|
#derive(Debug)
pub(all) struct Subgraph {
  id : String
  title : String
  /// Index of the enclosing subgraph, or -1.
  parent : Int32
}

///|
/// Scene shared by all diagram types: every parser reduces its diagram to
/// nodes, links between nodes and (nested) groups of nodes.
#derive(Debug)
pub(all) struct Diagram {
  /// Diagram type shown to the user, for example `flowchart` or `pie`.
  kind : String
  mut title : String
  mut direction : Direction
  nodes : Array[Node]
  edges : Array[Edge]
  subgraphs : Array[Subgraph]
  /// Free space between grid columns and rows for `Place::Cell` nodes.
  mut col_gap : Double
  mut row_gap : Double
}

///|
pub fn Diagram::Diagram(kind : String) -> Diagram {
  {
    kind,
    title: "",
    direction: TopDown,
    nodes: [],
    edges: [],
    subgraphs: [],
    col_gap: 40.0,
    row_gap: 28.0,
  }
}

///|
/// Append a node and return its index. `label` defaults to `id`.
pub fn Diagram::add_node(
  self : Diagram,
  id : String,
  label? : String,
  shape~ : Shape = Rect,
  subgraph~ : Int32 = -1,
  place~ : Place = Auto,
  thickness~ : Double = 0.0,
  tone~ : Int32 = -1,
  align~ : Align = Center,
) -> Int32 {
  self.nodes.push({
    id,
    label: label.unwrap_or(id),
    shape,
    subgraph,
    style: NodeStyle(),
    place,
    thickness,
    tone,
    align,
  })
  self.nodes.length() - 1
}

///|
/// Append a link between the nodes with index `from` and `to`.
pub fn Diagram::add_edge(
  self : Diagram,
  from : Int32,
  to : Int32,
  label~ : String = "",
  line~ : LineStyle = Solid,
  start~ : EdgeEnd = NoEnd,
  end~ : EdgeEnd = Arrow,
  min_len~ : Int32 = 1,
  tone~ : Int32 = -1,
) -> Unit {
  self.edges.push({ from, to, label, line, start, end, min_len, tone, })
}

///|
/// Append a group and return its index.
pub fn Diagram::add_subgraph(
  self : Diagram,
  id : String,
  title : String,
  parent~ : Int32 = -1,
) -> Int32 {
  self.subgraphs.push({ id, title, parent, })
  self.subgraphs.length() - 1
}

///|
#derive(Debug)
pub(all) suberror ParseError {
  ParseError(line~ : Int32, message~ : String)
}

///|
/// Raise a `ParseError` for source line `line` (0 when no line applies).
pub fn[T] fail_at(line : Int32, message : String) -> T raise ParseError {
  raise ParseError(line~, message~)
}

///|
pub fn ParseError::message(self : ParseError) -> String {
  match self {
    ParseError(line~, message~) =>
      if line > 0 {
        "Line \{line}: \{message}"
      } else {
        message
      }
  }
}
