///|
fn class_diagram(source : String) -> String {
  summary(@uml.parse_class, source)
}

///|
test "a class box lists annotation, name, attributes and methods" {
  let source =
    #|classDiagram
    #|  class Animal {
    #|    <<abstract>>
    #|    +int age
    #|    +isMammal() bool
    #|    -String gender
    #|    +mate()
    #|  }
    #|  class Empty
    #|  class OnlyMethods {
    #|    +run()
    #|  }
    #|  Animal : +String name
    #|  Animal: +eat(food) void
    #|  <<interface>> Empty
    #|  class Service <<service>>
    #|  class Inline { +int id }
  inspect(
    class_diagram(source),
    content=(
      #|class TopDown ""
      #|node Animal Rect "<<abstract>>\nAnimal\n---\n+int age\n-String gender\n+String name\n---\n+isMammal() bool\n+mate()\n+eat(food) void" in -1
      #|node Empty Rect "<<interface>>\nEmpty" in -1
      #|node OnlyMethods Rect "OnlyMethods\n---\n+run()" in -1
      #|node Service Rect "<<service>>\nService" in -1
      #|node Inline Rect "Inline\n---\n+int id" in -1
    ),
  )
}

///|
test "generic types are shown with angle brackets" {
  let source =
    #|classDiagram
    #|  class Square~Shape~ {
    #|    int id
    #|    List~int~ position
    #|    ~int packagePrivate
    #|    setPoints(List~int~ points)
    #|    getPoints() List~int~
    #|    getMap() Map~String, List~int~~
    #|  }
    #|  Square~Shape~ --> Other["A label with spaces"]
  inspect(
    class_diagram(source),
    content=(
      #|class TopDown ""
      #|node Square Rect "Square<Shape>\n---\nint id\nList<int> position\n~int packagePrivate\n---\nsetPoints(List<int> points)\ngetPoints() List<int>\ngetMap() Map<String, List<int>>" in -1
      #|node Other Rect "A label with spaces" in -1
      #|edge Square -> Other Solid NoEnd/Arrow ""
    ),
  )
}

///|
test "each relation operator sets the line style and the end markers" {
  let source =
    #|classDiagram
    #|  A <|-- B
    #|  A *-- B
    #|  A o-- B
    #|  A --> B
    #|  A <-- B
    #|  A -- B
    #|  A ..> B
    #|  A <.. B
    #|  A <|.. B
    #|  A .. B
    #|  A <--> B
    #|  A ()-- B
  inspect(
    class_diagram(source),
    content=(
      #|class TopDown ""
      #|node A Rect "A" in -1
      #|node B Rect "B" in -1
      #|edge A -> B Solid Triangle/NoEnd ""
      #|edge A -> B Solid Diamond/NoEnd ""
      #|edge A -> B Solid DiamondOpen/NoEnd ""
      #|edge A -> B Solid NoEnd/Arrow ""
      #|edge A -> B Solid Arrow/NoEnd ""
      #|edge A -> B Solid NoEnd/NoEnd ""
      #|edge A -> B Dotted NoEnd/Arrow ""
      #|edge A -> B Dotted Arrow/NoEnd ""
      #|edge A -> B Dotted Triangle/NoEnd ""
      #|edge A -> B Dotted NoEnd/NoEnd ""
      #|edge A -> B Solid Arrow/Arrow ""
      #|edge A -> B Solid CircleEnd/NoEnd ""
    ),
  )
}

///|
test "a relation starts at the parent or owner when its marker is on the right" {
  let source =
    #|classDiagram
    #|  Dog --|> Animal
    #|  Wheel --* Car
    #|  Player --o Team
    #|  Circle ..|> Shape
    #|  Wheel "4" --* "1" Car : part of
  inspect(
    class_diagram(source),
    content=(
      #|class TopDown ""
      #|node Dog Rect "Dog" in -1
      #|node Animal Rect "Animal" in -1
      #|node Wheel Rect "Wheel" in -1
      #|node Car Rect "Car" in -1
      #|node Player Rect "Player" in -1
      #|node Team Rect "Team" in -1
      #|node Circle Rect "Circle" in -1
      #|node Shape Rect "Shape" in -1
      #|edge Animal -> Dog Solid Triangle/NoEnd ""
      #|edge Car -> Wheel Solid Diamond/NoEnd ""
      #|edge Team -> Player Solid DiamondOpen/NoEnd ""
      #|edge Shape -> Circle Dotted Triangle/NoEnd ""
      #|edge Car -> Wheel Solid Diamond/NoEnd "part of (1 → 4)"
    ),
  )
}

///|
test "cardinalities are added to the relation label" {
  let source =
    #|classDiagram
    #|  Customer "1" --> "*" Ticket
    #|  Student "1" --> "1..*" Course : attends
    #|  Galaxy --> "many" Star : contains
    #|  order "1" o-- "0..n" orderLine
  inspect(
    class_diagram(source),
    content=(
      #|class TopDown ""
      #|node Customer Rect "Customer" in -1
      #|node Ticket Rect "Ticket" in -1
      #|node Student Rect "Student" in -1
      #|node Course Rect "Course" in -1
      #|node Galaxy Rect "Galaxy" in -1
      #|node Star Rect "Star" in -1
      #|node order Rect "order" in -1
      #|node orderLine Rect "orderLine" in -1
      #|edge Customer -> Ticket Solid NoEnd/Arrow "(1 → *)"
      #|edge Student -> Course Solid NoEnd/Arrow "attends (1 → 1..*)"
      #|edge Galaxy -> Star Solid NoEnd/Arrow "contains (→ many)"
      #|edge order -> orderLine Solid DiamondOpen/NoEnd "(1 → 0..n)"
    ),
  )
}

///|
test "a namespace becomes a subgraph of the classes declared in it" {
  let source =
    #|classDiagram
    #|  Triangle --> Loose
    #|  namespace BaseShapes {
    #|    class Triangle
    #|    class Rectangle {
    #|      double width
    #|    }
    #|  }
    #|  class Loose
  inspect(
    class_diagram(source),
    content=(
      #|class TopDown ""
      #|node Triangle Rect "Triangle" in 0
      #|node Loose Rect "Loose" in -1
      #|node Rectangle Rect "Rectangle\n---\ndouble width" in 0
      #|edge Triangle -> Loose Solid NoEnd/Arrow ""
      #|subgraph 0 BaseShapes "BaseShapes" parent -1
    ),
  )
}

///|
test "notes, direction and styling statements" {
  let source =
    #|classDiagram
    #|  direction RL
    #|  class Duck:::highlight
    #|  note "A general note"
    #|  note for Duck "can fly<br>can swim"
    #|  click Duck href "https://example.com"
    #|  style Duck fill:#f9f
    #|  classDef highlight fill:#ff0
    #|  cssClass "Duck" highlight
  inspect(
    class_diagram(source),
    content=(
      #|class RightLeft ""
      #|node Duck Rect "Duck" in -1
      #|node note1 Note "A general note" in -1
      #|node note2 Note "can fly\ncan swim" in -1
      #|edge Duck -> note2 Dotted NoEnd/NoEnd ""
    ),
  )
}

///|
test "invalid class input reports the line and the reason" {
  inspect(
    class_diagram("classDiagram\n  just some words"),
    content=(
      #|error: Line 2: Expected a class, a relation such as `Animal <|-- Dog` or a member such as `Animal : +int age` but found `just some words`.
    ),
  )
  inspect(
    class_diagram("classDiagram\n  A --"),
    content=(
      #|error: Line 2: Expected a class, a relation such as `Animal <|-- Dog` or a member such as `Animal : +int age` but found `A --`.
    ),
  )
  inspect(
    class_diagram("classDiagram\n  }"),
    content=(
      #|error: Line 2: `}` without a matching `class X {` or `namespace X {`.
    ),
  )
  inspect(
    class_diagram("classDiagram\n  class A {\n  +x"),
    content=(
      #|error: Line 3: Missing `}` to close a class or namespace.
    ),
  )
  inspect(
    class_diagram("classDiagram\n  class"),
    content=(
      #|error: Line 2: Expected a class name after `class`.
    ),
  )
  inspect(
    class_diagram("classDiagram\n  note for A without quotes"),
    content=(
      #|error: Line 2: Expected `note "text"` or `note for <class> "text"`.
    ),
  )
  inspect(
    class_diagram("classDiagram\n  direction UP"),
    content=(
      #|error: Line 2: Unknown direction `UP`. Use TB, BT, LR or RL.
    ),
  )
}

///|
test "the class sample parses and lays out" {
  let source =
    #|classDiagram
    #|    class Shape {
    #|        <<abstract>>
    #|        +String name
    #|        +area() double
    #|    }
    #|    class Circle {
    #|        -double radius
    #|        +area() double
    #|    }
    #|    class Polygon {
    #|        -List~Point~ corners
    #|        +area() double
    #|    }
    #|    class Drawable {
    #|        <<interface>>
    #|        +draw(Canvas canvas) void
    #|    }
    #|    class Canvas {
    #|        +int width
    #|        +int height
    #|        +render() Image
    #|    }
    #|    Shape <|-- Circle
    #|    Shape <|-- Polygon
    #|    Drawable <|.. Shape
    #|    Canvas "1" o-- "*" Shape : shows
    #|    Polygon "1" *-- "3..*" Point : corners
    #|    Shape ..> Canvas : draws on
    #|    note for Polygon "Corners are stored\nin clockwise order"
  inspect(
    class_diagram(source),
    content=(
      #|class TopDown ""
      #|node Shape Rect "<<abstract>>\nShape\n---\n+String name\n---\n+area() double" in -1
      #|node Circle Rect "Circle\n---\n-double radius\n---\n+area() double" in -1
      #|node Polygon Rect "Polygon\n---\n-List<Point> corners\n---\n+area() double" in -1
      #|node Drawable Rect "<<interface>>\nDrawable\n---\n+draw(Canvas canvas) void" in -1
      #|node Canvas Rect "Canvas\n---\n+int width\n+int height\n---\n+render() Image" in -1
      #|node Point Rect "Point" in -1
      #|node note1 Note "Corners are stored\nin clockwise order" in -1
      #|edge Shape -> Circle Solid Triangle/NoEnd ""
      #|edge Shape -> Polygon Solid Triangle/NoEnd ""
      #|edge Drawable -> Shape Dotted Triangle/NoEnd ""
      #|edge Canvas -> Shape Solid DiamondOpen/NoEnd "shows (1 → *)"
      #|edge Polygon -> Point Solid Diamond/NoEnd "corners (1 → 3..*)"
      #|edge Shape -> Canvas Dotted NoEnd/Arrow "draws on"
      #|edge Polygon -> note1 Dotted NoEnd/NoEnd ""
    ),
  )
  inspect(
    layout_summary(@uml.parse_class, source),
    content=(
      #|844 x 768, 7 nodes, 0 frames
    ),
  )
}
