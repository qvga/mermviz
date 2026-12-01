///|
priv struct GitBranch {
  mut name : String
  /// Value of `order:`; branches without it keep the order of creation.
  order : Int32
  /// Node of the latest commit that the branch points at, or -1.
  mut head : Int32
}

///|
priv struct GitCommit {
  node : Int32
  branch : Int32
}

///|
priv struct GitGraph {
  diagram : @mermaid.Diagram
  branches : Array[GitBranch]
  /// Commits in the order they were made.
  commits : Array[GitCommit]
  /// Commits that have an `id:` given in the diagram.
  by_id : Map[String, Int32]
  /// Index of the checked-out branch.
  mut current : Int32
  /// True when a statement used the name of the first branch.
  mut main_named : Bool
}

///|
/// Words and `key: value` options of one statement.
priv struct GitArguments {
  words : Array[String]
  options : Map[String, String]
}

///|
/// Parse a `gitGraph`. The header selects the orientation: `gitGraph` or
/// `gitGraph LR:` (commits run left to right), `TB:` or `BT:`.
/// Statements: `commit`, `branch name`, `checkout name` / `switch name`,
/// `merge name` and `cherry-pick id: "x"`, with the options `id: "x"`,
/// `tag: "v1"`, `type: NORMAL|REVERSE|HIGHLIGHT`, `msg: "..."` and, for
/// branches, `order: 2`.
///
/// Every commit takes one grid line in commit order and every branch one
/// line across. Branches also differ in color and in 3D layer.
pub fn parse_git_graph(
  source : @mermaid.Source,
) -> @mermaid.Diagram raise @mermaid.ParseError {
  let graph = GitGraph::{
    diagram: @mermaid.Diagram("gitGraph"),
    branches: [{ name: "main", order: 0, head: -1, }],
    commits: [],
    by_id: Map([]),
    current: 0,
    main_named: false,
  }
  graph.diagram.title = source.title
  graph.diagram.direction = match
    trimmed(source.header.text.trim_end(chars=":")) {
    "TB" => TopDown
    "BT" => BottomUp
    _ => LeftRight
  }
  for line in statement_lines(source) {
    let (keyword, rest) = split_keyword(line.text)
    let arguments = git_arguments(rest, line)
    match keyword {
      "commit" =>
        graph.add_commit(
          arguments.options.get("id"),
          arguments.options,
          normal=Circle,
        )
        |> ignore
      "branch" => graph.add_branch(arguments, line)
      "checkout" | "switch" => graph.current = graph.checkout(arguments, line)
      "merge" => graph.merge(arguments, line)
      "cherry-pick" => graph.cherry_pick(arguments, line)
      _ => ()
    }
  }
  graph.place_commits()
  graph.diagram
}

///|
/// Read the text after a statement keyword: bare or quoted words, and
/// options written as `key: value` or `key: "quoted value"`.
fn git_arguments(
  text : String,
  line : @mermaid.Line,
) -> GitArguments raise @mermaid.ParseError {
  let chars = text.to_array()
  let arguments = GitArguments::{ words: [], options: Map([]), }
  let mut key : String? = None
  let mut i = 0
  while i < chars.length() {
    if chars[i] is (' ' | '\t') {
      i += 1
      continue
    }
    let value = if chars[i] == '"' {
      guard chars[i + 1:].search('"') is Some(length) else {
        line.error("Unclosed quote: add `\"` after the text.")
      }
      i += length + 2
      String::from_array(chars[i - length - 1:i - 1])
    } else {
      let start = i
      while i < chars.length() && !(chars[i] is (' ' | '\t' | ':' | '"')) {
        i += 1
      }
      let word = String::from_array(chars[start:i])
      if i < chars.length() && chars[i] == ':' {
        i += 1
        key = Some(word)
        continue
      }
      word
    }
    match key {
      Some(name) => {
        arguments.options[name] = value
        key = None
      }
      None => arguments.words.push(value)
    }
  }
  arguments
}

///|
/// Index of the branch named by the first word of `arguments`.
fn GitGraph::find_branch(
  self : GitGraph,
  arguments : GitArguments,
  line : @mermaid.Line,
) -> Int32 raise @mermaid.ParseError {
  guard arguments.words is [name, ..] else {
    line.error("Expected a branch name, for example `checkout develop`.")
  }
  match self.branches.search_by(branch => branch.name == name) {
    Some(index) => {
      self.main_named = self.main_named || index == 0
      index
    }
    None =>
      line.error(
        "Unknown branch `\{name}`. Create it with `branch \{name}` on an earlier line.",
      )
  }
}

///|
/// `checkout name` / `switch name`: select the branch for the next commits.
///
/// The diagram configuration can rename the first branch (`mainBranchName`),
/// and the parser does not see the configuration. For this reason the first
/// checkout of an unknown branch selects the first branch and gives it that
/// name, as long as no statement used the name `main`.
fn GitGraph::checkout(
  self : GitGraph,
  arguments : GitArguments,
  line : @mermaid.Line,
) -> Int32 raise @mermaid.ParseError {
  match arguments.words {
    [name, ..] if !self.main_named &&
      !self.branches.any(branch => branch.name == name) => {
      self.branches[0].name = name
      self.main_named = true
      0
    }
    _ => self.find_branch(arguments, line)
  }
}

///|
/// `branch name` / `branch name order: 2`: create a branch at the latest
/// commit of the current branch and check it out.
fn GitGraph::add_branch(
  self : GitGraph,
  arguments : GitArguments,
  line : @mermaid.Line,
) -> Unit raise @mermaid.ParseError {
  guard arguments.words is [name, ..] else {
    line.error("Expected a branch name, for example `branch develop`.")
  }
  if self.branches.any(branch => branch.name == name) {
    line.error("Branch `\{name}` exists already. Use `checkout \{name}`.")
  }
  let order = match arguments.options.get("order") {
    Some(text) =>
      match @mermaid.parse_int(text) {
        Some(n) => n
        None =>
          line.error("Expected a number after `order:`, but found `\{text}`.")
      }
    None => self.branches.length()
  }
  self.branches.push({ name, order, head: self.branches[self.current].head, })
  self.current = self.branches.length() - 1
}

///|
/// Add a commit to the current branch and link it to the commit before it.
/// `id` is shown in the commit; commits without an id show their number.
/// `type: HIGHLIGHT` and `type: REVERSE` select their own shape, every other
/// commit has the shape `normal`.
fn GitGraph::add_commit(
  self : GitGraph,
  id : String?,
  options : Map[String, String],
  normal~ : @mermaid.Shape,
) -> Int32 {
  let branch = self.branches[self.current]
  let number = self.commits.length() + 1
  let name = id.unwrap_or(number.to_string())
  let node = self.diagram.add_node(
    "commit\{number}",
    label=match options.get("tag") {
      Some(tag) => "\{name}\n[\{tag}]"
      None => name
    },
    shape=match options.get("type") {
      Some("HIGHLIGHT") => Rect
      Some("REVERSE") => Hexagon
      _ => normal
    },
    tone=self.current,
  )
  if branch.head >= 0 {
    self.diagram.add_edge(branch.head, node, end=NoEnd, tone=self.current)
  }
  branch.head = node
  self.commits.push({ node, branch: self.current, })
  if id is Some(id) {
    self.by_id[id] = node
  }
  node
}

///|
/// `merge name`: add a commit with two parents, the latest commits of the
/// current branch and of branch `name`.
fn GitGraph::merge(
  self : GitGraph,
  arguments : GitArguments,
  line : @mermaid.Line,
) -> Unit raise @mermaid.ParseError {
  let other = self.find_branch(arguments, line)
  let name = self.branches[other].name
  if other == self.current {
    line.error("Branch `\{name}` cannot be merged into itself.")
  }
  let merged = self.branches[other].head
  if merged < 0 {
    line.error("Branch `\{name}` has no commits to merge.")
  }
  let node = self.add_commit(
    arguments.options.get("id"),
    arguments.options,
    normal=DoubleCircle,
  )
  self.diagram.add_edge(merged, node, end=NoEnd, tone=other)
}

///|
/// `cherry-pick id: "x"`: add a copy of commit `x` to the current branch,
/// with a dotted link from the original commit.
fn GitGraph::cherry_pick(
  self : GitGraph,
  arguments : GitArguments,
  line : @mermaid.Line,
) -> Unit raise @mermaid.ParseError {
  guard arguments.options.get("id") is Some(id) else {
    line.error(
      "Expected the commit to copy, for example `cherry-pick id: \"A\"`.",
    )
  }
  guard self.by_id.get(id) is Some(original) else {
    line.error(
      "Unknown commit `\{id}`. Give the commit an id with `commit id: \"\{id}\"`.",
    )
  }
  let node = self.add_commit(
    Some("pick \{id}"),
    arguments.options,
    normal=Circle,
  )
  self.by_id.remove("pick \{id}")
  self.diagram.add_edge(original, node, line=Dotted, tone=self.current)
}

///|
/// Line across the commit axis for every branch: branches are sorted by
/// their order value.
fn GitGraph::branch_lines(self : GitGraph) -> Array[Int32] {
  let sorted = Array::makei(self.branches.length(), index => index)
  sorted.sort_by((a, b) => {
    let by_order = self.branches[a].order.compare(self.branches[b].order)
    if by_order != 0 {
      by_order
    } else {
      a.compare(b)
    }
  })
  let lines = Array::make(sorted.length(), 0)
  for position, branch in sorted {
    lines[branch] = position
  }
  lines
}

///|
/// Put every commit in its grid cell and add the branch names in front of
/// the first commit. `BT` counts the commits from the bottom.
fn GitGraph::place_commits(self : GitGraph) -> Unit {
  let lines = self.branch_lines()
  let horizontal = self.diagram.direction is LeftRight
  let count = self.commits.length()
  let upward = self.diagram.direction is BottomUp
  for step, commit in self.commits {
    self.diagram.nodes[commit.node].place = oriented_cell(
      horizontal,
      along=if upward { count - 1 - step } else { step + 1 },
      across=lines[commit.branch],
      layer=lines[commit.branch],
    )
  }
  for index, branch in self.branches {
    self.diagram.add_node(
      "branch-\{branch.name}",
      label=branch.name,
      shape=Text,
      tone=index,
      place=oriented_cell(
        horizontal,
        along=if upward { count } else { 0 },
        across=lines[index],
        layer=lines[index],
      ),
    )
    |> ignore
  }
}
