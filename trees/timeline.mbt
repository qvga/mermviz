///|
priv struct Timeline {
  diagram : @mermaid.Diagram
  /// True when periods run left to right (`timeline` / `timeline LR`).
  horizontal : Bool
  /// Subgraph of the open `section`, or -1.
  mut section : Int32
  mut periods : Int32
  /// Number of events in the latest period.
  mut events : Int32
  /// Node of the latest period, or -1.
  mut latest : Int32
}

///|
/// Parse a `timeline`: `title`, `section Name`, `period : event : event`
/// and continuation lines that start with `:` and add events to the period
/// above them. `timeline TD` puts the periods below each other.
///
/// Periods take one grid line each, with their events stacked beside them.
/// Sections are frames; without sections every period has its own color.
pub fn parse_timeline(
  source : @mermaid.Source,
) -> @mermaid.Diagram raise @mermaid.ParseError {
  let diagram = @mermaid.Diagram("timeline")
  diagram.title = source.title
  let horizontal = !(source.header.text is ("TD" | "TB"))
  if horizontal {
    diagram.direction = LeftRight
    diagram.col_gap = FRAME_GAP
  } else {
    diagram.direction = TopDown
    diagram.row_gap = FRAME_GAP + 21.0
  }
  let timeline = Timeline::{
    diagram,
    horizontal,
    section: -1,
    periods: 0,
    events: 0,
    latest: -1,
  }
  for line in statement_lines(source) {
    let (keyword, rest) = split_keyword(line.text)
    match keyword {
      "title" => diagram.title = @mermaid.clean_label(rest)
      "section" =>
        timeline.section = diagram.add_subgraph(
          "section\{diagram.subgraphs.length()}",
          @mermaid.clean_label(rest),
        )
      _ => timeline.add_period_line(line)
    }
  }
  diagram
}

///|
/// Read `period : event : event` or the continuation form `: event`.
fn Timeline::add_period_line(
  self : Timeline,
  line : @mermaid.Line,
) -> Unit raise @mermaid.ParseError {
  let parts = line.text.split(":").map(trimmed).collect()
  if parts[0] != "" {
    self.add_period(@mermaid.clean_label(parts[0]))
  } else if self.latest < 0 {
    line.error(
      "An event line that starts with `:` needs a period on a line above it.",
    )
  }
  for event in parts[1:] {
    if event != "" {
      self.add_event(@mermaid.clean_label(event))
    }
  }
}

///|
/// Color of the latest period: the color of its section, or its own color
/// when the timeline has no sections.
fn Timeline::tone(self : Timeline) -> Int32 {
  if self.section >= 0 {
    self.section
  } else {
    self.periods - 1
  }
}

///|
/// Add a period box and link it to the period before it.
fn Timeline::add_period(self : Timeline, name : String) -> Unit {
  self.periods += 1
  self.events = 0
  let node = self.diagram.add_node(
    "period\{self.periods}",
    label=name,
    subgraph=self.section,
    tone=self.tone(),
    place=oriented_cell(
      self.horizontal,
      along=self.periods - 1,
      across=0,
      layer=1,
    ),
  )
  if self.latest >= 0 {
    self.diagram.add_edge(self.latest, node, end=NoEnd)
  }
  self.latest = node
}

///|
/// Add an event below the events that the latest period already has.
fn Timeline::add_event(self : Timeline, text : String) -> Unit {
  self.events += 1
  self.diagram.add_node(
    "event\{self.periods}.\{self.events}",
    label=text,
    shape=Rounded,
    subgraph=self.section,
    tone=self.tone(),
    place=oriented_cell(
      self.horizontal,
      along=self.periods - 1,
      across=self.events,
      layer=0,
    ),
  )
  |> ignore
}
