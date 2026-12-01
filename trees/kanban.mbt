///|
/// Parse a `kanban` board. The lines with the smallest indentation are
/// columns (`id[Title]` or a plain title), deeper lines are the cards of the
/// column above them (`id[Text]`, `[Text]` or plain text). A card may end
/// with metadata such as `@{ ticket: 'MC-1', assigned: 'kim', priority: 'High' }`;
/// ticket, assignee and priority are shown below the card text.
///
/// Every column is a frame with a colored header in grid row 0 and its cards
/// below. The priority sets the 3D depth of a card.
pub fn parse_kanban(
  source : @mermaid.Source,
) -> @mermaid.Diagram raise @mermaid.ParseError {
  let diagram = @mermaid.Diagram("kanban")
  diagram.title = source.title
  diagram.col_gap = FRAME_GAP
  let lines = statement_lines(source)
  let column_indent = match lines {
    [] => 0
    [first, .. rest] =>
      rest.fold(init=first.indent, (least, line) => {
        @cmp.minimum(least, line.indent)
      })
  }
  let mut column = -1
  let mut cards = 0
  for line in lines {
    let (item, metadata) = split_metadata(line)
    let (id, text) = match @mermaid.parse_shaped(item) {
      Some((id, label, _)) => (id, label)
      None => ("", @mermaid.clean_label(item))
    }
    let id = if id == "" { "item\{diagram.nodes.length() + 1}" } else { id }
    if line.indent <= column_indent {
      column = diagram.add_subgraph(id, "")
      cards = 0
      diagram.add_node(
        id,
        label=text,
        shape=Stadium,
        subgraph=column,
        tone=column,
        place=Cell(col=column, row=0, layer=0),
      )
      |> ignore
    } else {
      cards += 1
      diagram.add_node(
        id,
        label=card_label(text, metadata),
        subgraph=column,
        thickness=priority_thickness(metadata.get("priority").unwrap_or("")),
        place=Cell(col=column, row=cards, layer=0),
      )
      |> ignore
    }
  }
  diagram
}

///|
/// Split `id[Text]@{ key: 'value', ... }` into the item text and its
/// metadata. An item without `@{` has no metadata.
fn split_metadata(
  line : @mermaid.Line,
) -> (String, Map[String, String]) raise @mermaid.ParseError {
  let metadata : Map[String, String] = Map([])
  guard line.text.find("@{") is Some(open) else { return (line.text, metadata) }
  guard line.text[open + 2:].strip_suffix("}") is Some(body) else {
    line.error("Unclosed `@{`: expected `}` at the end of the line.")
  }
  for entry in split_outside_quotes(body.to_owned(), ',') {
    if entry.split_once(":") is Some((key, value)) {
      metadata[trimmed(key)] = unquote(trimmed(value))
    }
  }
  (trimmed(line.text[:open]), metadata)
}

///|
/// Split `text` at every `separator` that is not inside single or double
/// quotes.
fn split_outside_quotes(text : String, separator : Char) -> Array[String] {
  let parts : Array[String] = []
  let current : Array[Char] = []
  let mut quote : Char? = None
  for c in text {
    if quote is Some(open) {
      if c == open {
        quote = None
      }
    } else if c == '"' || c == '\'' {
      quote = Some(c)
    } else if c == separator {
      parts.push(String::from_array(current))
      current.clear()
      continue
    }
    current.push(c)
  }
  parts.push(String::from_array(current))
  parts
}

///|
/// Card text, followed by a rule and one line with the ticket, the assignee
/// and the priority when the card has any of them.
fn card_label(text : String, metadata : Map[String, String]) -> String {
  let details = ["ticket", "assigned", "priority"].filter_map(key => {
    metadata.get(key).filter(value => value != "")
  })
  if details.is_empty() {
    text
  } else {
    "\{text}\n---\n\{details.join(" · ")}"
  }
}

///|
/// Extrusion depth of a card: urgent cards are thicker, minor cards thinner.
/// Zero selects the default depth.
fn priority_thickness(priority : String) -> Double {
  match priority.to_lower() {
    "very high" => 34.0
    "high" => 21.0
    "low" => 8.0
    "very low" => 5.0
    _ => 0.0
  }
}
