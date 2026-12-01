///|
/// Content of one grid position of a block diagram.
priv enum BlockContent {
  /// `space`: an empty position.
  Space
  /// Block drawn as the node with this index.
  Leaf(Int32)
  /// `block ... end` with its own grid.
  Nested(BlockGroup)
}

///|
priv struct BlockItem {
  /// Number of grid columns that the item covers (`a:2`).
  span : Int32
  content : BlockContent
}

///|
/// A grid of blocks: the whole diagram or one `block ... end`.
priv struct BlockGroup {
  /// Subgraph that frames the group, or -1 for the whole diagram.
  subgraph : Int32
  /// Number of enclosing groups.
  depth : Int32
  /// Value of `columns`; 0 means `auto` (all items in one row).
  mut columns : Int32
  items : Array[BlockItem]
  /// Frame around the placed blocks; `None` when the group has no blocks.
  mut frame : Box?
}

///|
/// What a link can attach to.
priv enum BlockTarget {
  Block(Int32)
  Group(BlockGroup)
}

///|
priv struct BlockParser {
  diagram : @mermaid.Diagram
  /// Fitted size of every block, by node index.
  sizes : Array[Size]
  target_index : Map[String, Int32]
  targets : Array[BlockTarget]
  /// Link statements; they are resolved when all blocks have a position.
  links : Array[@mermaid.Line]
  /// Open groups, the whole diagram first.
  open : Array[BlockGroup]
}

///|
/// Parse a `block-beta` diagram: `columns N` / `columns auto`, blocks with
/// flowchart shapes (`a`, `a["Label"]`, `b(("x"))`), column spans (`a:2`),
/// `space` / `space:2`, block arrows (`id<["Label"]>(right)`), nested
/// `block:id:span ... end` groups with their own `columns`, and links in
/// flowchart syntax (`a --> b`, `a -- "text" --> b`). `classDef`, `class`
/// and `style` are skipped.
///
/// Blocks fill their grid in reading order. All positions of one grid have
/// the same size and a block with a span covers several of them. A nested
/// group is a frame, and its blocks are nearer to the viewer in 3D.
pub fn parse_block(
  source : @mermaid.Source,
) -> @mermaid.Diagram raise @mermaid.ParseError {
  let root = BlockGroup::{
    subgraph: -1,
    depth: 0,
    columns: 0,
    items: [],
    frame: None,
  }
  let parser = BlockParser::{
    diagram: @mermaid.Diagram("block"),
    sizes: [],
    target_index: Map([]),
    targets: [],
    links: [],
    open: [root],
  }
  parser.diagram.title = source.title
  for line in statement_lines(source) {
    parser.parse_line(line)
  }
  let size = parser.group_size(root)
  parser.place_group(root, {
    left: 0.0,
    top: 0.0,
    right: size.w,
    bottom: size.h,
  })
  |> ignore
  for line in parser.links {
    parser.add_links(line)
  }
  parser.diagram
}

///|
/// Read one line: a `columns`, `block` or `end` statement, a link, or a
/// row of blocks separated by spaces.
fn BlockParser::parse_line(
  self : BlockParser,
  line : @mermaid.Line,
) -> Unit raise @mermaid.ParseError {
  let tokens = block_tokens(line.text)
  let group = self.open[self.open.length() - 1]
  match tokens {
    ["columns", .. arguments] =>
      group.columns = match arguments {
        [] | ["auto", ..] => 0
        [count, ..] =>
          match @mermaid.parse_int(count) {
            Some(n) => n
            None =>
              line.error(
                "Expected a number or `auto` after `columns`, but found `\{count}`.",
              )
          }
      }
    ["end"] =>
      if self.open.length() > 1 {
        self.open.pop() |> ignore
      } else {
        line.error("`end` without a matching `block`.")
      }
    ["classDef" | "class" | "style", ..] => ()
    [first, ..] if first == "block" || first.has_prefix("block:") =>
      self.open_group(first, line)
    _ if tokens.any(is_link_token) => self.links.push(line)
    _ =>
      for token in tokens {
        self.add_item(token, line)
      }
  }
}

///|
/// Split a line at the spaces that are outside quotes and brackets, so that
/// `a["two words"] b:2` gives two tokens.
fn block_tokens(text : String) -> Array[String] {
  let tokens : Array[String] = []
  let current : Array[Char] = []
  let mut depth = 0
  let mut quoted = false
  for c in text {
    if c == '"' {
      quoted = !quoted
    } else if !quoted {
      match c {
        '(' | '[' | '{' => depth += 1
        ')' | ']' | '}' => depth = @cmp.maximum(0, depth - 1)
        ' ' | '\t' if depth == 0 => {
          if !current.is_empty() {
            tokens.push(String::from_array(current))
            current.clear()
          }
          continue
        }
        _ => ()
      }
    }
    current.push(c)
  }
  if !current.is_empty() {
    tokens.push(String::from_array(current))
  }
  tokens
}

///|
/// True when `token` holds a link operator such as `-->`, `---`, `==>`,
/// `-.->` or `~~~` outside a label.
fn is_link_token(token : String) -> Bool {
  let head = match token.find_by(c => "[({\"".contains_char(c)) {
    Some(label_start) => token[:label_start].to_owned()
    None => token
  }
  ["--", "==", "-.", "~~~"].any(stroke => head.contains(stroke))
}

///|
/// Split `a["Label"]:2` into the block text and its column span. A block
/// without `:N` covers one column.
fn split_span(token : String) -> (String, Int32) {
  if token.rev_split_once(":") is Some((head, digits)) &&
    head != "" &&
    digits != "" &&
    digits.iter().all(c => c.is_ascii_digit()) {
    let span = @mermaid.parse_int(digits).unwrap_or(1)
    (head.to_owned(), @cmp.maximum(1, span))
  } else {
    (token, 1)
  }
}

///|
/// `block`, `block:id` or `block:id:span`: open a nested group. The blocks
/// up to the matching `end` belong to it.
fn BlockParser::open_group(
  self : BlockParser,
  token : String,
  line : @mermaid.Line,
) -> Unit raise @mermaid.ParseError {
  let parent = self.open[self.open.length() - 1]
  let (head, span) = split_span(token)
  let name = match head.split_once(":") {
    Some((_, name)) => name.to_owned()
    None => ""
  }
  let (id, title) = match @mermaid.parse_shaped(name) {
    Some((id, title, _)) => (id, title)
    None => (name, "")
  }
  if self.target_index.contains(id) {
    line.error("The id `\{id}` is used by more than one block.")
  }
  let group = BlockGroup::{
    subgraph: self.diagram.add_subgraph(
      if id == "" {
        "block\{self.diagram.subgraphs.length()}"
      } else {
        id
      },
      title,
      parent=parent.subgraph,
    ),
    depth: parent.depth + 1,
    columns: 0,
    items: [],
    frame: None,
  }
  if id != "" {
    self.target_index[id] = self.targets.length()
    self.targets.push(Group(group))
  }
  parent.items.push({ span, content: Nested(group), })
  self.open.push(group)
}

///|
/// Add `space`, `space:2` or a block such as `a`, `a["Label"]:2` or
/// `a<["Label"]>(right)` to the open group. A block id that exists already
/// refers to the existing block and takes no new position.
fn BlockParser::add_item(
  self : BlockParser,
  token : String,
  line : @mermaid.Line,
) -> Unit raise @mermaid.ParseError {
  let group = self.open[self.open.length() - 1]
  let (head, span) = split_span(token)
  if head == "space" {
    group.items.push({ span, content: Space, })
    return
  }
  let (id, label, shape) = block_shape(head, line)
  if self.target_index.contains(id) {
    return
  }
  let node = self.diagram.add_node(id, label~, shape~, subgraph=group.subgraph)
  self.sizes.push(block_size(label, shape))
  self.target_index[id] = self.targets.length()
  self.targets.push(Block(node))
  group.items.push({ span, content: Leaf(node), })
}

///|
/// Id, label and shape of a block. A block arrow is drawn as a hexagon; an
/// arrow without text shows a glyph for its direction.
fn block_shape(
  text : String,
  line : @mermaid.Line,
) -> (String, String, @mermaid.Shape) raise @mermaid.ParseError {
  if text.find("<[") is Some(open) {
    guard text.find("]>(") is Some(close) &&
      close > open &&
      text.has_suffix(")") else {
      line.error(
        "Expected a block arrow such as `id<[\"Label\"]>(right)`, but found `\{text}`.",
      )
    }
    let label = @mermaid.clean_label(text[open + 2:close].to_owned())
    let direction = trimmed(text[close + 3:text.length() - 1])
    let label = if label == "" { arrow_glyph(direction) } else { label }
    return (text[:open].to_owned(), label, Hexagon)
  }
  match @mermaid.parse_shaped(text) {
    Some(("", _, _)) =>
      line.error("Expected a block id before the label in `\{text}`.")
    Some(block) => block
    None =>
      if text.contains_any(chars="[({\"") {
        line.error("Unclosed bracket in block `\{text}`.")
      } else {
        (text, text, Rect)
      }
  }
}

///|
/// Arrow character for the direction of a block arrow (`right`, `left`,
/// `up`, `down`, `x`, `y`).
fn arrow_glyph(direction : String) -> String {
  match direction {
    "left" => "←"
    "up" => "↑"
    "down" => "↓"
    "x" => "↔"
    "y" => "↕"
    _ => "→"
  }
}

///|
/// Add the links of one statement. The flowchart parser reads the link
/// syntax; its node ids are then matched to blocks and groups.
fn BlockParser::add_links(
  self : BlockParser,
  line : @mermaid.Line,
) -> Unit raise @mermaid.ParseError {
  let flow = @mermaid.parse_flowchart({
    keyword: "flowchart",
    header: { ..line, text: "", },
    title: "",
    lines: [line],
  })
  let target_of = (node : Int32) => {
    let id = flow.nodes[node].id
    match self.target_index.get(id) {
      Some(index) => self.targets[index]
      None => line.error("The link uses `\{id}`, but no block has this id.")
    }
  }
  for edge in flow.edges {
    let from = target_of(edge.from)
    let to = target_of(edge.to)
    self.diagram.add_edge(
      self.attach(from, toward=to, line),
      self.attach(to, toward=from, line),
      label=edge.label,
      line=edge.line,
      start=edge.start,
      end=edge.end,
    )
  }
}

///|
/// Area that a link target covers: the block itself or the group frame.
fn BlockParser::area(
  self : BlockParser,
  target : BlockTarget,
  line : @mermaid.Line,
) -> Box raise @mermaid.ParseError {
  match target {
    Block(node) =>
      match self.diagram.nodes[node].place {
        At(x~, y~, w~, h~, ..) =>
          {
            left: x - w / 2.0,
            top: y - h / 2.0,
            right: x + w / 2.0,
            bottom: y + h / 2.0,
          }
        // Blocks always have an absolute position when links are added.
        _ => { left: 0.0, top: 0.0, right: 0.0, bottom: 0.0, }
      }
    Group(group) =>
      match group.frame {
        Some(frame) => frame
        None =>
          line.error("A link cannot attach to a `block` without blocks in it.")
      }
  }
}

///|
/// Node that a link to `target` connects to. A block is its own node. A
/// group gets an invisible anchor in the middle of the frame side that
/// faces `toward`.
fn BlockParser::attach(
  self : BlockParser,
  target : BlockTarget,
  toward~ : BlockTarget,
  line : @mermaid.Line,
) -> Int32 raise @mermaid.ParseError {
  let group = match target {
    Block(node) => return node
    Group(group) => group
  }
  let frame = self.area(target, line)
  let other = self.area(toward, line)
  let x = (frame.left + frame.right) / 2.0
  let y = (frame.top + frame.bottom) / 2.0
  let dx = (other.left + other.right) / 2.0 - x
  let dy = (other.top + other.bottom) / 2.0 - y
  // Compare the direction to the other end with the frame diagonal.
  let (x, y) = if dx.abs() * (frame.bottom - frame.top) >
    dy.abs() * (frame.right - frame.left) {
    (if dx > 0.0 { frame.right } else { frame.left }, y)
  } else {
    (x, if dy > 0.0 { frame.bottom } else { frame.top })
  }
  self.diagram.add_node(
    "anchor\{self.diagram.nodes.length()}",
    label="",
    shape=Hidden,
    place=At(x~, y~, z=block_depth(group.depth), w=0.0, h=0.0),
  )
}
