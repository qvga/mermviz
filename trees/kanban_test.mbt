///|
test "each kanban column is a frame with a header and its cards below" {
  let source =
    #|kanban
    #|  Todo
    #|    [Create Documentation]
    #|    docs[Create Blog about the new diagram]
    #|  [In progress]
    #|    id6[Create renderer]
    #|  id9[Ready for deploy]
  inspect(
    summary(@trees.parse_kanban, source),
    content=(
      #|kanban TopDown ""
      #|node item1 Stadium "Todo" in 0 cell 0,0,0 tone 0
      #|node item2 Rect "Create Documentation" in 0 cell 0,1,0
      #|node docs Rect "Create Blog about the new diagram" in 0 cell 0,2,0
      #|node item4 Stadium "In progress" in 1 cell 1,0,0 tone 1
      #|node id6 Rect "Create renderer" in 1 cell 1,1,0
      #|node id9 Stadium "Ready for deploy" in 2 cell 2,0,0 tone 2
      #|subgraph item1 "" parent -1
      #|subgraph item4 "" parent -1
      #|subgraph id9 "" parent -1
    ),
  )
}

///|
test "ticket, assignee and priority of a card are shown below its text" {
  let source =
    #|---
    #|title: Sprint 12
    #|---
    #|kanban
    #|  todo[Todo]
    #|    id3[Update DB function]@{ ticket: MC-2037, assigned: 'knsv', priority: 'High' }
    #|    id4[Weird flickering]@{ assigned: "Doe, J", priority: 'Very Low' }
    #|    id5[Plain card]@{ icon: 'bug' }
    #|    id7[Urgent card]@{ priority: 'Very High' }
    #|    id8[Minor card]@{ priority: 'Low' }
  inspect(
    summary(@trees.parse_kanban, source),
    content=(
      #|kanban TopDown "Sprint 12"
      #|node todo Stadium "Todo" in 0 cell 0,0,0 tone 0
      #|node id3 Rect "Update DB function\n---\nMC-2037 · knsv · High" in 0 cell 0,1,0 thick 21
      #|node id4 Rect "Weird flickering\n---\nDoe, J · Very Low" in 0 cell 0,2,0 thick 5
      #|node id5 Rect "Plain card" in 0 cell 0,3,0
      #|node id7 Rect "Urgent card\n---\nVery High" in 0 cell 0,4,0 thick 34
      #|node id8 Rect "Minor card\n---\nLow" in 0 cell 0,5,0 thick 8
      #|subgraph todo "" parent -1
    ),
  )
}

///|
test "the smallest indentation marks the kanban columns" {
  let source =
    #|kanban
    #|    todo[Todo]
    #|        Write tests
    #|          Deeper card
    #|    done[Done]
    #|        Ship
  inspect(
    summary(@trees.parse_kanban, source),
    content=(
      #|kanban TopDown ""
      #|node todo Stadium "Todo" in 0 cell 0,0,0 tone 0
      #|node item2 Rect "Write tests" in 0 cell 0,1,0
      #|node item3 Rect "Deeper card" in 0 cell 0,2,0
      #|node done Stadium "Done" in 1 cell 1,0,0 tone 1
      #|node item5 Rect "Ship" in 1 cell 1,1,0
      #|subgraph todo "" parent -1
      #|subgraph done "" parent -1
    ),
  )
}

///|
test "card metadata without a closing brace is rejected" {
  inspect(
    summary(
      @trees.parse_kanban, "kanban\n  todo[Todo]\n    id1[Task]@{ assigned: 'x'",
    ),
    content=(
      #|error: Line 3: Unclosed `@{`: expected `}` at the end of the line.
    ),
  )
}

///|
test "the sample kanban board parses and lays out without a crash" {
  // Same text as `samples/kanban.mmd`.
  let source =
    #|kanban
    #|  backlog[Backlog]
    #|    t1[Export diagram as SVG]@{ ticket: 'WEB-21', priority: 'Low' }
    #|    t2[Keyboard navigation]@{ ticket: 'WEB-24', assigned: 'mira' }
    #|  todo[To do]
    #|    t3[Parse sankey diagrams]@{ ticket: 'WEB-17', assigned: 'jon', priority: 'High' }
    #|    t4[Dark theme]
    #|  doing[In progress]
    #|    t5[3D camera controls]@{ ticket: 'WEB-12', assigned: 'mira', priority: 'Very High' }
    #|    t6[Label wrapping]@{ ticket: 'WEB-15', assigned: 'alex' }
    #|  review[Review]
    #|    t7[PNG export]@{ ticket: 'WEB-9', assigned: 'jon' }
    #|  done[Done]
    #|    t8[Flowchart parser]
    #|    t9[Layered layout]
    #|    t10[Project setup]@{ priority: 'Very Low' }
  inspect(
    laid_out(@trees.parse_kanban, source),
    content=(
      #|15 nodes, 0 links, 5 subgraphs
    ),
  )
}
