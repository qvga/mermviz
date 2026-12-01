///|
fn c4(source : String) -> String {
  summary(@uml.parse_c4, source)
}

///|
test "each element type gives a node with type line, title and description" {
  let source =
    #|C4Context
    #|  title System Context
    #|  Person(customer, "Customer", "A customer of the bank, with personal bank accounts.")
    #|  Person_Ext(guest, "Guest")
    #|  System(bank, "Internet Banking", "Shows accounts")
    #|  SystemDb_Ext(mainframe, "Mainframe", "Stores all of the core banking information")
    #|  SystemQueue(events, "Event queue")
    #|  Container(spa, "Single-Page App", "JavaScript, Angular", "Provides the banking functionality")
    #|  ContainerDb(db, "Database", "SQL Database")
    #|  Component(sign, "Sign In Controller", "MVC Rest Controller", "Allows users to sign in")
    #|  Deployment_Node(host, "Host", "Ubuntu 16.04 LTS")
    #|  System(plain, "Named arguments are dropped", $tags="v1", $link="https://example.com")
  inspect(
    c4(source),
    content=(
      #|c4 TopDown "System Context"
      #|node customer Rounded "<<person>>\nCustomer\nA customer of the bank, with\npersonal bank accounts." in -1
      #|node guest Rounded "<<external person>>\nGuest" in -1 tone 1
      #|node bank Rect "<<system>>\nInternet Banking\nShows accounts" in -1
      #|node mainframe Cylinder "<<external system>>\nMainframe\nStores all of the core banking\ninformation" in -1 tone 1
      #|node events Stadium "<<system>>\nEvent queue" in -1
      #|node spa Rect "<<container>>\nSingle-Page App\n[JavaScript, Angular]\nProvides the banking\nfunctionality" in -1
      #|node db Cylinder "<<container>>\nDatabase\n[SQL Database]" in -1
      #|node sign Rect "<<component>>\nSign In Controller\n[MVC Rest Controller]\nAllows users to sign in" in -1
      #|node host Rect "<<node>>\nHost\n[Ubuntu 16.04 LTS]" in -1
      #|node plain Rect "<<system>>\nNamed arguments are dropped" in -1
    ),
  )
}

///|
test "boundaries and deployment nodes with a body become nested subgraphs" {
  let source =
    #|C4Deployment
    #|  Enterprise_Boundary(b0, "Bank") {
    #|    System_Boundary(b1, "Banking system") {
    #|      System(a, "A")
    #|    }
    #|    Boundary(b2, "Other", "team")
    #|    {
    #|      System(b, "B")
    #|    }
    #|  }
    #|  Deployment_Node(dc, "Data center", "On premises"){
    #|    Node_L(rack, "Rack") {
    #|      Container(api, "API", "Java")
    #|    }
    #|  }
    #|  Container_Boundary(c1, "Empty container boundary") {
    #|  }
  inspect(
    c4(source),
    content=(
      #|c4 TopDown ""
      #|node a Rect "<<system>>\nA" in 1
      #|node b Rect "<<system>>\nB" in 2
      #|node api Rect "<<container>>\nAPI\n[Java]" in 4
      #|subgraph 0 b0 "Bank [Enterprise]" parent -1
      #|subgraph 1 b1 "Banking system [System]" parent 0
      #|subgraph 2 b2 "Other [team]" parent 0
      #|subgraph 3 dc "Data center [On premises]" parent -1
      #|subgraph 4 rack "Rack" parent 3
      #|subgraph 5 c1 "Empty container boundary [Container]" parent -1
    ),
  )
}

///|
test "relations become labeled links with the technology in brackets" {
  let source =
    #|C4Dynamic
    #|  System(a, "A")
    #|  System(b, "B")
    #|  System_Boundary(group, "Group") {
    #|    System(c, "C")
    #|  }
    #|  Rel(a, b, "Uses", "HTTPS")
    #|  BiRel(a, b, "Syncs")
    #|  Rel_D(a, b, "Sends a rather long label that needs more than one line")
    #|  Rel_Back(b, a)
    #|  RelIndex(1, a, b, "First step", "JSON")
    #|  Rel(a, group, "Attaches to the first element of a boundary")
    #|  Rel(a, later, "Names an element that is not declared")
  inspect(
    c4(source),
    content=(
      #|c4 TopDown ""
      #|node a Rect "<<system>>\nA" in -1
      #|node b Rect "<<system>>\nB" in -1
      #|node c Rect "<<system>>\nC" in 0
      #|node later Rect "later" in -1
      #|edge a -> b Solid NoEnd/Arrow "Uses\n[HTTPS]"
      #|edge a -> b Solid Arrow/Arrow "Syncs"
      #|edge a -> b Solid NoEnd/Arrow "Sends a rather long label that\nneeds more than one line"
      #|edge b -> a Solid NoEnd/Arrow ""
      #|edge a -> b Solid NoEnd/Arrow "1: First step\n[JSON]"
      #|edge a -> c Solid NoEnd/Arrow "Attaches to the first element\nof a boundary"
      #|edge a -> later Solid NoEnd/Arrow "Names an element that is not\ndeclared"
      #|subgraph 0 group "Group [System]" parent -1
    ),
  )
}

///|
test "styling and layout statements are skipped" {
  let source =
    #|C4Context
    #|  System(a, "A")
    #|  System(b, "B")
    #|  Rel(a, b, "Uses")
    #|  UpdateElementStyle(a, $fontColor="red", $bgColor="grey")
    #|  UpdateRelStyle(a, b, $textColor="blue", $offsetX="5")
    #|  UpdateLayoutConfig($c4ShapeInRow="3", $c4BoundaryInRow="1")
    #|  AddElementTag("v1", $bgColor="green")
    #|  SHOW_LEGEND()
  inspect(
    c4(source),
    content=(
      #|c4 TopDown ""
      #|node a Rect "<<system>>\nA" in -1
      #|node b Rect "<<system>>\nB" in -1
      #|edge a -> b Solid NoEnd/Arrow "Uses"
    ),
  )
}

///|
test "invalid c4 input reports the line and the reason" {
  inspect(
    c4("C4Context\n  this is no statement"),
    content=(
      #|error: Line 2: Expected a C4 statement such as `Person(alias, "Label")` but found `this is no statement`.
    ),
  )
  inspect(
    c4("C4Context\n  Person(a, \"A\""),
    content=(
      #|error: Line 2: Missing `)` at the end of the statement.
    ),
  )
  inspect(
    c4("C4Context\n  Person(a, \"A\") extra"),
    content=(
      #|error: Line 2: Unexpected text `extra` after `)`.
    ),
  )
  inspect(
    c4("C4Context\n  Person()"),
    content=(
      #|error: Line 2: `Person` needs an alias as its first argument.
    ),
  )
  inspect(
    c4("C4Context\n  Rel(a)"),
    content=(
      #|error: Line 2: `Rel` needs two element aliases, for example `Rel(from, to, "Label")`.
    ),
  )
  inspect(
    c4("C4Context\n  }"),
    content=(
      #|error: Line 2: `}` without a matching boundary.
    ),
  )
  inspect(
    c4("C4Context\n  Boundary(b, \"B\") {\n  System(a, \"A\")"),
    content=(
      #|error: Line 3: Missing `}` to close a boundary.
    ),
  )
}

///|
test "the c4 sample parses and lays out" {
  let source =
    #|C4Container
    #|    title Container diagram for the online bookshop
    #|
    #|    Person(reader, "Reader", "Buys and reads books")
    #|    System_Ext(payments, "Payment provider", "Processes card payments")
    #|    System_Ext(mail, "Mail service", "Delivers order mails")
    #|
    #|    System_Boundary(shop, "Online bookshop") {
    #|        Container(web, "Web app", "TypeScript, Vue", "Shows the catalog and the cart")
    #|        Container(api, "Shop API", "PHP, Laravel", "Handles orders and accounts")
    #|        ContainerDb(db, "Database", "MariaDB", "Stores books, orders and accounts")
    #|        ContainerQueue(queue, "Order queue", "RabbitMQ", "Buffers order events")
    #|        Container(worker, "Order worker", "PHP", "Sends mails and updates stock")
    #|    }
    #|
    #|    Rel(reader, web, "Browses and orders", "HTTPS")
    #|    Rel(web, api, "Calls", "JSON/HTTPS")
    #|    Rel(api, db, "Reads and writes", "SQL")
    #|    Rel(api, queue, "Publishes order events")
    #|    Rel(queue, worker, "Delivers events")
    #|    Rel(api, payments, "Requests payment", "HTTPS")
    #|    Rel(worker, mail, "Sends mails", "SMTP")
    #|    BiRel(worker, db, "Updates stock")
    #|
    #|    UpdateRelStyle(reader, web, $offsetY="-40")
    #|    UpdateLayoutConfig($c4ShapeInRow="3", $c4BoundaryInRow="1")
  inspect(
    c4(source),
    content=(
      #|c4 TopDown "Container diagram for the online bookshop"
      #|node reader Rounded "<<person>>\nReader\nBuys and reads books" in -1
      #|node payments Rect "<<external system>>\nPayment provider\nProcesses card payments" in -1 tone 1
      #|node mail Rect "<<external system>>\nMail service\nDelivers order mails" in -1 tone 1
      #|node web Rect "<<container>>\nWeb app\n[TypeScript, Vue]\nShows the catalog and the cart" in 0
      #|node api Rect "<<container>>\nShop API\n[PHP, Laravel]\nHandles orders and accounts" in 0
      #|node db Cylinder "<<container>>\nDatabase\n[MariaDB]\nStores books, orders and\naccounts" in 0
      #|node queue Stadium "<<container>>\nOrder queue\n[RabbitMQ]\nBuffers order events" in 0
      #|node worker Rect "<<container>>\nOrder worker\n[PHP]\nSends mails and updates stock" in 0
      #|edge reader -> web Solid NoEnd/Arrow "Browses and orders\n[HTTPS]"
      #|edge web -> api Solid NoEnd/Arrow "Calls\n[JSON/HTTPS]"
      #|edge api -> db Solid NoEnd/Arrow "Reads and writes\n[SQL]"
      #|edge api -> queue Solid NoEnd/Arrow "Publishes order events"
      #|edge queue -> worker Solid NoEnd/Arrow "Delivers events"
      #|edge api -> payments Solid NoEnd/Arrow "Requests payment\n[HTTPS]"
      #|edge worker -> mail Solid NoEnd/Arrow "Sends mails\n[SMTP]"
      #|edge worker -> db Solid Arrow/Arrow "Updates stock"
      #|subgraph 0 shop "Online bookshop [System]" parent -1
    ),
  )
  inspect(
    layout_summary(@uml.parse_c4, source),
    content=(
      #|694 x 1360, 8 nodes, 1 frames
    ),
  )
}
