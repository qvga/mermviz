///|
test "groups are nested frames and the icon selects the service shape" {
  let source =
    #|architecture-beta
    #|    group api(cloud)[API]
    #|    group inner[Inner zone] in api
    #|    service db(database)[Database] in inner
    #|    service disk1(disk)[Storage] in api
    #|    service server(server)[Server] in api
    #|    service net(internet)[Internet]
    #|    service edge(cloud)
    #|    service fn(logos:aws-lambda)[Sign in handler]
    #|    service plain
    #|    junction center in api
  inspect(
    summary(@trees.parse_architecture, source),
    content=(
      #|architecture LeftRight ""
      #|node db Cylinder "Database" in 1 auto
      #|node disk1 Cylinder "Storage" in 0 auto
      #|node server Rect "Server" in 0 auto
      #|node net Stadium "Internet" in -1 auto
      #|node edge Stadium "edge" in -1 auto
      #|node fn Rounded "Sign in handler" in -1 auto
      #|node plain Rounded "plain" in -1 auto
      #|node center Dot "" in 0 auto
      #|subgraph api "API" parent -1
      #|subgraph inner "Inner zone" parent 0
    ),
  )
}

///|
test "edge operators select the arrowheads and the label" {
  let source =
    #|architecture-beta
    #|    service a[A]
    #|    service b[B]
    #|    a:R -- L:b
    #|    a:R --> L:b
    #|    a:R <-- L:b
    #|    a:R <--> L:b
    #|    a:R -[calls]- L:b
    #|    a{group}:R --> L:b{group}
    #|    a --> b
  inspect(
    summary(@trees.parse_architecture, source),
    content=(
      #|architecture LeftRight ""
      #|node a Rounded "A" in -1 auto
      #|node b Rounded "B" in -1 auto
      #|edge 0->1 Solid NoEnd/NoEnd ""
      #|edge 0->1 Solid NoEnd/Arrow ""
      #|edge 0->1 Solid Arrow/NoEnd ""
      #|edge 0->1 Solid Arrow/Arrow ""
      #|edge 0->1 Solid NoEnd/NoEnd "calls"
      #|edge 0->1 Solid NoEnd/Arrow ""
      #|edge 0->1 Solid NoEnd/Arrow ""
    ),
  )
}

///|
test "an edge written against the flow is stored reversed" {
  // `a:L --> R:b` puts b on the left of a, so the link runs from b to a
  // and keeps its arrowhead at b.
  let source =
    #|architecture-beta
    #|    service a[A]
    #|    service b[B]
    #|    service c[C]
    #|    a:L --> R:b
    #|    b:R -- L:c
    #|    c:L <-- R:a
  inspect(
    summary(@trees.parse_architecture, source),
    content=(
      #|architecture LeftRight ""
      #|node a Rounded "A" in -1 auto
      #|node b Rounded "B" in -1 auto
      #|node c Rounded "C" in -1 auto
      #|edge 1->0 Solid Arrow/NoEnd ""
      #|edge 1->2 Solid NoEnd/NoEnd ""
      #|edge 0->2 Solid NoEnd/Arrow ""
    ),
  )
}

///|
test "edges on the sides T and B make the diagram flow top down" {
  let source =
    #|architecture-beta
    #|    title Stack
    #|    service ui[UI]
    #|    service api[API]
    #|    service db(database)[DB]
    #|    ui:B --> T:api
    #|    api:B --> T:db
    #|    db:T <-- B:ui
    #|    align is unknown and skipped
  inspect(
    summary(@trees.parse_architecture, source),
    content=(
      #|architecture TopDown "Stack"
      #|node ui Rounded "UI" in -1 auto
      #|node api Rounded "API" in -1 auto
      #|node db Cylinder "DB" in -1 auto
      #|edge 0->1 Solid NoEnd/Arrow ""
      #|edge 1->2 Solid NoEnd/Arrow ""
      #|edge 0->2 Solid NoEnd/Arrow ""
    ),
  )
}

///|
test "invalid architecture statements are rejected" {
  inspect(
    summary(
      @trees.parse_architecture, "architecture-beta\n  service db(database)[DB] in nowhere",
    ),
    content=(
      #|error: Line 2: Unknown group `nowhere`. Define it with `group nowhere[Title]` on an earlier line.
    ),
  )
  inspect(
    summary(
      @trees.parse_architecture, "architecture-beta\n  service a[A]\n  a:R --> L:ghost",
    ),
    content=(
      #|error: Line 3: Unknown service or junction `ghost`. Define it with `service ghost[Title]`.
    ),
  )
  inspect(
    summary(
      @trees.parse_architecture, "architecture-beta\n  service a[A]\n  service b[B]\n  a:X --> L:b",
    ),
    content=(
      #|error: Line 4: Expected a side `L`, `R`, `T` or `B`, but found `X`.
    ),
  )
  inspect(
    summary(
      @trees.parse_architecture, "architecture-beta\n  service a[A]\n  a:R -->",
    ),
    content=(
      #|error: Line 3: Expected a service id on both sides of the edge.
    ),
  )
  inspect(
    summary(
      @trees.parse_architecture, "architecture-beta\n  service (database)[DB]",
    ),
    content=(
      #|error: Line 2: Expected an id, for example `service db(database)[Database]`.
    ),
  )
  inspect(
    summary(@trees.parse_architecture, "architecture-beta\n  service db[DB"),
    content=(
      #|error: Line 2: Unclosed `[` in the title of `db`.
    ),
  )
}

///|
test "the sample architecture diagram parses and lays out without a crash" {
  // Same text as `samples/architecture.mmd`.
  let source =
    #|architecture-beta
    #|    title Web shop
    #|    group edge(cloud)[Edge]
    #|    group app(cloud)[Application]
    #|    group data(database)[Data] in app
    #|
    #|    service cdn(internet)[CDN] in edge
    #|    service lb(server)[Load balancer] in edge
    #|    service web(server)[Web server] in app
    #|    service api(server)[API] in app
    #|    service queue(logos:rabbitmq)[Queue] in app
    #|    service db(database)[Orders DB] in data
    #|    service files(disk)[File storage] in data
    #|    junction fan in app
    #|
    #|    cdn:R --> L:lb
    #|    lb:R --> L:web
    #|    web:R --> L:api
    #|    api:R -- L:fan
    #|    fan:T --> B:queue
    #|    fan:R --> L:db
    #|    api:B --> T:files
    #|    queue:R --> L:db
  inspect(
    laid_out(@trees.parse_architecture, source),
    content=(
      #|8 nodes, 8 links, 3 subgraphs
    ),
  )
}
