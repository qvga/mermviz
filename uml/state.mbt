///|
/// Width of note texts and transition labels, in characters, before they wrap.
const STATE_WRAP : Int32 = 28

///|
/// A state as it is declared in the source. Nodes and subgraphs are created
/// after the whole source is read, because a state can be used in a
/// transition before `state X { ... }` makes it a composite state.
priv struct StateDef {
  mut label : String
  /// True when the label comes from a description and not from the id.
  mut described : Bool
  mut shape : @mermaid.Shape
  /// Id of the enclosing composite state, or an empty string at top level.
  scope : String
  /// States that were first named between the braces of this state.
  members : Array[String]
}

///|
priv struct Transition {
  from : String
  to : String
  label : String
  line : @mermaid.LineStyle
  end : @mermaid.EdgeEnd
}

///|
/// A `note ... end note` block that is still open.
priv struct OpenNote {
  target : String
  lines : Array[String]
  start : @mermaid.Line
}

///|
priv struct StateParser {
  diagram : @mermaid.Diagram
  state_index : Map[String, Int32]
  states : Array[(String, StateDef)]
  transitions : Array[Transition]
  /// Ids of the open composite states, innermost last.
  scopes : Array[String]
  mut open_note : OpenNote?
  mut note_count : Int32
}

///|
/// Parse a `stateDiagram` or `stateDiagram-v2`.
///
/// Supported: transitions `A --> B : label`, the start and end marker `[*]`,
/// `state "Description" as id`, `id : description`, composite states
/// `state X { ... }` (nested), `<<choice>>`, `<<fork>>`, `<<join>>`, notes
/// on one line and as `note ... end note` block, and `direction`.
/// Concurrency separators `--` and styling statements do not change the scene.
pub fn parse_state(
  source : @mermaid.Source,
) -> @mermaid.Diagram raise @mermaid.ParseError {
  let parser = StateParser::{
    diagram: @mermaid.Diagram("state"),
    state_index: Map([]),
    states: [],
    transitions: [],
    scopes: [],
    open_note: None,
    note_count: 0,
  }
  parser.diagram.title = source.title
  for line in body_lines(source) {
    parser.statement(line)
  }
  if parser.open_note is Some(note) {
    note.start.error("Missing `end note` to close this note.")
  }
  if parser.scopes.last() is Some(id) {
    last_line(source).error("Missing `}` to close state `\{id}`.")
  }
  parser.build()
  parser.diagram
}

///|
/// Dispatch one line: text of an open note, `}`, a keyword statement, a
/// transition or a state description.
fn StateParser::statement(
  self : StateParser,
  line : @mermaid.Line,
) -> Unit raise @mermaid.ParseError {
  if self.open_note is Some(note) {
    if line.text.to_lower() == "end note" {
      self.open_note = None
      self.add_note(note.target, note.lines.join("\n"))
    } else {
      note.lines.push(line.text)
    }
    return
  }
  if line.text == "}" {
    if self.scopes.pop() is None {
      line.error("`}` without a matching `state X {`.")
    }
    return
  }
  let (keyword, rest) = split_word(line.text)
  match keyword {
    "state" => self.declare_state(line, rest)
    "note" | "Note" => self.note(line, rest)
    // A `direction` inside a composite state cannot be shown: the scene has
    // one direction.
    "direction" =>
      if self.scopes.is_empty() {
        apply_direction(self.diagram, line, rest)
      }
    "--" | "classDef" | "class" | "style" | "click" | "hide" | "scale" => ()
    _ => self.transition_or_description(line)
  }
}

///|
/// Definition of state `id`. A new state belongs to the composite state
/// that is open where it is first named.
fn StateParser::state(
  self : StateParser,
  id : String,
  label? : String,
  shape~ : @mermaid.Shape = Rounded,
) -> StateDef {
  if self.state_index.get(id) is Some(i) {
    return self.states[i].1
  }
  let scope = self.scopes.last().unwrap_or("")
  if self.state_index.get(scope) is Some(pi) {
    self.states[pi].1.members.push(id)
  }
  let def = StateDef::{
    label: label.unwrap_or(id),
    described: false,
    shape,
    scope,
    members: [],
  }
  self.state_index[id] = self.states.length()
  self.states.push((id, def))
  def
}

///|
/// Set the description of a state. The first description replaces the id
/// as label; each further description adds a line.
fn StateDef::describe(self : StateDef, text : String) -> Unit {
  self.label = if self.described { "\{self.label}\n\{text}" } else { text }
  self.described = true
}

///|
/// Handle `state id`, `state "Description" as id`, `state id <<choice>>`
/// (also `<<fork>>`, `<<join>>` and the `[[choice]]` spelling) and the
/// opening line of a composite state, `state id {`.
fn StateParser::declare_state(
  self : StateParser,
  line : @mermaid.Line,
  rest : String,
) -> Unit raise @mermaid.ParseError {
  let (body, opens) = match rest.strip_suffix("{") {
    Some(body) => (trimmed(body), true)
    None => (rest, false)
  }
  let id = match take_quoted(body) {
    Some((description, tail)) => {
      guard tail.strip_prefix("as") is Some(id) && trimmed(id) != "" else {
        line.error("Expected `state \"Description\" as <id>`.")
      }
      let id = trimmed(id)
      self.state(id).describe(@mermaid.clean_label(description))
      id
    }
    None => {
      let (name, kind) = split_word(body)
      let id = strip_css_class(name)
      if id == "" {
        line.error("Expected a state name after `state`.")
      }
      let def = self.state(id)
      match trimmed(kind.trim(chars="<>[]")) {
        "" => ()
        "choice" => {
          def.shape = Diamond
          def.label = ""
        }
        "fork" | "join" => {
          def.shape = Rect
          def.label = ""
        }
        _ =>
          line.error(
            "Unknown state type `\{kind}`. Use <<choice>>, <<fork>> or <<join>>.",
          )
      }
      id
    }
  }
  if opens {
    self.scopes.push(id)
  }
}

///|
/// Handle `note right of A : text`, `note left of A : text` and the first
/// line of the block form, `note right of A`, which ends at `end note`.
fn StateParser::note(
  self : StateParser,
  line : @mermaid.Line,
  rest : String,
) -> Unit raise @mermaid.ParseError {
  let (position, text) = split_colon(rest)
  guard ["right of", "left of"]
    .iter()
    .find_first(prefix => position.has_prefix(prefix))
    is Some(prefix) &&
    trimmed(position[prefix.length():]) != "" else {
    line.error(
      "Expected `note right of <state>` or `note left of <state>` but found `\{line.text}`.",
    )
  }
  let target = trimmed(position[prefix.length():])
  ignore(self.state(target))
  match text {
    Some(text) => self.add_note(target, text)
    None => self.open_note = Some({ target, lines: [], start: line, })
  }
}

///|
/// Add a note box that is tied to state `target` with a dotted line.
fn StateParser::add_note(
  self : StateParser,
  target : String,
  text : String,
) -> Unit {
  self.note_count += 1
  let id = "note\{self.note_count}"
  let label = wrap_text(@mermaid.clean_label(text), STATE_WRAP)
  ignore(self.state(id, label~, shape=Note))
  self.transitions.push({
    from: target,
    to: id,
    label: "",
    line: Dotted,
    end: NoEnd,
  })
}

///|
/// Resolve one side of a transition to a state id. `[*]` is the start marker
/// where a transition leaves it and the end marker where a transition
/// enters it. Every composite state has its own pair of markers.
fn StateParser::endpoint(
  self : StateParser,
  text : String,
  leaving~ : Bool,
) -> String {
  let name = strip_css_class(text)
  if name != "[*]" {
    ignore(self.state(name))
    return name
  }
  let scope = self.scopes.last().unwrap_or("")
  if leaving {
    let id = "\{scope}[start]"
    ignore(self.state(id, label="", shape=Dot))
    id
  } else {
    let id = "\{scope}[end]"
    ignore(self.state(id, label="", shape=DoubleCircle))
    id
  }
}

///|
/// Handle a transition `A --> B` or `A --> B : label`, a description
/// `A : text` and a bare state name `A`.
fn StateParser::transition_or_description(
  self : StateParser,
  line : @mermaid.Line,
) -> Unit raise @mermaid.ParseError {
  match line.text.split_once("-->") {
    Some((from, rest)) => {
      let (to, label) = split_colon(rest.to_owned())
      let from = trimmed(from)
      if from == "" || to == "" {
        line.error("Expected a state on both sides of `-->`.")
      }
      let label = wrap_text(
        @mermaid.clean_label(label.unwrap_or("")),
        STATE_WRAP,
      )
      self.transitions.push({
        from: self.endpoint(from, leaving=true),
        to: self.endpoint(to, leaving=false),
        label,
        line: Solid,
        end: Arrow,
      })
    }
    None => {
      let (name, description) = split_colon(line.text)
      let id = strip_css_class(name)
      if id == "" || id.contains(" ") {
        line.error(
          "Expected a state, a transition such as `A --> B` or a description such as `A : text` but found `\{line.text}`.",
        )
      }
      let def = self.state(id)
      if description is Some(text) {
        def.describe(@mermaid.clean_label(text))
      }
    }
  }
}

///|
/// State that a link to or from `id` attaches to. A composite state is a
/// frame, not a node: a link that enters it attaches to its start marker or
/// its first state, and a link that leaves it attaches to its end marker or
/// its last state.
fn StateParser::anchor(
  self : StateParser,
  id : String,
  entering~ : Bool,
) -> String {
  let members = self.states[self.state_index[id]].1.members
  if members.is_empty() {
    return id
  }
  let marker = if entering { "\{id}[start]" } else { "\{id}[end]" }
  if members.contains(marker) {
    marker
  } else if entering {
    self.anchor(members[0], entering~)
  } else {
    self.anchor(members[members.length() - 1], entering~)
  }
}

///|
/// Create the scene: a subgraph for every state that has members, a node for
/// every other state, and a link for every transition and note.
fn StateParser::build(self : StateParser) -> Unit {
  let groups : Map[String, Int32] = Map([])
  let nodes : Map[String, Int32] = Map([])
  for entry in self.states {
    let (id, def) = entry
    // A composite state is declared before its members, so its subgraph
    // already exists here.
    let parent = groups.get(def.scope).unwrap_or(-1)
    if def.members.is_empty() {
      nodes[id] = self.diagram.add_node(
        id,
        label=def.label,
        shape=def.shape,
        subgraph=parent,
      )
    } else {
      groups[id] = self.diagram.add_subgraph(id, def.label, parent~)
    }
  }
  for transition in self.transitions {
    self.diagram.add_edge(
      nodes[self.anchor(transition.from, entering=false)],
      nodes[self.anchor(transition.to, entering=true)],
      label=transition.label,
      line=transition.line,
      end=transition.end,
    )
  }
}
