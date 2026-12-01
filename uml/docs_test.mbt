// Examples in the style of the official Mermaid documentation. Each test
// only checks that the source parses and how many nodes, links and
// subgraphs it gives.

///|
test "sequence examples from the documentation parse" {
  let created =
    #|sequenceDiagram
    #|    participant Alice@{ "type" : "boundary" }
    #|    Alice->>Bob: Hello Bob, how are you ?
    #|    Bob->>Alice: Fine, thank you. And you?
    #|    create participant Carl
    #|    Alice->>Carl: Hi Carl!
    #|    create actor D as Donald
    #|    Carl->>D: Hi!
    #|    destroy Carl
    #|    Alice-xCarl: We are too many
    #|    destroy Bob
    #|    Bob->>Alice: I agree
  inspect(
    counts(@uml.parse_sequence, created),
    content=(
      #|20 nodes, 10 links, 0 subgraphs
    ),
  )
  let highlighted =
    #|sequenceDiagram
    #|    participant Alice
    #|    participant John
    #|
    #|    rect rgb(191, 223, 255)
    #|    note right of Alice: Alice calls John.
    #|    Alice->>+John: Hello John, how are you?
    #|    rect rgb(200, 150, 255)
    #|    Alice->>+John: John, can you hear me?
    #|    John-->>-Alice: Hi Alice, I can hear you!
    #|    end
    #|    John-->>-Alice: I feel great!
    #|    end
    #|    Alice ->>+ John: Did you want to go to the game tonight?
    #|    John -->>- Alice: Yeah! See you there.
  inspect(
    counts(@uml.parse_sequence, highlighted),
    content=(
      #|17 nodes, 8 links, 2 subgraphs
    ),
  )
  let critical =
    #|sequenceDiagram
    #|    critical Establish a connection to the DB
    #|        Service-->DB: connect
    #|    option Network timeout
    #|        Service-->Service: Log error
    #|    option Credentials rejected
    #|        Service-->Service: Log different error
    #|    end
    #|    Note over Service,DB: A typical interaction<br/>But now in two lines
    #|    Service->>DB: I #9829; you!
  inspect(
    counts(@uml.parse_sequence, critical),
    content=(
      #|11 nodes, 4 links, 3 subgraphs
    ),
  )
}

///|
test "state examples from the documentation parse" {
  let styled =
    #|stateDiagram
    #|   direction TB
    #|
    #|   accTitle: This is the accessible title
    #|   accDescr: This is an accessible description
    #|
    #|   classDef notMoving fill:white
    #|   classDef badBadEvent fill:#f00,color:white,font-weight:bold,stroke-width:2px,stroke:yellow
    #|
    #|   [*]--> Still
    #|   Still --> [*]
    #|   Still --> Moving
    #|   Moving --> Still
    #|   Moving --> Crash:::badBadEvent
    #|   Crash --> [*]
    #|
    #|   class Still notMoving
    #|   class Moving, Crash movement
  inspect(
    counts(@uml.parse_state, styled),
    content=(
      #|5 nodes, 6 links, 0 subgraphs
    ),
  )
  let nested =
    #|stateDiagram-v2
    #|    [*] --> First
    #|    First --> Second
    #|    First --> Third
    #|
    #|    state First {
    #|        [*] --> fir
    #|        fir --> [*]
    #|    }
    #|    state Second {
    #|        [*] --> sec
    #|        sec --> [*]
    #|    }
    #|    state Third {
    #|        [*] --> thi
    #|        thi --> [*]
    #|    }
  inspect(
    counts(@uml.parse_state, nested),
    content=(
      #|10 nodes, 9 links, 3 subgraphs
    ),
  )
  let concurrent =
    #|stateDiagram-v2
    #|    [*] --> Active
    #|
    #|    state Active {
    #|        [*] --> NumLockOff
    #|        NumLockOff --> NumLockOn : EvNumLockPressed
    #|        NumLockOn --> NumLockOff : EvNumLockPressed
    #|        --
    #|        [*] --> CapsLockOff
    #|        CapsLockOff --> CapsLockOn : EvCapsLockPressed
    #|        CapsLockOn --> CapsLockOff : EvCapsLockPressed
    #|    }
    #|    yswsii: Your state with spaces in it
    #|    Active --> yswsii
  inspect(
    counts(@uml.parse_state, concurrent),
    content=(
      #|7 nodes, 8 links, 1 subgraphs
    ),
  )
}

///|
test "class examples from the documentation parse" {
  let animals =
    #|classDiagram
    #|    note "From Duck till Zebra"
    #|    Animal <|-- Duck
    #|    note for Duck "can fly\ncan swim\ncan dive\ncan help in debugging"
    #|    Animal <|-- Fish
    #|    Animal <|-- Zebra
    #|    Animal : +int age
    #|    Animal : +String gender
    #|    Animal: +isMammal()
    #|    Animal: +mate()
    #|    class Duck{
    #|        +String beakColor
    #|        +swim()
    #|        +quack()
    #|    }
    #|    class Fish{
    #|        -int sizeInFeet
    #|        -canEat()
    #|    }
    #|    class Zebra{
    #|        +bool is_wild
    #|        +run()
    #|    }
  inspect(
    counts(@uml.parse_class, animals),
    content=(
      #|6 nodes, 4 links, 0 subgraphs
    ),
  )
  let relations =
    #|classDiagram
    #|classA --|> classB : Inheritance
    #|classC --* classD : Composition
    #|classE --o classF : Aggregation
    #|classG --> classH : Association
    #|classI -- classJ : Link(Solid)
    #|classK ..> classL : Dependency
    #|classM ..|> classN : Realization
    #|classO .. classP : Link(Dashed)
    #|Animal <|--|> Zebra
    #|bar ()-- foo
    #|Class01 --() bar
  inspect(
    counts(@uml.parse_class, relations),
    content=(
      #|21 nodes, 11 links, 0 subgraphs
    ),
  )
  let labels =
    #|classDiagram
    #|    class Animal["Animal with a label"]
    #|    class `Car Class`
    #|    Animal --> `Car Class`
    #|    class Shape:::styled {
    #|        <<interface>>
    #|        noOfVertices
    #|        draw()
    #|    }
    #|    Square : +getDistanceMatrix() List~List~int~~
    #|    <<Interface>> Class01
    #|    Class07 : Object[] elementData
    #|    click Shape href "https://www.github.com" "This is a tooltip for a link"
    #|    callback Shape "callbackFunction" "This is a tooltip for a callback"
    #|    style Animal fill:#f9f,stroke:#333,stroke-width:4px
  inspect(
    counts(@uml.parse_class, labels),
    content=(
      #|6 nodes, 1 links, 0 subgraphs
    ),
  )
}

///|
test "er examples from the documentation parse" {
  let orders =
    #|erDiagram
    #|    CUSTOMER ||--o{ ORDER : places
    #|    CUSTOMER {
    #|        string name
    #|        string custNumber
    #|        string sector
    #|    }
    #|    ORDER ||--|{ LINE-ITEM : contains
    #|    ORDER {
    #|        int orderNumber
    #|        string deliveryAddress
    #|    }
    #|    LINE-ITEM {
    #|        string productCode
    #|        int quantity
    #|        float pricePerUnit
    #|    }
    #|    CUSTOMER }|..|{ DELIVERY-ADDRESS : uses
  inspect(
    counts(@uml.parse_er, orders),
    content=(
      #|4 nodes, 3 links, 0 subgraphs
    ),
  )
  let cars =
    #|erDiagram
    #|    CAR ||--o{ NAMED-DRIVER : allows
    #|    CAR {
    #|        string registrationNumber PK
    #|        string make
    #|        string model
    #|        string[] parts
    #|    }
    #|    PERSON ||--o{ NAMED-DRIVER : is
    #|    PERSON {
    #|        string driversLicense PK "The license #"
    #|        string(99) firstName "Only 99 characters are allowed"
    #|        string lastName
    #|        string phone UK
    #|        int age
    #|    }
    #|    NAMED-DRIVER {
    #|        string carRegistrationNumber PK, FK
    #|        string driverLicence PK, FK
    #|    }
    #|    MANUFACTURER only one to zero or more CAR : makes
  inspect(
    counts(@uml.parse_er, cars),
    content=(
      #|4 nodes, 3 links, 0 subgraphs
    ),
  )
}

///|
test "requirement examples from the documentation parse" {
  let source =
    #|requirementDiagram
    #|
    #|    requirement test_req {
    #|    id: 1
    #|    text: the test text.
    #|    risk: high
    #|    verifymethod: test
    #|    }
    #|
    #|    functionalRequirement test_req2 {
    #|    id: 1.1
    #|    text: the second test text.
    #|    risk: low
    #|    verifymethod: inspection
    #|    }
    #|
    #|    element test_entity {
    #|    type: simulation
    #|    }
    #|
    #|    element test_entity2 {
    #|    type: word doc
    #|    docRef: reqs/test_entity
    #|    }
    #|
    #|    test_entity - satisfies -> test_req2
    #|    test_req - traces -> test_req2
    #|    test_req - contains -> test_req3
    #|    test_entity2 - verifies -> test_req
    #|    test_req <- copies - test_entity2
    #|    test_req:::important
    #|    class test_entity2 important
  inspect(
    counts(@uml.parse_requirement, source),
    content=(
      #|5 nodes, 5 links, 0 subgraphs
    ),
  )
}

///|
test "c4 examples from the documentation parse" {
  let context =
    #|C4Context
    #|  title System Context diagram for Internet Banking System
    #|  Enterprise_Boundary(b0, "BankBoundary0") {
    #|    Person(customerA, "Banking Customer A", "A customer of the bank, with personal bank accounts.")
    #|    Person(customerB, "Banking Customer B")
    #|    Person_Ext(customerC, "Banking Customer C", "desc")
    #|    System(SystemAA, "Internet Banking System", "Allows customers to view information about their bank accounts, and make payments.")
    #|
    #|    Enterprise_Boundary(b1, "BankBoundary") {
    #|      SystemDb_Ext(SystemE, "Mainframe Banking System", "Stores all of the core banking information about customers, accounts, transactions, etc.")
    #|      System_Boundary(b2, "BankBoundary2") {
    #|        System(SystemA, "Banking System A")
    #|        System(SystemB, "Banking System B", "A system of the bank, with personal bank accounts. next line.")
    #|      }
    #|      System_Ext(SystemC, "E-mail system", "The internal Microsoft Exchange e-mail system.")
    #|      SystemDb(SystemD, "Banking System D Database", "A system of the bank, with personal bank accounts.")
    #|      Boundary(b3, "BankBoundary3", "boundary") {
    #|        SystemQueue(SystemF, "Banking System F Queue", "A system of the bank.")
    #|        SystemQueue_Ext(SystemG, "Banking System G Queue", "A system of the bank, with personal bank accounts.")
    #|      }
    #|    }
    #|  }
    #|  BiRel(customerA, SystemAA, "Uses")
    #|  BiRel(SystemAA, SystemE, "Uses")
    #|  Rel(SystemAA, SystemC, "Sends e-mails", "SMTP")
    #|  Rel(SystemC, customerA, "Sends e-mails to")
    #|  UpdateElementStyle(customerA, $fontColor="red", $bgColor="grey", $borderColor="red")
    #|  UpdateRelStyle(customerA, SystemAA, $textColor="blue", $lineColor="blue", $offsetX="5")
    #|  UpdateLayoutConfig($c4ShapeInRow="3", $c4BoundaryInRow="1")
  inspect(
    counts(@uml.parse_c4, context),
    content=(
      #|11 nodes, 4 links, 4 subgraphs
    ),
  )
  inspect(
    layout_summary(@uml.parse_c4, context),
    content=(
      #|2828 x 916, 11 nodes, 4 frames
    ),
  )
  let deployment =
    #|C4Deployment
    #|  title Deployment Diagram for Internet Banking System - Live
    #|  Deployment_Node(mob, "Customer's mobile device", "Apple IOS or Android"){
    #|    Container(mobile, "Mobile App", "Xamarin", "Provides a limited subset of the Internet Banking functionality to customers via their mobile device.")
    #|  }
    #|  Deployment_Node(plc, "Big Bank plc", "Big Bank plc data center"){
    #|    Deployment_Node(dn, "bigbank-api*** x8", "Ubuntu 16.04 LTS"){
    #|      Deployment_Node(apache, "Apache Tomcat", "Apache Tomcat 8.x"){
    #|        Container(api, "API Application", "Java and Spring MVC", "Provides Internet Banking functionality via a JSON/HTTPS API.")
    #|      }
    #|    }
    #|    Deployment_Node(bigbankdb01, "bigbank-db01", "Ubuntu 16.04 LTS"){
    #|      Deployment_Node(oracle, "Oracle - Primary", "Oracle 12c"){
    #|        ContainerDb(db, "Database", "Relational Database Schema", "Stores user registration information, hashed authentication credentials, access logs, etc.")
    #|      }
    #|    }
    #|  }
    #|  Rel(mobile, api, "Makes API calls to", "json/HTTPS")
    #|  Rel_U(api, mobile, "Delivers to the customer's device")
    #|  Rel_R(api, db, "Reads from and writes to", "JDBC")
  inspect(
    counts(@uml.parse_c4, deployment),
    content=(
      #|3 nodes, 3 links, 6 subgraphs
    ),
  )
}
