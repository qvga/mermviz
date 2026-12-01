///|
test "the score of a journey task selects its row and layer" {
  let source =
    #|journey
    #|    title My working day
    #|    section Go to work
    #|      Make tea: 5: Me
    #|      Go upstairs: 3: Me
    #|      Do work: 1: Me, Cat
    #|    section Go home
    #|      Go downstairs: 5: Me
    #|      Sit down: 5: Me
  inspect(
    summary(@trees.parse_journey, source),
    content=(
      #|journey LeftRight "My working day"
      #|node task1 Rounded "Make tea\n★ 5 · Me" in 0 cell 0,0,4 tone 0
      #|node task2 Rounded "Go upstairs\n★ 3 · Me" in 0 cell 1,2,2 tone 0
      #|node task3 Rounded "Do work\n★ 1 · Me, Cat" in 0 cell 2,4,0 tone 0
      #|node task4 Rounded "Go downstairs\n★ 5 · Me" in 1 cell 3,0,4 tone 1
      #|node task5 Rounded "Sit down\n★ 5 · Me" in 1 cell 4,0,4 tone 1
      #|edge 0->1 Solid NoEnd/Arrow ""
      #|edge 1->2 Solid NoEnd/Arrow ""
      #|edge 2->3 Solid NoEnd/Arrow ""
      #|edge 3->4 Solid NoEnd/Arrow ""
      #|subgraph section0 "Go to work" parent -1
      #|subgraph section1 "Go home" parent -1
    ),
  )
}

///|
test "a journey task without actors shows only its score" {
  let source =
    #|journey
    #|    accDescr {
    #|      A journey without sections
    #|    }
    #|    Wake up: 2
    #|    Drink coffee: 4:
  inspect(
    summary(@trees.parse_journey, source),
    content=(
      #|journey LeftRight ""
      #|node task1 Rounded "Wake up\n★ 2" in -1 cell 0,3,1
      #|node task2 Rounded "Drink coffee\n★ 4" in -1 cell 1,1,3
      #|edge 0->1 Solid NoEnd/Arrow ""
    ),
  )
}

///|
test "a score outside 1 to 5 uses the nearest row" {
  let source =
    #|journey
    #|    Win the lottery: 9: Me
    #|    Lose the ticket: 0: Me
  inspect(
    summary(@trees.parse_journey, source),
    content=(
      #|journey LeftRight ""
      #|node task1 Rounded "Win the lottery\n★ 9 · Me" in -1 cell 0,0,4
      #|node task2 Rounded "Lose the ticket\n★ 0 · Me" in -1 cell 1,4,0
      #|edge 0->1 Solid NoEnd/Arrow ""
    ),
  )
}

///|
test "a journey task without a valid score is rejected" {
  inspect(
    summary(@trees.parse_journey, "journey\n  title T\n  Make tea"),
    content=(
      #|error: Line 3: Expected a task such as `Make tea: 5: Me`, but `Make tea` has no score.
    ),
  )
  inspect(
    summary(@trees.parse_journey, "journey\n  Make tea: great: Me"),
    content=(
      #|error: Line 2: Expected a score from 1 to 5 after the task name, but found `great`.
    ),
  )
}

///|
test "the sample journey parses and lays out without a crash" {
  // Same text as `samples/journey.mmd`.
  let source =
    #|journey
    #|    title Ordering a coffee online
    #|    section Discover
    #|      Open the app: 4: Customer
    #|      Browse the menu: 5: Customer
    #|      Search for oat latte: 2: Customer
    #|    section Order
    #|      Customize the drink: 4: Customer
    #|      Pay: 3: Customer, Payment provider
    #|      Wait for confirmation: 1: Customer
    #|    section Pick up
    #|      Prepare the drink: 4: Barista
    #|      Collect at the counter: 5: Customer, Barista
    #|      Rate the order: 3: Customer
  inspect(
    laid_out(@trees.parse_journey, source),
    content=(
      #|9 nodes, 8 links, 3 subgraphs
    ),
  )
}
