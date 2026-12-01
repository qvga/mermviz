///|
fn er(source : String) -> String {
  summary(@uml.parse_er, source)
}

///|
test "an entity box lists its attributes with keys and comments" {
  let source =
    #|erDiagram
    #|  CAR {
    #|    string registrationNumber PK
    #|    string make
    #|    string[] parts
    #|    varchar(17) vin UK "vehicle identification number"
    #|    int ownerId PK, FK "the owner"
    #|  }
    #|  LONELY
    #|  EMPTY { }
    #|  INLINE { int id }
  inspect(
    er(source),
    content=(
      #|er TopDown ""
      #|node CAR Rect "CAR\n---\nstring registrationNumber PK\nstring make\nstring[] parts\nvarchar(17) vin UK — vehicle identification number\nint ownerId PK,FK — the owner" in -1
      #|node LONELY Rect "LONELY" in -1
      #|node EMPTY Rect "EMPTY" in -1
      #|node INLINE Rect "INLINE\n---\nint id" in -1
    ),
  )
}

///|
test "each cardinality marker is shown in readable form in the link label" {
  let source =
    #|erDiagram
    #|  A ||--|| B : one
    #|  A |o--o| B : zero_or_one
    #|  A }o--o{ B : zero_or_more
    #|  A }|--|{ B : one_or_more
    #|  A ||..o{ B : "not identifying"
    #|  A ||--o{ B
  inspect(
    er(source),
    content=(
      #|er TopDown ""
      #|node A Rect "A" in -1
      #|node B Rect "B" in -1
      #|edge A -> B Solid NoEnd/NoEnd "one (1 : 1)"
      #|edge A -> B Solid NoEnd/NoEnd "zero_or_one (0..1 : 0..1)"
      #|edge A -> B Solid NoEnd/NoEnd "zero_or_more (0..n : 0..n)"
      #|edge A -> B Solid NoEnd/NoEnd "one_or_more (1..n : 1..n)"
      #|edge A -> B Dotted NoEnd/NoEnd "not identifying (1 : 0..n)"
      #|edge A -> B Solid NoEnd/NoEnd "(1 : 0..n)"
    ),
  )
}

///|
test "word forms of cardinality and line are accepted" {
  let source =
    #|erDiagram
    #|  CAR 1 to zero or more NAMED-DRIVER : allows
    #|  PERSON many(0) optionally to 0+ NAMED-DRIVER : is
    #|  PERSON only one to one or many CAR : owns
  inspect(
    er(source),
    content=(
      #|er TopDown ""
      #|node CAR Rect "CAR" in -1
      #|node NAMED-DRIVER Rect "NAMED-DRIVER" in -1
      #|node PERSON Rect "PERSON" in -1
      #|edge CAR -> NAMED-DRIVER Solid NoEnd/NoEnd "allows (1 : 0..n)"
      #|edge PERSON -> NAMED-DRIVER Dotted NoEnd/NoEnd "is (0..n : 0..n)"
      #|edge PERSON -> CAR Solid NoEnd/NoEnd "owns (1 : 1..n)"
    ),
  )
}

///|
test "entity labels, quoted names, direction and styling statements" {
  let source =
    #|erDiagram
    #|  direction LR
    #|  p[Person] {
    #|    string firstName
    #|  }
    #|  a["Customer Account"] {
    #|    string email
    #|  }
    #|  p ||--o| a : has
    #|  "Delivery Address" }o--|| p:::important : "belongs to"
    #|  classDef important fill:#f00
    #|  style p fill:#0f0
  inspect(
    er(source),
    content=(
      #|er LeftRight ""
      #|node p Rect "Person\n---\nstring firstName" in -1
      #|node a Rect "Customer Account\n---\nstring email" in -1
      #|node Delivery Address Rect "Delivery Address" in -1
      #|edge p -> a Solid NoEnd/NoEnd "has (1 : 0..1)"
      #|edge Delivery Address -> p Solid NoEnd/NoEnd "belongs to (0..n : 1)"
    ),
  )
}

///|
test "invalid er input reports the line and the reason" {
  inspect(
    er("erDiagram\n  A B"),
    content=(
      #|error: Line 2: Expected an entity or a relationship such as `CUSTOMER ||--o{ ORDER : places` but found `A B`.
    ),
  )
  inspect(
    er("erDiagram\n  A ||--?? B : x"),
    content=(
      #|error: Line 2: Unknown relationship `||--??`. Use two cardinality markers around `--` or `..`, for example `||--o{`.
    ),
  )
  inspect(
    er("erDiagram\n  A relates B : x"),
    content=(
      #|error: Line 2: Unknown relationship `relates`. Use two cardinality markers around `--` or `..`, for example `||--o{`.
    ),
  )
  inspect(
    er("erDiagram\n  A {\n  onlytype\n  }"),
    content=(
      #|error: Line 3: Expected an attribute such as `string name PK` but found `onlytype`.
    ),
  )
  inspect(
    er("erDiagram\n  A {\n  int id"),
    content=(
      #|error: Line 3: Missing `}` to close entity `A`.
    ),
  )
  inspect(
    er("erDiagram\n  direction X"),
    content=(
      #|error: Line 2: Unknown direction `X`. Use TB, BT, LR or RL.
    ),
  )
}

///|
test "the er sample parses and lays out" {
  let source =
    #|erDiagram
    #|    CUSTOMER ||--o{ ORDER : places
    #|    CUSTOMER }|..|{ ADDRESS : "ships to"
    #|    ORDER ||--|{ ORDER_LINE : contains
    #|    PRODUCT ||--o{ ORDER_LINE : "is ordered in"
    #|    CATEGORY ||--o{ PRODUCT : groups
    #|    ORDER |o--|| INVOICE : "is billed by"
    #|    CUSTOMER {
    #|        int id PK
    #|        string name
    #|        string email UK "login name"
    #|    }
    #|    ORDER {
    #|        int id PK
    #|        int customer_id FK
    #|        date placed_on
    #|        string status
    #|    }
    #|    ORDER_LINE {
    #|        int order_id PK, FK
    #|        int product_id PK, FK
    #|        int quantity
    #|    }
    #|    PRODUCT {
    #|        int id PK
    #|        int category_id FK
    #|        string title
    #|        decimal price
    #|    }
  inspect(
    er(source),
    content=(
      #|er TopDown ""
      #|node CUSTOMER Rect "CUSTOMER\n---\nint id PK\nstring name\nstring email UK — login name" in -1
      #|node ORDER Rect "ORDER\n---\nint id PK\nint customer_id FK\ndate placed_on\nstring status" in -1
      #|node ADDRESS Rect "ADDRESS" in -1
      #|node ORDER_LINE Rect "ORDER_LINE\n---\nint order_id PK,FK\nint product_id PK,FK\nint quantity" in -1
      #|node PRODUCT Rect "PRODUCT\n---\nint id PK\nint category_id FK\nstring title\ndecimal price" in -1
      #|node CATEGORY Rect "CATEGORY" in -1
      #|node INVOICE Rect "INVOICE" in -1
      #|edge CUSTOMER -> ORDER Solid NoEnd/NoEnd "places (1 : 0..n)"
      #|edge CUSTOMER -> ADDRESS Dotted NoEnd/NoEnd "ships to (1..n : 1..n)"
      #|edge ORDER -> ORDER_LINE Solid NoEnd/NoEnd "contains (1 : 1..n)"
      #|edge PRODUCT -> ORDER_LINE Solid NoEnd/NoEnd "is ordered in (1 : 0..n)"
      #|edge CATEGORY -> PRODUCT Solid NoEnd/NoEnd "groups (1 : 0..n)"
      #|edge ORDER -> INVOICE Solid NoEnd/NoEnd "is billed by (0..1 : 1)"
    ),
  )
  inspect(
    layout_summary(@uml.parse_er, source),
    content=(
      #|779 x 642, 7 nodes, 0 frames
    ),
  )
}
