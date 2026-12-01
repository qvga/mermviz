///|
fn sequence(source : String) -> String {
  summary(@uml.parse_sequence, source)
}

///|
test "participants take columns in the order of declaration and first use" {
  let source =
    #|sequenceDiagram
    #|  participant B as Bob<br/>Builder
    #|  actor A
    #|  C->>A: hi
  inspect(
    sequence(source),
    content=(
      #|sequence TopDown ""
      #|node B Rect "Bob\nBuilder" in -1 at 0,0
      #|node A Rounded "A" in -1 at 1,0
      #|node C Rect "C" in -1 at 2,0
      #|node C@1 Hidden "" in -1 at 2,1
      #|node A@1 Hidden "" in -1 at 1,1
      #|node B@end Hidden "" in -1 at 0,2
      #|node A@end Hidden "" in -1 at 1,2
      #|node C@end Hidden "" in -1 at 2,2
      #|edge C@1 -> A@1 Solid NoEnd/Arrow "hi"
      #|edge B -> B@end Dotted NoEnd/NoEnd ""
      #|edge A -> A@end Dotted NoEnd/NoEnd ""
      #|edge C -> C@end Dotted NoEnd/NoEnd ""
    ),
  )
}

///|
test "each arrow type sets the line style and the end markers" {
  let source =
    #|sequenceDiagram
    #|  A->B: solid without arrow
    #|  A-->B: dotted without arrow
    #|  A->>B: solid with arrow
    #|  A-->>B: dotted with arrow
    #|  A-xB: solid with cross
    #|  A--xB: dotted with cross
    #|  A-)B: solid async
    #|  A--)B: dotted async
    #|  A<<->>B: solid both ways
    #|  A<<-->>B: dotted both ways
  inspect(
    sequence(source),
    content=(
      #|sequence TopDown ""
      #|node A Rect "A" in -1 at 0,0
      #|node B Rect "B" in -1 at 1,0
      #|node A@1 Hidden "" in -1 at 0,1
      #|node B@1 Hidden "" in -1 at 1,1
      #|node A@2 Hidden "" in -1 at 0,2
      #|node B@2 Hidden "" in -1 at 1,2
      #|node A@3 Hidden "" in -1 at 0,3
      #|node B@3 Hidden "" in -1 at 1,3
      #|node A@4 Hidden "" in -1 at 0,4
      #|node B@4 Hidden "" in -1 at 1,4
      #|node A@5 Hidden "" in -1 at 0,5
      #|node B@5 Hidden "" in -1 at 1,5
      #|node A@6 Hidden "" in -1 at 0,6
      #|node B@6 Hidden "" in -1 at 1,6
      #|node A@7 Hidden "" in -1 at 0,7
      #|node B@7 Hidden "" in -1 at 1,7
      #|node A@8 Hidden "" in -1 at 0,8
      #|node B@8 Hidden "" in -1 at 1,8
      #|node A@9 Hidden "" in -1 at 0,9
      #|node B@9 Hidden "" in -1 at 1,9
      #|node A@10 Hidden "" in -1 at 0,10
      #|node B@10 Hidden "" in -1 at 1,10
      #|node A@end Hidden "" in -1 at 0,11
      #|node B@end Hidden "" in -1 at 1,11
      #|edge A@1 -> B@1 Solid NoEnd/NoEnd "solid without arrow"
      #|edge A@2 -> B@2 Dotted NoEnd/NoEnd "dotted without arrow"
      #|edge A@3 -> B@3 Solid NoEnd/Arrow "solid with arrow"
      #|edge A@4 -> B@4 Dotted NoEnd/Arrow "dotted with arrow"
      #|edge A@5 -> B@5 Solid NoEnd/Cross "solid with cross"
      #|edge A@6 -> B@6 Dotted NoEnd/Cross "dotted with cross"
      #|edge A@7 -> B@7 Solid NoEnd/Arrow "solid async"
      #|edge A@8 -> B@8 Dotted NoEnd/Arrow "dotted async"
      #|edge A@9 -> B@9 Solid Arrow/Arrow "solid both ways"
      #|edge A@10 -> B@10 Dotted Arrow/Arrow "dotted both ways"
      #|edge A -> A@end Dotted NoEnd/NoEnd ""
      #|edge B -> B@end Dotted NoEnd/NoEnd ""
    ),
  )
}

///|
test "activation marks are removed from the receiver of a message" {
  let source =
    #|sequenceDiagram
    #|  Alice->>+John: Hello
    #|  John-->>-Alice: Great
    #|  activate John
    #|  deactivate John
  inspect(
    sequence(source),
    content=(
      #|sequence TopDown ""
      #|node Alice Rect "Alice" in -1 at 0,0
      #|node John Rect "John" in -1 at 1,0
      #|node Alice@1 Hidden "" in -1 at 0,1
      #|node John@1 Hidden "" in -1 at 1,1
      #|node John@2 Hidden "" in -1 at 1,2
      #|node Alice@2 Hidden "" in -1 at 0,2
      #|node Alice@end Hidden "" in -1 at 0,3
      #|node John@end Hidden "" in -1 at 1,3
      #|edge Alice@1 -> John@1 Solid NoEnd/Arrow "Hello"
      #|edge John@2 -> Alice@2 Dotted NoEnd/Arrow "Great"
      #|edge Alice -> Alice@end Dotted NoEnd/NoEnd ""
      #|edge John -> John@end Dotted NoEnd/NoEnd ""
    ),
  )
}

///|
test "a message to the same participant becomes a text on its lifeline" {
  inspect(
    sequence("sequenceDiagram\n  A->>A: think"),
    content=(
      #|sequence TopDown ""
      #|node A Rect "A" in -1 at 0,0
      #|node A@1 Text "↻ think" in -1 at 0,1
      #|node A@end Hidden "" in -1 at 0,2
      #|edge A -> A@end Dotted NoEnd/NoEnd ""
    ),
  )
}

///|
test "a note is placed in its own row in front of the lifelines" {
  let source =
    #|sequenceDiagram
    #|  participant A
    #|  participant B
    #|  participant C
    #|  Note right of A: beside A
    #|  note left of B: beside B
    #|  Note over A,C: A note over three participants that is long enough to wrap
  inspect(
    sequence(source),
    content=(
      #|sequence TopDown ""
      #|node A Rect "A" in -1 at 0,0
      #|node B Rect "B" in -1 at 1,0
      #|node C Rect "C" in -1 at 2,0
      #|node note@1 Note "beside A" in -1 at 0,1 layer 1
      #|node note@2 Note "beside B" in -1 at 1,2 layer 1
      #|node note@3 Note "A note over three\nparticipants that is\nlong enough to wrap" in -1 at 1,3 layer 1
      #|node A@end Hidden "" in -1 at 0,4
      #|node B@end Hidden "" in -1 at 1,4
      #|node C@end Hidden "" in -1 at 2,4
      #|edge A -> A@end Dotted NoEnd/NoEnd ""
      #|edge B -> B@end Dotted NoEnd/NoEnd ""
      #|edge C -> C@end Dotted NoEnd/NoEnd ""
    ),
  )
}

///|
test "blocks become nested subgraphs that hold the anchors of their rows" {
  let source =
    #|sequenceDiagram
    #|  A->>B: before
    #|  loop every minute
    #|    A->>B: ping
    #|    alt is up
    #|      B-->>A: pong
    #|    else is down
    #|      B--xA: timeout
    #|    end
    #|  end
    #|  A->>B: after
  inspect(
    sequence(source),
    content=(
      #|sequence TopDown ""
      #|node A Rect "A" in -1 at 0,0
      #|node B Rect "B" in -1 at 1,0
      #|node A@1 Hidden "" in -1 at 0,1
      #|node B@1 Hidden "" in -1 at 1,1
      #|node A@3 Hidden "" in 0 at 0,3
      #|node B@3 Hidden "" in 0 at 1,3
      #|node B@5 Hidden "" in 1 at 1,5
      #|node A@5 Hidden "" in 1 at 0,5
      #|node B@7 Hidden "" in 2 at 1,7
      #|node A@7 Hidden "" in 2 at 0,7
      #|node A@10 Hidden "" in -1 at 0,10
      #|node B@10 Hidden "" in -1 at 1,10
      #|node A@end Hidden "" in -1 at 0,11
      #|node B@end Hidden "" in -1 at 1,11
      #|edge A@1 -> B@1 Solid NoEnd/Arrow "before"
      #|edge A@3 -> B@3 Solid NoEnd/Arrow "ping"
      #|edge B@5 -> A@5 Dotted NoEnd/Arrow "pong"
      #|edge B@7 -> A@7 Dotted NoEnd/Cross "timeout"
      #|edge A@10 -> B@10 Solid NoEnd/Arrow "after"
      #|edge A -> A@end Dotted NoEnd/NoEnd ""
      #|edge B -> B@end Dotted NoEnd/NoEnd ""
      #|subgraph 0 block0 "loop every minute" parent -1
      #|subgraph 1 block1 "alt is up" parent 0
      #|subgraph 2 block2 "else is down" parent 0
    ),
  )
}

///|
test "every block keyword opens a subgraph with the statement as title" {
  let source =
    #|sequenceDiagram
    #|  opt maybe
    #|    A->>B: one
    #|  end
    #|  par first
    #|    A->>B: two
    #|  and second
    #|    A->>B: three
    #|  end
    #|  critical connect
    #|    A->>B: four
    #|  option timeout
    #|    A->>B: five
    #|  end
    #|  break on error
    #|    A->>B: six
    #|  end
    #|  rect rgb(200, 220, 255)
    #|    A->>B: seven
    #|  end
  let subgraphs = sequence(source)
    .split("\n")
    .filter(line => line.has_prefix("subgraph"))
    .map(line => line.to_owned())
    .collect()
    .join("\n")
  inspect(
    subgraphs,
    content=(
      #|subgraph 0 block0 "opt maybe" parent -1
      #|subgraph 1 block1 "par first" parent -1
      #|subgraph 2 block2 "and second" parent -1
      #|subgraph 3 block3 "critical connect" parent -1
      #|subgraph 4 block4 "option timeout" parent -1
      #|subgraph 5 block5 "break on error" parent -1
      #|subgraph 6 block6 "" parent -1
    ),
  )
}

///|
test "autonumber puts a running number in front of message labels" {
  let source =
    #|sequenceDiagram
    #|  autonumber
    #|  A->>B: first
    #|  B->>B: second
    #|  autonumber 10 5
    #|  A->>B: third
    #|  A->>B: fourth
    #|  autonumber off
    #|  A->>B: last
  inspect(
    sequence(source),
    content=(
      #|sequence TopDown ""
      #|node A Rect "A" in -1 at 0,0
      #|node B Rect "B" in -1 at 1,0
      #|node A@1 Hidden "" in -1 at 0,1
      #|node B@1 Hidden "" in -1 at 1,1
      #|node B@2 Text "↻ 2. second" in -1 at 1,2
      #|node A@3 Hidden "" in -1 at 0,3
      #|node B@3 Hidden "" in -1 at 1,3
      #|node A@4 Hidden "" in -1 at 0,4
      #|node B@4 Hidden "" in -1 at 1,4
      #|node A@5 Hidden "" in -1 at 0,5
      #|node B@5 Hidden "" in -1 at 1,5
      #|node A@end Hidden "" in -1 at 0,6
      #|node B@end Hidden "" in -1 at 1,6
      #|edge A@1 -> B@1 Solid NoEnd/Arrow "1. first"
      #|edge A@3 -> B@3 Solid NoEnd/Arrow "10. third"
      #|edge A@4 -> B@4 Solid NoEnd/Arrow "15. fourth"
      #|edge A@5 -> B@5 Solid NoEnd/Arrow "last"
      #|edge A -> A@end Dotted NoEnd/NoEnd ""
      #|edge B -> B@end Dotted NoEnd/NoEnd ""
    ),
  )
}

///|
test "a box groups its participants in a subgraph" {
  let source =
    #|sequenceDiagram
    #|  box Purple Front office
    #|    participant A
    #|    actor B
    #|  end
    #|  box rgb(33, 66, 99) Back office
    #|    participant C
    #|  end
    #|  box Another group
    #|    participant D
    #|  end
    #|  participant E
  inspect(
    sequence(source),
    content=(
      #|sequence TopDown ""
      #|node A Rect "A" in 0 at 0,0
      #|node B Rounded "B" in 0 at 1,0
      #|node C Rect "C" in 1 at 2,0
      #|node D Rect "D" in 2 at 3,0
      #|node E Rect "E" in -1 at 4,0
      #|node A@end Hidden "" in -1 at 0,1
      #|node B@end Hidden "" in -1 at 1,1
      #|node C@end Hidden "" in -1 at 2,1
      #|node D@end Hidden "" in -1 at 3,1
      #|node E@end Hidden "" in -1 at 4,1
      #|edge A -> A@end Dotted NoEnd/NoEnd ""
      #|edge B -> B@end Dotted NoEnd/NoEnd ""
      #|edge C -> C@end Dotted NoEnd/NoEnd ""
      #|edge D -> D@end Dotted NoEnd/NoEnd ""
      #|edge E -> E@end Dotted NoEnd/NoEnd ""
      #|subgraph 0 box0 "Front office" parent -1
      #|subgraph 1 box1 "Back office" parent -1
      #|subgraph 2 box2 "Another group" parent -1
    ),
  )
}

///|
test "the column gap follows the widest message label and the title is read" {
  let diagram = @uml.parse_sequence(
    @mermaid.Source::read(
      "---\ntitle: From front matter\n---\nsequenceDiagram\n  A->>B: short",
    ),
  )
  inspect(diagram.title, content="From front matter")
  inspect(diagram.col_gap, content="89")
  let diagram = @uml.parse_sequence(
    @mermaid.Source::read(
      "sequenceDiagram\n  title: From statement\n  A->>B: a message label with many words",
    ),
  )
  inspect(diagram.title, content="From statement")
  inspect(
    diagram.col_gap.round(),
    content=(
      #|149
    ),
  )
}

///|
test "statements that do not change the structure are skipped" {
  let source =
    #|sequenceDiagram
    #|  accTitle: Accessible title
    #|  accDescr {
    #|    A description
    #|    over two lines
    #|  }
    #|  participant A
    #|  create participant B
    #|  A->>B: hello
    #|  link A: Dashboard @ https://example.com
    #|  links A: {"Wiki": "https://example.com"}
    #|  destroy B
  inspect(
    sequence(source),
    content=(
      #|sequence TopDown ""
      #|node A Rect "A" in -1 at 0,0
      #|node B Rect "B" in -1 at 1,0
      #|node A@1 Hidden "" in -1 at 0,1
      #|node B@1 Hidden "" in -1 at 1,1
      #|node A@end Hidden "" in -1 at 0,2
      #|node B@end Hidden "" in -1 at 1,2
      #|edge A@1 -> B@1 Solid NoEnd/Arrow "hello"
      #|edge A -> A@end Dotted NoEnd/NoEnd ""
      #|edge B -> B@end Dotted NoEnd/NoEnd ""
    ),
  )
}

///|
test "invalid sequence input reports the line and the reason" {
  inspect(
    sequence("sequenceDiagram\n  A->>B: hi\n  this is no message"),
    content=(
      #|error: Line 3: Expected a message such as `Alice->>Bob: Hello` but found `this is no message`.
    ),
  )
  inspect(
    sequence("sequenceDiagram\n  A->>"),
    content=(
      #|error: Line 2: Expected a message such as `Alice->>Bob: Hello` but found `A->>`.
    ),
  )
  inspect(
    sequence("sequenceDiagram\n  end"),
    content=(
      #|error: Line 2: `end` without a matching block such as `loop` or `alt`.
    ),
  )
  inspect(
    sequence("sequenceDiagram\n  else other"),
    content=(
      #|error: Line 2: `else` outside of a block.
    ),
  )
  inspect(
    sequence("sequenceDiagram\n  loop forever\n  A->>B: hi"),
    content=(
      #|error: Line 3: Missing `end` to close a block or box.
    ),
  )
  inspect(
    sequence("sequenceDiagram\n  Note beside A: text"),
    content=(
      #|error: Line 2: Expected a note such as `Note right of Alice: text` or `Note over Alice,Bob: text`.
    ),
  )
  inspect(
    sequence("sequenceDiagram\n  autonumber ten"),
    content=(
      #|error: Line 2: Expected a number after `autonumber` but found `ten`.
    ),
  )
  inspect(
    sequence("sequenceDiagram\n  participant"),
    content=(
      #|error: Line 2: Expected a participant name, for example `participant Alice`.
    ),
  )
}

///|
test "the sequence sample parses and lays out" {
  let source =
    #|sequenceDiagram
    #|    title Checkout with card payment
    #|    autonumber
    #|    actor Customer
    #|    participant Shop as Web shop
    #|    box Backend services
    #|        participant Orders as Order service
    #|        participant Pay as Payment provider
    #|    end
    #|    Customer->>Shop: Place order
    #|    Shop->>+Orders: Create order
    #|    Orders->>Orders: Reserve stock
    #|    Orders->>+Pay: Authorize card
    #|    Note over Orders,Pay: Card data never reaches the order service
    #|    alt Card accepted
    #|        Pay-->>Orders: Authorization code
    #|        Orders-->>Shop: Order confirmed
    #|        Shop-->>Customer: Show receipt
    #|    else Card declined
    #|        Pay-->>-Orders: Decline reason
    #|        Orders-->>-Shop: Payment failed
    #|        Shop-->>Customer: Ask for another card
    #|    end
    #|    loop Every hour until shipped
    #|        Shop-)Customer: Send delivery status
    #|    end
  inspect(
    sequence(source),
    content=(
      #|sequence TopDown "Checkout with card payment"
      #|node Customer Rounded "Customer" in -1 at 0,0
      #|node Shop Rect "Web shop" in -1 at 1,0
      #|node Orders Rect "Order service" in 0 at 2,0
      #|node Pay Rect "Payment provider" in 0 at 3,0
      #|node Customer@1 Hidden "" in -1 at 0,1
      #|node Shop@1 Hidden "" in -1 at 1,1
      #|node Shop@2 Hidden "" in -1 at 1,2
      #|node Orders@2 Hidden "" in -1 at 2,2
      #|node Orders@3 Text "↻ 3. Reserve stock" in -1 at 2,3
      #|node Orders@4 Hidden "" in -1 at 2,4
      #|node Pay@4 Hidden "" in -1 at 3,4
      #|node note@5 Note "Card data never reaches\nthe order service" in -1 at 2,5 layer 1
      #|node Pay@7 Hidden "" in 1 at 3,7
      #|node Orders@7 Hidden "" in 1 at 2,7
      #|node Orders@8 Hidden "" in 1 at 2,8
      #|node Shop@8 Hidden "" in 1 at 1,8
      #|node Shop@9 Hidden "" in 1 at 1,9
      #|node Customer@9 Hidden "" in 1 at 0,9
      #|node Pay@11 Hidden "" in 2 at 3,11
      #|node Orders@11 Hidden "" in 2 at 2,11
      #|node Orders@12 Hidden "" in 2 at 2,12
      #|node Shop@12 Hidden "" in 2 at 1,12
      #|node Shop@13 Hidden "" in 2 at 1,13
      #|node Customer@13 Hidden "" in 2 at 0,13
      #|node Shop@16 Hidden "" in 3 at 1,16
      #|node Customer@16 Hidden "" in 3 at 0,16
      #|node Customer@end Hidden "" in -1 at 0,18
      #|node Shop@end Hidden "" in -1 at 1,18
      #|node Orders@end Hidden "" in -1 at 2,18
      #|node Pay@end Hidden "" in -1 at 3,18
      #|edge Customer@1 -> Shop@1 Solid NoEnd/Arrow "1. Place order"
      #|edge Shop@2 -> Orders@2 Solid NoEnd/Arrow "2. Create order"
      #|edge Orders@4 -> Pay@4 Solid NoEnd/Arrow "4. Authorize card"
      #|edge Pay@7 -> Orders@7 Dotted NoEnd/Arrow "5. Authorization code"
      #|edge Orders@8 -> Shop@8 Dotted NoEnd/Arrow "6. Order confirmed"
      #|edge Shop@9 -> Customer@9 Dotted NoEnd/Arrow "7. Show receipt"
      #|edge Pay@11 -> Orders@11 Dotted NoEnd/Arrow "8. Decline reason"
      #|edge Orders@12 -> Shop@12 Dotted NoEnd/Arrow "9. Payment failed"
      #|edge Shop@13 -> Customer@13 Dotted NoEnd/Arrow "10. Ask for another card"
      #|edge Shop@16 -> Customer@16 Solid NoEnd/Arrow "11. Send delivery status"
      #|edge Customer -> Customer@end Dotted NoEnd/NoEnd ""
      #|edge Shop -> Shop@end Dotted NoEnd/NoEnd ""
      #|edge Orders -> Orders@end Dotted NoEnd/NoEnd ""
      #|edge Pay -> Pay@end Dotted NoEnd/NoEnd ""
      #|subgraph 0 box0 "Backend services" parent -1
      #|subgraph 1 block1 "alt Card accepted" parent -1
      #|subgraph 2 block2 "else Card declined" parent -1
      #|subgraph 3 block3 "loop Every hour until shipped" parent -1
    ),
  )
  inspect(
    layout_summary(@uml.parse_sequence, source),
    content=(
      #|1033 x 914, 30 nodes, 4 frames
    ),
  )
}
