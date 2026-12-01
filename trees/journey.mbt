///|
/// Parse a user `journey`: `title`, `section Name` and tasks written as
/// `Task name: score: Actor1, Actor2` (the actors are optional).
///
/// Tasks take one grid column each, in order. The score selects the row
/// (5 is the top row, 1 the bottom row) and the 3D layer, so the path of the
/// journey rises and falls with the score. Sections are frames with a color.
pub fn parse_journey(
  source : @mermaid.Source,
) -> @mermaid.Diagram raise @mermaid.ParseError {
  let diagram = @mermaid.Diagram("journey")
  diagram.title = source.title
  diagram.direction = LeftRight
  diagram.col_gap = FRAME_GAP
  let mut section = -1
  for line in statement_lines(source) {
    let (keyword, rest) = split_keyword(line.text)
    match keyword {
      "title" => diagram.title = @mermaid.clean_label(rest)
      "section" =>
        section = diagram.add_subgraph(
          "section\{diagram.subgraphs.length()}",
          @mermaid.clean_label(rest),
        )
      _ => {
        let (name, score, actors) = journey_task(line)
        let level = @cmp.minimum(5, @cmp.maximum(1, score))
        let task = diagram.add_node(
          "task\{diagram.nodes.length() + 1}",
          label=journey_label(name, score, actors),
          shape=Rounded,
          subgraph=section,
          tone=section,
          place=Cell(col=diagram.nodes.length(), row=5 - level, layer=level - 1),
        )
        if task > 0 {
          diagram.add_edge(task - 1, task)
        }
      }
    }
  }
  diagram
}

///|
/// Split `Task name: score: Actor1, Actor2` into name, score and actors.
fn journey_task(
  line : @mermaid.Line,
) -> (String, Int32, Array[String]) raise @mermaid.ParseError {
  guard line.text.split_once(":") is Some((name, data)) else {
    line.error(
      "Expected a task such as `Make tea: 5: Me`, but `\{line.text}` has no score.",
    )
  }
  let (score_text, actor_text) = match data.split_once(":") {
    Some((score, actors)) => (trimmed(score), actors)
    None => (trimmed(data), "")
  }
  guard @mermaid.parse_int(score_text) is Some(score) else {
    line.error(
      "Expected a score from 1 to 5 after the task name, but found `\{score_text}`.",
    )
  }
  let actors = actor_text
    .split(",")
    .map(trimmed)
    .filter(actor => actor != "")
    .collect()
  (@mermaid.clean_label(name.to_owned()), score, actors)
}

///|
/// Task label: the name, then a line with the score and the actors.
fn journey_label(
  name : String,
  score : Int32,
  actors : Array[String],
) -> String {
  let details = if actors.is_empty() {
    "★ \{score}"
  } else {
    "★ \{score} · \{actors.join(", ")}"
  }
  "\{name}\n\{details}"
}
