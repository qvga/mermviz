///|
/// Free space between neighboring blocks.
const BLOCK_GAP : Double = 34.0

///|
/// Padding inside a group frame, and the extra padding for every level of
/// groups nested in it. Both follow the frames that the layout draws.
const FRAME_PADDING : Double = 21.0

///|
const NESTED_PADDING : Double = 39.0

///|
/// Height of the title band at the top of a group frame.
const FRAME_TITLE : Double = 26.0

///|
/// Distance toward the viewer for each level of nesting.
const DEPTH_STEP : Double = 34.0

///|
priv struct Size {
  w : Double
  h : Double
}

///|
/// Rectangle given by its edges, with y pointing down.
priv struct Box {
  left : Double
  top : Double
  right : Double
  bottom : Double
}

///|
/// Smallest box that holds `a` and `b`.
fn Box::join(a : Box?, b : Box?) -> Box? {
  match (a, b) {
    (Some(a), Some(b)) =>
      Some({
        left: @cmp.minimum(a.left, b.left),
        top: @cmp.minimum(a.top, b.top),
        right: @cmp.maximum(a.right, b.right),
        bottom: @cmp.maximum(a.bottom, b.bottom),
      })
    (Some(_), None) => a
    _ => b
  }
}

///|
/// Position of one item in the grid of its group.
priv struct Slot {
  col : Int32
  row : Int32
  span : Int32
}

///|
priv struct BlockGrid {
  cols : Int32
  rows : Int32
  /// One slot per item of the group, in the same order.
  slots : Array[Slot]
}

///|
/// Distance toward the viewer for blocks inside `depth` nested groups.
fn block_depth(depth : Int32) -> Double {
  depth.to_double() * DEPTH_STEP
}

///|
/// Size that fits the label of a block, with the same rules as the layout:
/// padding around the text and a width of at least 1.618 times the height.
fn block_size(label : String, shape : @mermaid.Shape) -> Size {
  let lines = label.split("\n").collect()
  let text_w = lines.fold(init=0.0, (widest, line) => {
    @cmp.maximum(widest, @mermaid.estimate_text_width(line.to_owned(), 16.5))
  })
  let text_h = lines.length().to_double() * 22.5
  let h = text_h + 26.0
  let w = @cmp.maximum(text_w + 42.0, h * 1.618)
  match shape {
    Rect | Rounded => { w, h, }
    Circle | DoubleCircle => {
      let diameter = (text_w * text_w + text_h * text_h).sqrt() + 34.0
      { w: diameter, h: diameter, }
    }
    Diamond => {
      let h = text_w / 1.618 + text_h + 21.0
      { w: h * 1.618, h, }
    }
    _ => { w: w + h / 1.618, h, }
  }
}

///|
/// Number of group levels with blocks inside `self`.
fn BlockGroup::nesting(self : BlockGroup) -> Int32 {
  self.items.fold(init=0, (deepest, item) => {
    match item.content {
      Nested(group) if group.has_blocks() =>
        @cmp.maximum(deepest, group.nesting() + 1)
      _ => deepest
    }
  })
}

///|
/// True when the group or a group inside it holds a block.
fn BlockGroup::has_blocks(self : BlockGroup) -> Bool {
  self.items.any(item => {
    match item.content {
      Leaf(_) => true
      Nested(group) => group.has_blocks()
      Space => false
    }
  })
}

///|
/// Padding between the blocks of the group and its frame. The whole diagram
/// has no frame.
fn BlockGroup::padding(self : BlockGroup) -> Double {
  if self.subgraph < 0 {
    0.0
  } else {
    FRAME_PADDING + NESTED_PADDING * self.nesting().to_double()
  }
}

///|
/// Height of the title band of the group frame.
fn BlockGroup::title_band(self : BlockGroup) -> Double {
  if self.subgraph < 0 {
    0.0
  } else {
    FRAME_TITLE
  }
}

///|
/// Put the items in the grid in reading order. An item that does not fit in
/// the rest of its row starts a new row.
fn BlockGroup::grid(self : BlockGroup) -> BlockGrid {
  let cols = if self.columns > 0 {
    self.columns
  } else {
    @cmp.maximum(1, self.items.fold(init=0, (sum, item) => sum + item.span))
  }
  let slots : Array[Slot] = []
  let mut col = 0
  let mut row = 0
  for item in self.items {
    let span = @cmp.minimum(item.span, cols)
    if col + span > cols {
      col = 0
      row += 1
    }
    slots.push({ col, row, span, })
    col += span
  }
  { cols, rows: row + 1, slots, }
}

///|
/// Size that an item needs: the fitted size of a block or the size of a
/// nested group.
fn BlockParser::item_size(self : BlockParser, item : BlockItem) -> Size {
  match item.content {
    Space => { w: 0.0, h: 0.0, }
    Leaf(node) => self.sizes[node]
    Nested(group) => self.group_size(group)
  }
}

///|
/// Size of the group when every grid position is as large as its largest
/// item needs.
fn BlockParser::group_size(self : BlockParser, group : BlockGroup) -> Size {
  let grid = group.grid()
  let cell = Size::{ w: 0.0, h: 0.0, }
  let cell = group.items.foldi(init=cell, (index, cell, item) => {
    let size = self.item_size(item)
    let span = grid.slots[index].span.to_double()
    {
      w: @cmp.maximum(cell.w, (size.w - (span - 1.0) * BLOCK_GAP) / span),
      h: @cmp.maximum(cell.h, size.h),
    }
  })
  let extent = (count : Int32, size : Double) => {
    count.to_double() * size + (count - 1).to_double() * BLOCK_GAP
  }
  {
    w: extent(grid.cols, cell.w) + 2.0 * group.padding(),
    h: extent(grid.rows, cell.h) + 2.0 * group.padding() + group.title_band(),
  }
}

///|
/// Give every block of the group its position inside `area`, which is at
/// least as large as `group_size`. Blocks are stretched to fill their grid
/// positions; circles keep their fitted size. Returns the frame of the
/// group and stores it in the group.
fn BlockParser::place_group(
  self : BlockParser,
  group : BlockGroup,
  area : Box,
) -> Box? {
  let grid = group.grid()
  let padding = group.padding()
  let left = area.left + padding
  let top = area.top + padding + group.title_band()
  let cell_w = (
      area.right - padding - left - (grid.cols - 1).to_double() * BLOCK_GAP
    ) /
    grid.cols.to_double()
  let cell_h = (
      area.bottom - padding - top - (grid.rows - 1).to_double() * BLOCK_GAP
    ) /
    grid.rows.to_double()
  let mut blocks : Box? = None
  for index, item in group.items {
    let slot = grid.slots[index]
    let span = slot.span.to_double()
    let box = Box::{
      left: left + slot.col.to_double() * (cell_w + BLOCK_GAP),
      top: top + slot.row.to_double() * (cell_h + BLOCK_GAP),
      right: left +
      slot.col.to_double() * (cell_w + BLOCK_GAP) +
      span * cell_w +
      (span - 1.0) * BLOCK_GAP,
      bottom: top + slot.row.to_double() * (cell_h + BLOCK_GAP) + cell_h,
    }
    let placed = match item.content {
      Space => None
      Leaf(node) => Some(self.place_block(node, box, group.depth))
      Nested(inner) => self.place_group(inner, box)
    }
    blocks = Box::join(blocks, placed)
  }
  group.frame = blocks.map(blocks => {
    left: blocks.left - padding,
    top: blocks.top - padding - group.title_band(),
    right: blocks.right + padding,
    bottom: blocks.bottom + padding,
  })
  group.frame
}

///|
/// Center block `node` in `box` and return the area that it covers.
fn BlockParser::place_block(
  self : BlockParser,
  node : Int32,
  box : Box,
  depth : Int32,
) -> Box {
  let block = self.diagram.nodes[node]
  let size = if block.shape is (Circle | DoubleCircle) {
    self.sizes[node]
  } else {
    { w: box.right - box.left, h: box.bottom - box.top, }
  }
  let x = (box.left + box.right) / 2.0
  let y = (box.top + box.bottom) / 2.0
  block.place = At(x~, y~, z=block_depth(depth), w=size.w, h=size.h)
  {
    left: x - size.w / 2.0,
    top: y - size.h / 2.0,
    right: x + size.w / 2.0,
    bottom: y + size.h / 2.0,
  }
}
