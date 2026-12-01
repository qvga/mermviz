///|
test "each commit takes a column and each branch a row and a layer" {
  let source =
    #|gitGraph
    #|    commit
    #|    commit
    #|    branch develop
    #|    checkout develop
    #|    commit
    #|    checkout main
    #|    commit
    #|    merge develop
    #|    commit
  inspect(
    summary(@trees.parse_git_graph, source),
    content=(
      #|gitGraph LeftRight ""
      #|node commit1 Circle "1" in -1 cell 1,0,0 tone 0
      #|node commit2 Circle "2" in -1 cell 2,0,0 tone 0
      #|node commit3 Circle "3" in -1 cell 3,1,1 tone 1
      #|node commit4 Circle "4" in -1 cell 4,0,0 tone 0
      #|node commit5 DoubleCircle "5" in -1 cell 5,0,0 tone 0
      #|node commit6 Circle "6" in -1 cell 6,0,0 tone 0
      #|node branch-main Text "main" in -1 cell 0,0,0 tone 0
      #|node branch-develop Text "develop" in -1 cell 0,1,1 tone 1
      #|edge 0->1 Solid NoEnd/NoEnd "" tone 0
      #|edge 1->2 Solid NoEnd/NoEnd "" tone 1
      #|edge 1->3 Solid NoEnd/NoEnd "" tone 0
      #|edge 3->4 Solid NoEnd/NoEnd "" tone 0
      #|edge 2->4 Solid NoEnd/NoEnd "" tone 1
      #|edge 4->5 Solid NoEnd/NoEnd "" tone 0
    ),
  )
}

///|
test "commit options set the id, the tag and the shape" {
  let source =
    #|gitGraph
    #|    commit id: "Alpha"
    #|    commit id:"Beta" tag: "v1.0"
    #|    commit type: HIGHLIGHT msg: "not shown"
    #|    commit id: "Gamma" type: REVERSE tag: "broken"
    #|    commit type: NORMAL
  inspect(
    summary(@trees.parse_git_graph, source),
    content=(
      #|gitGraph LeftRight ""
      #|node commit1 Circle "Alpha" in -1 cell 1,0,0 tone 0
      #|node commit2 Circle "Beta\n[v1.0]" in -1 cell 2,0,0 tone 0
      #|node commit3 Rect "3" in -1 cell 3,0,0 tone 0
      #|node commit4 Hexagon "Gamma\n[broken]" in -1 cell 4,0,0 tone 0
      #|node commit5 Circle "5" in -1 cell 5,0,0 tone 0
      #|node branch-main Text "main" in -1 cell 0,0,0 tone 0
      #|edge 0->1 Solid NoEnd/NoEnd "" tone 0
      #|edge 1->2 Solid NoEnd/NoEnd "" tone 0
      #|edge 2->3 Solid NoEnd/NoEnd "" tone 0
      #|edge 3->4 Solid NoEnd/NoEnd "" tone 0
    ),
  )
}

///|
test "a merge commit has two parents and accepts commit options" {
  let source =
    #|gitGraph
    #|    commit
    #|    branch feature
    #|    commit
    #|    switch main
    #|    merge feature id: "M" tag: "v2" type: REVERSE
  inspect(
    summary(@trees.parse_git_graph, source),
    content=(
      #|gitGraph LeftRight ""
      #|node commit1 Circle "1" in -1 cell 1,0,0 tone 0
      #|node commit2 Circle "2" in -1 cell 2,1,1 tone 1
      #|node commit3 Hexagon "M\n[v2]" in -1 cell 3,0,0 tone 0
      #|node branch-main Text "main" in -1 cell 0,0,0 tone 0
      #|node branch-feature Text "feature" in -1 cell 0,1,1 tone 1
      #|edge 0->1 Solid NoEnd/NoEnd "" tone 1
      #|edge 0->2 Solid NoEnd/NoEnd "" tone 0
      #|edge 1->2 Solid NoEnd/NoEnd "" tone 1
    ),
  )
}

///|
test "a cherry-pick adds a dotted link from the copied commit" {
  let source =
    #|gitGraph
    #|    commit id: "ZERO"
    #|    branch develop
    #|    commit id: "A"
    #|    checkout main
    #|    cherry-pick id: "A"
  inspect(
    summary(@trees.parse_git_graph, source),
    content=(
      #|gitGraph LeftRight ""
      #|node commit1 Circle "ZERO" in -1 cell 1,0,0 tone 0
      #|node commit2 Circle "A" in -1 cell 2,1,1 tone 1
      #|node commit3 Circle "pick A" in -1 cell 3,0,0 tone 0
      #|node branch-main Text "main" in -1 cell 0,0,0 tone 0
      #|node branch-develop Text "develop" in -1 cell 0,1,1 tone 1
      #|edge 0->1 Solid NoEnd/NoEnd "" tone 1
      #|edge 0->2 Solid NoEnd/NoEnd "" tone 0
      #|edge 1->2 Dotted NoEnd/Arrow "" tone 0
    ),
  )
}

///|
test "the order option sorts the branch rows" {
  // Rows: main, `test 3`, test2, test1. `test 3` was created at the first
  // commit, so its commit links to that commit.
  let source =
    #|gitGraph
    #|    commit
    #|    branch test1 order: 3
    #|    branch test2 order: 2
    #|    branch "test 3" order: 1
    #|    commit
  inspect(
    summary(@trees.parse_git_graph, source),
    content=(
      #|gitGraph LeftRight ""
      #|node commit1 Circle "1" in -1 cell 1,0,0 tone 0
      #|node commit2 Circle "2" in -1 cell 2,1,1 tone 3
      #|node branch-main Text "main" in -1 cell 0,0,0 tone 0
      #|node branch-test1 Text "test1" in -1 cell 0,3,3 tone 1
      #|node branch-test2 Text "test2" in -1 cell 0,2,2 tone 2
      #|node branch-test 3 Text "test 3" in -1 cell 0,1,1 tone 3
      #|edge 0->1 Solid NoEnd/NoEnd "" tone 3
    ),
  )
}

///|
test "the header TB swaps columns and rows" {
  let source =
    #|gitGraph TB:
    #|    commit
    #|    branch dev
    #|    commit
  inspect(
    summary(@trees.parse_git_graph, source),
    content=(
      #|gitGraph TopDown ""
      #|node commit1 Circle "1" in -1 cell 0,1,0 tone 0
      #|node commit2 Circle "2" in -1 cell 1,2,1 tone 1
      #|node branch-main Text "main" in -1 cell 0,0,0 tone 0
      #|node branch-dev Text "dev" in -1 cell 1,0,1 tone 1
      #|edge 0->1 Solid NoEnd/NoEnd "" tone 1
    ),
  )
}

///|
test "the header BT counts commits from the bottom row" {
  let source =
    #|gitGraph BT:
    #|    commit
    #|    branch dev
    #|    commit
  inspect(
    summary(@trees.parse_git_graph, source),
    content=(
      #|gitGraph BottomUp ""
      #|node commit1 Circle "1" in -1 cell 0,1,0 tone 0
      #|node commit2 Circle "2" in -1 cell 1,0,1 tone 1
      #|node branch-main Text "main" in -1 cell 0,2,0 tone 0
      #|node branch-dev Text "dev" in -1 cell 1,2,1 tone 1
      #|edge 0->1 Solid NoEnd/NoEnd "" tone 1
    ),
  )
}

///|
test "the first checkout of an unknown branch names the main branch" {
  // The configuration option `mainBranchName` is not visible to the parser.
  let source =
    #|gitGraph
    #|    commit id: "NewYork"
    #|    branch MetroLine2
    #|    commit id: "Chicago"
    #|    checkout MetroLine1
    #|    commit id: "Boston"
  inspect(
    summary(@trees.parse_git_graph, source),
    content=(
      #|gitGraph LeftRight ""
      #|node commit1 Circle "NewYork" in -1 cell 1,0,0 tone 0
      #|node commit2 Circle "Chicago" in -1 cell 2,1,1 tone 1
      #|node commit3 Circle "Boston" in -1 cell 3,0,0 tone 0
      #|node branch-MetroLine1 Text "MetroLine1" in -1 cell 0,0,0 tone 0
      #|node branch-MetroLine2 Text "MetroLine2" in -1 cell 0,1,1 tone 1
      #|edge 0->1 Solid NoEnd/NoEnd "" tone 1
      #|edge 0->2 Solid NoEnd/NoEnd "" tone 0
    ),
  )
}

///|
test "a statement that names an unknown branch or commit is rejected" {
  inspect(
    summary(
      @trees.parse_git_graph, "gitGraph\n  commit\n  checkout main\n  checkout nowhere",
    ),
    content=(
      #|error: Line 4: Unknown branch `nowhere`. Create it with `branch nowhere` on an earlier line.
    ),
  )
  inspect(
    summary(@trees.parse_git_graph, "gitGraph\n  commit\n  merge nowhere"),
    content=(
      #|error: Line 3: Unknown branch `nowhere`. Create it with `branch nowhere` on an earlier line.
    ),
  )
  inspect(
    summary(@trees.parse_git_graph, "gitGraph\n  commit\n  merge main"),
    content=(
      #|error: Line 3: Branch `main` cannot be merged into itself.
    ),
  )
  inspect(
    summary(
      @trees.parse_git_graph, "gitGraph\n  branch dev\n  checkout main\n  merge dev",
    ),
    content=(
      #|error: Line 4: Branch `dev` has no commits to merge.
    ),
  )
  inspect(
    summary(@trees.parse_git_graph, "gitGraph\n  commit\n  branch main"),
    content=(
      #|error: Line 3: Branch `main` exists already. Use `checkout main`.
    ),
  )
  inspect(
    summary(@trees.parse_git_graph, "gitGraph\n  commit\n  branch"),
    content=(
      #|error: Line 3: Expected a branch name, for example `branch develop`.
    ),
  )
  inspect(
    summary(
      @trees.parse_git_graph, "gitGraph\n  commit\n  branch dev order: first",
    ),
    content=(
      #|error: Line 3: Expected a number after `order:`, but found `first`.
    ),
  )
  inspect(
    summary(
      @trees.parse_git_graph, "gitGraph\n  commit\n  cherry-pick id: \"X\"",
    ),
    content=(
      #|error: Line 3: Unknown commit `X`. Give the commit an id with `commit id: "X"`.
    ),
  )
  inspect(
    summary(@trees.parse_git_graph, "gitGraph\n  commit\n  cherry-pick"),
    content=(
      #|error: Line 3: Expected the commit to copy, for example `cherry-pick id: "A"`.
    ),
  )
  inspect(
    summary(@trees.parse_git_graph, "gitGraph\n  commit id: \"open"),
    content=(
      #|error: Line 2: Unclosed quote: add `"` after the text.
    ),
  )
}

///|
test "the sample git graph parses and lays out without a crash" {
  // Same text as `samples/gitgraph.mmd`.
  let source =
    #|gitGraph
    #|    commit id: "init"
    #|    commit id: "setup"
    #|    branch develop
    #|    commit id: "api"
    #|    branch feature/login
    #|    commit id: "form"
    #|    commit id: "oauth"
    #|    checkout develop
    #|    commit id: "docs"
    #|    merge feature/login
    #|    checkout main
    #|    branch hotfix
    #|    commit id: "fix" type: HIGHLIGHT
    #|    checkout main
    #|    merge hotfix tag: "v1.0.1"
    #|    checkout develop
    #|    cherry-pick id: "fix"
    #|    commit id: "cache"
    #|    checkout main
    #|    merge develop tag: "v1.1.0"
    #|    commit id: "release" type: REVERSE
  inspect(
    laid_out(@trees.parse_git_graph, source),
    content=(
      #|17 nodes, 16 links, 0 subgraphs
    ),
  )
}
