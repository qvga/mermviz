///|
test "blocks fill the columns in reading order" {
  // Blocks without a label have the same size, so the positions show the grid.
  let source =
    #|block-beta
    #|  columns 3
    #|  a b c
    #|  d e
  inspect(
    summary(@trees.parse_block, source),
    content=(
      #|block TopDown ""
      #|node a Rect "a" in -1 at 39,24,0 78x49
      #|node b Rect "b" in -1 at 152,24,0 78x49
      #|node c Rect "c" in -1 at 264,24,0 78x49
      #|node d Rect "d" in -1 at 39,107,0 78x49
      #|node e Rect "e" in -1 at 152,107,0 78x49
    ),
  )
}

///|
test "without a columns statement all blocks share one row" {
  let source =
    #|block-beta
    #|  a b
    #|  c
  inspect(
    summary(@trees.parse_block, source),
    content=(
      #|block TopDown ""
      #|node a Rect "a" in -1 at 39,24,0 78x49
      #|node b Rect "b" in -1 at 152,24,0 78x49
      #|node c Rect "c" in -1 at 264,24,0 78x49
    ),
  )
}

///|
test "a span covers several columns and a space leaves columns empty" {
  let source =
    #|block-beta
    #|  columns 3
    #|  a:3
    #|  b space c
    #|  space:2 d
    #|  e:2 f:2
  inspect(
    summary(@trees.parse_block, source),
    content=(
      #|block TopDown ""
      #|node a Rect "a" in -1 at 152,24,0 303x49
      #|node b Rect "b" in -1 at 39,107,0 78x49
      #|node c Rect "c" in -1 at 264,107,0 78x49
      #|node d Rect "d" in -1 at 264,189,0 78x49
      #|node e Rect "e" in -1 at 95,272,0 191x49
      #|node f Rect "f" in -1 at 95,354,0 191x49
    ),
  )
}

///|
test "each block bracket pair selects its shape" {
  let source =
    #|block-beta
    #|  columns 4
    #|  a["Two words"] b("Rounded") c(["Stadium"]) d[["Sub"]]
    #|  e[("Db")] f(("Circle")) g{"Diamond"} h{{"Hexagon"}}
    #|  right<["Next"]>(right) down<["&nbsp;&nbsp;"]>(down) both<[" "]>(x, down):2
  inspect(
    summary(@trees.parse_block, source),
    content=(
      #|block TopDown ""
      #|node a Rect "Two words" in -1 at 69,44,0 138x88
      #|node b Rounded "Rounded" in -1 at 241,44,0 138x88
      #|node c Stadium "Stadium" in -1 at 413,44,0 138x88
      #|node d Subroutine "Sub" in -1 at 585,44,0 138x88
      #|node e Cylinder "Db" in -1 at 69,165,0 138x88
      #|node f Circle "Circle" in -1 at 241,165,0 88x88
      #|node g Diamond "Diamond" in -1 at 413,165,0 138x88
      #|node h Hexagon "Hexagon" in -1 at 585,165,0 138x88
      #|node right Hexagon "Next" in -1 at 69,287,0 138x88
      #|node down Hexagon "↓" in -1 at 241,287,0 138x88
      #|node both Hexagon "→" in -1 at 499,287,0 310x88
    ),
  )
}

///|
test "a nested block is a frame with its own columns" {
  let source =
    #|block-beta
    #|  columns 2
    #|  a
    #|  block:group:1
    #|    columns 1
    #|    b
    #|    block:inner
    #|      c d
    #|    end
    #|  end
    #|  block
    #|    e
    #|  end
  inspect(
    summary(@trees.parse_block, source),
    content=(
      #|block TopDown ""
      #|node a Rect "a" in -1 at 176,207,0 353x413
      #|node b Rect "b" in 0 at 563,144,34 233x117
      #|node c Rect "c" in 1 at 507,308,68 78x49
      #|node d Rect "d" in 1 at 620,308,68 78x49
      #|node e Rect "e" in 2 at 176,667,34 311x345
      #|subgraph group "" parent -1
      #|subgraph inner "" parent 0
      #|subgraph block2 "" parent -1
    ),
  )
}

///|
test "links use flowchart syntax and attach to blocks and block frames" {
  let source =
    #|block-beta
    #|  columns 3
    #|  a space b
    #|  block:group:3
    #|    c d
    #|  end
    #|  a --> b
    #|  b -- "reads" --> group
    #|  group -.-> a
    #|  c ---|both| d
    #|  classDef blue fill:#66f
    #|  class a blue
    #|  style b fill:#f96
  inspect(
    summary(@trees.parse_block, source),
    content=(
      #|block TopDown ""
      #|node a Rect "a" in -1 at 39,58,0 78x117
      #|node b Rect "b" in -1 at 264,58,0 78x117
      #|node c Rect "c" in 0 at 78,222,34 114x49
      #|node d Rect "d" in 0 at 226,222,34 114x49
      #|node anchor4 Hidden "" in -1 at 152,151,34 0x0
      #|node anchor5 Hidden "" in -1 at 152,151,34 0x0
      #|edge 0->1 Solid NoEnd/Arrow ""
      #|edge 1->4 Solid NoEnd/Arrow "reads"
      #|edge 5->0 Dotted NoEnd/Arrow ""
      #|edge 2->3 Solid NoEnd/NoEnd "both"
      #|subgraph group "" parent -1
    ),
  )
}

///|
test "invalid block statements are rejected" {
  inspect(
    summary(@trees.parse_block, "block-beta\n  columns many"),
    content=(
      #|error: Line 2: Expected a number or `auto` after `columns`, but found `many`.
    ),
  )
  inspect(
    summary(@trees.parse_block, "block-beta\n  a\n  end"),
    content=(
      #|error: Line 3: `end` without a matching `block`.
    ),
  )
  inspect(
    summary(@trees.parse_block, "block-beta\n  a[\"open"),
    content=(
      #|error: Line 2: Unclosed bracket in block `a["open`.
    ),
  )
  inspect(
    summary(@trees.parse_block, "block-beta\n  [\"no id\"]"),
    content=(
      #|error: Line 2: Expected a block id before the label in `["no id"]`.
    ),
  )
  inspect(
    summary(@trees.parse_block, "block-beta\n  a<[\"x\"]>"),
    content=(
      #|error: Line 2: Expected a block arrow such as `id<["Label"]>(right)`, but found `a<["x"]>`.
    ),
  )
  inspect(
    summary(@trees.parse_block, "block-beta\n  a b\n  a --> missing"),
    content=(
      #|error: Line 3: The link uses `missing`, but no block has this id.
    ),
  )
  inspect(
    summary(
      @trees.parse_block, "block-beta\n  a\n  block:empty\n  end\n  a --> empty",
    ),
    content=(
      #|error: Line 5: A link cannot attach to a `block` without blocks in it.
    ),
  )
  inspect(
    summary(@trees.parse_block, "block-beta\n  a b\n  a -->"),
    content=(
      #|error: Line 3: Expected a node id but found the end of the line.
    ),
  )
  inspect(
    summary(@trees.parse_block, "block-beta\n  a\n  block:a\n  end"),
    content=(
      #|error: Line 3: The id `a` is used by more than one block.
    ),
  )
}

///|
test "the sample block diagram parses and lays out without a crash" {
  // Same text as `samples/block.mmd`.
  let source =
    #|block-beta
    #|  columns 3
    #|  browser(["Browser"]):3
    #|  space:3
    #|  gateway["API gateway"]:3
    #|  down<["&nbsp;"]>(down):3
    #|  block:services:3
    #|    columns 3
    #|    auth["Auth"] orders["Orders"] billing["Billing"]
    #|  end
    #|  space:3
    #|  cache(("Cache")) space db[("Database")]
    #|  browser --> gateway
    #|  services --> cache
    #|  services --> db
    #|  orders -- "events" --> billing
    #|  style gateway fill:#f96
  inspect(
    laid_out(@trees.parse_block, source),
    content=(
      #|10 nodes, 4 links, 1 subgraphs
    ),
  )
}
