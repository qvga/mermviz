///|
test "each distinct name is one node labeled with its total flow" {
  // The total of a node is the larger of its inflow and its outflow.
  // The node with the largest total gets the largest depth (89).
  let source =
    #|sankey-beta
    #|Coal,Power,30
    #|Gas,Power,10
    #|Power,Homes,25.5
    #|Power,Losses,14.5
  inspect(
    summary(@trees.parse_sankey, source),
    content=(
      #|sankey LeftRight ""
      #|node Coal Rect "Coal\n30" in -1 auto tone 0 thick 70
      #|node Power Rect "Power\n40" in -1 auto tone 1 thick 89
      #|node Gas Rect "Gas\n10" in -1 auto tone 2 thick 32
      #|node Homes Rect "Homes\n25.5" in -1 auto tone 3 thick 61
      #|node Losses Rect "Losses\n14.5" in -1 auto tone 4 thick 41
      #|edge 0->1 Thick NoEnd/Arrow "30" tone 0
      #|edge 2->1 Thick NoEnd/Arrow "10" tone 2
      #|edge 1->3 Thick NoEnd/Arrow "25.5" tone 1
      #|edge 1->4 Thick NoEnd/Arrow "14.5" tone 1
    ),
  )
}

///|
test "quoted fields keep commas and doubled quotes" {
  let source =
    #|---
    #|title: Budget
    #|---
    #|sankey-beta
    #|
    #|"Income, net",Rent,1200
    #|"Income, net","Food ""organic""", 300.25
    #| Rent , Landlord , 1200
  inspect(
    summary(@trees.parse_sankey, source),
    content=(
      #|sankey LeftRight "Budget"
      #|node Income, net Rect "Income, net\n1500.25" in -1 auto tone 0 thick 89
      #|node Rent Rect "Rent\n1200" in -1 auto tone 1 thick 74
      #|node Food "organic" Rect "Food \"organic\"\n300.25" in -1 auto tone 2 thick 28
      #|node Landlord Rect "Landlord\n1200" in -1 auto tone 3 thick 74
      #|edge 0->1 Thick NoEnd/Arrow "1200" tone 0
      #|edge 0->2 Thick NoEnd/Arrow "300.25" tone 0
      #|edge 1->3 Thick NoEnd/Arrow "1200" tone 1
    ),
  )
}

///|
test "a sankey line that is not source, target, value is rejected" {
  inspect(
    summary(@trees.parse_sankey, "sankey-beta\nA,B"),
    content=(
      #|error: Line 2: Expected `source,target,value`, for example `Coal,Power,25`.
    ),
  )
  inspect(
    summary(@trees.parse_sankey, "sankey-beta\nA,B,many"),
    content=(
      #|error: Line 2: Expected a number as the value, but found `many`.
    ),
  )
  inspect(
    summary(@trees.parse_sankey, "sankey-beta\nA,B,1,2"),
    content=(
      #|error: Line 2: Expected `source,target,value`, for example `Coal,Power,25`.
    ),
  )
  inspect(
    summary(@trees.parse_sankey, "sankey-beta\n\"A,B,1"),
    content=(
      #|error: Line 2: Unclosed quote: add `"` at the end of the field.
    ),
  )
}

///|
test "the sample sankey diagram parses and lays out without a crash" {
  // Same text as `samples/sankey.mmd`.
  let source =
    #|sankey-beta
    #|
    #|Solar,Electricity,120
    #|Wind,Electricity,180
    #|Gas,Electricity,150
    #|Gas,Heating,220
    #|Electricity,Homes,190
    #|Electricity,Industry,210
    #|Electricity,"Losses, grid",50
    #|Heating,Homes,170
    #|Heating,Industry,50
    #|Homes,Lighting,60
    #|Homes,Appliances,130
    #|Homes,"Space heating",170
    #|Industry,Machines,200
    #|Industry,"Process heat",60
  inspect(
    laid_out(@trees.parse_sankey, source),
    content=(
      #|13 nodes, 14 links, 0 subgraphs
    ),
  )
}
