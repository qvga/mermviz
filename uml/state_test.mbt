///|
fn state(source : String) -> String {
  summary(@uml.parse_state, source)
}

///|
test "start and end markers become a dot and a double circle" {
  let source =
    #|stateDiagram-v2
    #|  [*] --> Still
    #|  Still --> Moving : push
    #|  Moving --> Still
    #|  Moving --> Crash
    #|  Crash --> [*]
  inspect(
    state(source),
    content=(
      #|state TopDown ""
      #|node [start] Dot "" in -1
      #|node Still Rounded "Still" in -1
      #|node Moving Rounded "Moving" in -1
      #|node Crash Rounded "Crash" in -1
      #|node [end] DoubleCircle "" in -1
      #|edge [start] -> Still Solid NoEnd/Arrow ""
      #|edge Still -> Moving Solid NoEnd/Arrow "push"
      #|edge Moving -> Still Solid NoEnd/Arrow ""
      #|edge Moving -> Crash Solid NoEnd/Arrow ""
      #|edge Crash -> [end] Solid NoEnd/Arrow ""
    ),
  )
}

///|
test "a state description replaces the id as label" {
  let source =
    #|stateDiagram
    #|  state "A state with a description" as s1
    #|  s2 : Another description
    #|  s2 : with a second line
    #|  s3
    #|  s1 --> s2
    #|  s2 --> s3:::highlight
    #|  classDef highlight fill:#f00
    #|  class s1 highlight
  inspect(
    state(source),
    content=(
      #|state TopDown ""
      #|node s1 Rounded "A state with a description" in -1
      #|node s2 Rounded "Another description\nwith a second line" in -1
      #|node s3 Rounded "s3" in -1
      #|edge s1 -> s2 Solid NoEnd/Arrow ""
      #|edge s2 -> s3 Solid NoEnd/Arrow ""
    ),
  )
}

///|
test "a composite state becomes a subgraph with its own start and end" {
  let source =
    #|stateDiagram-v2
    #|  [*] --> First
    #|  state First {
    #|    [*] --> second
    #|    second --> [*]
    #|  }
    #|  First --> Third
    #|  state Third {
    #|    a --> b
    #|    state Inner {
    #|      c --> d
    #|    }
    #|    b --> Inner
    #|  }
    #|  Third --> [*]
  inspect(
    state(source),
    content=(
      #|state TopDown ""
      #|node [start] Dot "" in -1
      #|node First[start] Dot "" in 0
      #|node second Rounded "second" in 0
      #|node First[end] DoubleCircle "" in 0
      #|node a Rounded "a" in 1
      #|node b Rounded "b" in 1
      #|node c Rounded "c" in 2
      #|node d Rounded "d" in 2
      #|node [end] DoubleCircle "" in -1
      #|edge [start] -> First[start] Solid NoEnd/Arrow ""
      #|edge First[start] -> second Solid NoEnd/Arrow ""
      #|edge second -> First[end] Solid NoEnd/Arrow ""
      #|edge First[end] -> a Solid NoEnd/Arrow ""
      #|edge a -> b Solid NoEnd/Arrow ""
      #|edge c -> d Solid NoEnd/Arrow ""
      #|edge b -> c Solid NoEnd/Arrow ""
      #|edge d -> [end] Solid NoEnd/Arrow ""
      #|subgraph 0 First "First" parent -1
      #|subgraph 1 Third "Third" parent -1
      #|subgraph 2 Inner "Inner" parent 1
    ),
  )
}

///|
test "choice, fork and join states have a shape and no label" {
  let source =
    #|stateDiagram-v2
    #|  state check <<choice>>
    #|  state split <<fork>>
    #|  state merge [[join]]
    #|  [*] --> check
    #|  check --> split : if n > 0
    #|  split --> A
    #|  split --> B
    #|  A --> merge
    #|  B --> merge
  inspect(
    state(source),
    content=(
      #|state TopDown ""
      #|node check Diamond "" in -1
      #|node split Rect "" in -1
      #|node merge Rect "" in -1
      #|node [start] Dot "" in -1
      #|node A Rounded "A" in -1
      #|node B Rounded "B" in -1
      #|edge [start] -> check Solid NoEnd/Arrow ""
      #|edge check -> split Solid NoEnd/Arrow "if n > 0"
      #|edge split -> A Solid NoEnd/Arrow ""
      #|edge split -> B Solid NoEnd/Arrow ""
      #|edge A -> merge Solid NoEnd/Arrow ""
      #|edge B -> merge Solid NoEnd/Arrow ""
    ),
  )
}

///|
test "a note is a note node with a dotted link to its state" {
  let source =
    #|stateDiagram-v2
    #|  State1 --> State2
    #|  note right of State1 : A short note
    #|  note left of State2
    #|    First line
    #|    second line
    #|  end note
  inspect(
    state(source),
    content=(
      #|state TopDown ""
      #|node State1 Rounded "State1" in -1
      #|node State2 Rounded "State2" in -1
      #|node note1 Note "A short note" in -1
      #|node note2 Note "First line\nsecond line" in -1
      #|edge State1 -> State2 Solid NoEnd/Arrow ""
      #|edge State1 -> note1 Dotted NoEnd/NoEnd ""
      #|edge State2 -> note2 Dotted NoEnd/NoEnd ""
    ),
  )
}

///|
test "direction and concurrency separators" {
  let source =
    #|stateDiagram-v2
    #|  direction LR
    #|  state Active {
    #|    direction TB
    #|    NumLockOff --> NumLockOn : EvNumLockPressed
    #|    --
    #|    CapsLockOff --> CapsLockOn : EvCapsLockPressed
    #|  }
  inspect(
    state(source),
    content=(
      #|state LeftRight ""
      #|node NumLockOff Rounded "NumLockOff" in 0
      #|node NumLockOn Rounded "NumLockOn" in 0
      #|node CapsLockOff Rounded "CapsLockOff" in 0
      #|node CapsLockOn Rounded "CapsLockOn" in 0
      #|edge NumLockOff -> NumLockOn Solid NoEnd/Arrow "EvNumLockPressed"
      #|edge CapsLockOff -> CapsLockOn Solid NoEnd/Arrow "EvCapsLockPressed"
      #|subgraph 0 Active "Active" parent -1
    ),
  )
}

///|
test "invalid state input reports the line and the reason" {
  inspect(
    state("stateDiagram-v2\n  A --> "),
    content=(
      #|error: Line 2: Expected a state on both sides of `-->`.
    ),
  )
  inspect(
    state("stateDiagram-v2\n  two words"),
    content=(
      #|error: Line 2: Expected a state, a transition such as `A --> B` or a description such as `A : text` but found `two words`.
    ),
  )
  inspect(
    state("stateDiagram-v2\n  }"),
    content=(
      #|error: Line 2: `}` without a matching `state X {`.
    ),
  )
  inspect(
    state("stateDiagram-v2\n  state A {\n  A1 --> A2"),
    content=(
      #|error: Line 3: Missing `}` to close state `A`.
    ),
  )
  inspect(
    state("stateDiagram-v2\n  state A <<loop>>"),
    content=(
      #|error: Line 2: Unknown state type `<<loop>>`. Use <<choice>>, <<fork>> or <<join>>.
    ),
  )
  inspect(
    state("stateDiagram-v2\n  state \"Text\" without id"),
    content=(
      #|error: Line 2: Expected `state "Description" as <id>`.
    ),
  )
  inspect(
    state("stateDiagram-v2\n  note right of A\n  never closed"),
    content=(
      #|error: Line 2: Missing `end note` to close this note.
    ),
  )
  inspect(
    state("stateDiagram-v2\n  note above A : text"),
    content=(
      #|error: Line 2: Expected `note right of <state>` or `note left of <state>` but found `note above A : text`.
    ),
  )
  inspect(
    state("stateDiagram-v2\n  direction sideways"),
    content=(
      #|error: Line 2: Unknown direction `sideways`. Use TB, BT, LR or RL.
    ),
  )
}

///|
test "the state sample parses and lays out" {
  let source =
    #|stateDiagram-v2
    #|    direction LR
    #|    [*] --> Draft
    #|    Draft --> Review : submit
    #|    state Review {
    #|        [*] --> Queued
    #|        Queued --> Reading : reviewer assigned
    #|        Reading --> Decision : comments written
    #|        state Decision <<choice>>
    #|        Decision --> Queued : more review needed
    #|        Decision --> [*] : verdict ready
    #|    }
    #|    Review --> Approved : accepted
    #|    Review --> Draft : changes requested
    #|    Approved --> Published : release
    #|    Published --> [*] : retire
    #|    Published : Published
    #|    Published : visible to all readers
    #|    note right of Review
    #|        Two reviewers must agree
    #|        before the verdict is ready
    #|    end note
  inspect(
    state(source),
    content=(
      #|state LeftRight ""
      #|node [start] Dot "" in -1
      #|node Draft Rounded "Draft" in -1
      #|node Review[start] Dot "" in 0
      #|node Queued Rounded "Queued" in 0
      #|node Reading Rounded "Reading" in 0
      #|node Decision Diamond "" in 0
      #|node Review[end] DoubleCircle "" in 0
      #|node Approved Rounded "Approved" in -1
      #|node Published Rounded "Published\nvisible to all readers" in -1
      #|node [end] DoubleCircle "" in -1
      #|node note1 Note "Two reviewers must agree\nbefore the verdict is ready" in -1
      #|edge [start] -> Draft Solid NoEnd/Arrow ""
      #|edge Draft -> Review[start] Solid NoEnd/Arrow "submit"
      #|edge Review[start] -> Queued Solid NoEnd/Arrow ""
      #|edge Queued -> Reading Solid NoEnd/Arrow "reviewer assigned"
      #|edge Reading -> Decision Solid NoEnd/Arrow "comments written"
      #|edge Decision -> Queued Solid NoEnd/Arrow "more review needed"
      #|edge Decision -> Review[end] Solid NoEnd/Arrow "verdict ready"
      #|edge Review[end] -> Approved Solid NoEnd/Arrow "accepted"
      #|edge Review[end] -> Draft Solid NoEnd/Arrow "changes requested"
      #|edge Approved -> Published Solid NoEnd/Arrow "release"
      #|edge Published -> [end] Solid NoEnd/Arrow "retire"
      #|edge Review[end] -> note1 Dotted NoEnd/NoEnd ""
      #|subgraph 0 Review "Review" parent -1
    ),
  )
  inspect(
    layout_summary(@uml.parse_state, source),
    content=(
      #|1883 x 266, 11 nodes, 1 frames
    ),
  )
}
