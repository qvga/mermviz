///|
/// Where a task starts.
priv enum TaskStart {
  /// At the end of the task on the line before.
  AfterPrevious
  StartAt(Double)
  /// When the last of the tasks with these ids has ended.
  After(Array[String])
}

///|
/// Where a task ends.
priv enum TaskEnd {
  EndAt(Double)
  Lasts(Span)
  /// When the first of the tasks with these ids starts.
  Until(Array[String])
}

///|
priv struct Task {
  name : String
  line : @mermaid.Line
  /// Index into the section names, or -1 for a task before any section.
  section : Int32
  id : String
  crit : Bool
  active : Bool
  done : Bool
  milestone : Bool
  start : TaskStart
  end : TaskEnd
  /// Start and end time once they are known.
  mut times : (Double, Double)?
}

///|
/// Width of the time axis in diagram units.
const GANTT_WIDTH : Double = 610.0

///|
const GANTT_ROW : Double = 34.0

///|
const GANTT_BAR : Double = 26.0

///|
/// Parse a Gantt chart (`gantt`).
///
/// There is one row per task. `excludes` is not applied: weekends and
/// excluded dates do not lengthen a task. In the 3D view, done tasks are
/// thin, active and critical tasks are thicker and stand further forward,
/// and milestones float in front.
pub fn parse_gantt(
  source : @mermaid.Source,
) -> @mermaid.Diagram raise @mermaid.ParseError {
  let diagram = @mermaid.Diagram("gantt")
  diagram.title = source.title
  let mut format = "YYYY-MM-DD"
  let sections : Array[String] = []
  let tasks : Array[Task] = []
  for line in statements(source) {
    let (keyword, rest) = split_keyword(line.text)
    match keyword {
      "title" => diagram.title = @mermaid.clean_label(rest)
      "dateFormat" => format = rest
      "section" => sections.push(@mermaid.clean_label(rest))
      "axisFormat"
      | "tickInterval"
      | "todayMarker"
      | "weekday"
      | "weekend"
      | "excludes"
      | "includes"
      | "inclusiveEndDates"
      | "topAxis"
      | "displayMode"
      | "click"
      | "accTitle"
      | "accTitle:"
      | "accDescr"
      | "accDescr:" => ()
      _ =>
        if line.text.split_once(":") is Some((name, fields)) {
          tasks.push(
            parse_task(
              line,
              @mermaid.clean_label(name.to_owned()),
              fields.to_owned(),
              format,
              sections.length() - 1,
              tasks.length(),
            ),
          )
        }
    }
  }
  resolve_times(tasks)
  let spans = tasks.filter_map(task => task.times)
  guard spans.length() > 0 else { return diagram }
  let from = spans.fold(init=spans[0].0, (first, span) => {
    @cmp.minimum(first, @cmp.minimum(span.0, span.1))
  })
  let to = spans.fold(init=spans[0].1, (last, span) => {
    @cmp.maximum(last, @cmp.maximum(span.0, span.1))
  })
  // A chart of milestones only still needs an axis with a length.
  let to = if to > from { to } else { from + DAY }
  let x_of = (time : Double) => (time - from) / (to - from) * GANTT_WIDTH
  add_time_axis(diagram, time_ticks(from, to), x_of, tasks.length())
  add_section_labels(diagram, sections, tasks)
  for row, task in tasks {
    if task.times is Some((start, end)) {
      add_task(
        diagram,
        task,
        x_of(@cmp.minimum(start, end)),
        x_of(@cmp.maximum(start, end)),
        (row.to_double() + 0.5) * GANTT_ROW,
      )
    }
  }
  diagram
}

///|
/// Read the fields after the task name:
/// `[crit,] [active|done,] [milestone,] [id,] [start,] end-or-duration`.
fn parse_task(
  line : @mermaid.Line,
  name : String,
  fields : String,
  format : String,
  section : Int32,
  index : Int32,
) -> Task raise @mermaid.ParseError {
  let fields = fields.split(",").map(trimmed).collect()
  let is_tag = (field : String) => {
    field is ("crit" | "active" | "done" | "milestone" | "vert")
  }
  let tags = fields.filter(is_tag)
  let auto_id = "task\{index + 1}"
  let (id, start, end) = match fields.filter(field => !is_tag(field)) {
    [end] => (auto_id, AfterPrevious, parse_task_end(line, format, end))
    [start, end] =>
      (
        auto_id,
        parse_task_start(line, format, start),
        parse_task_end(line, format, end),
      )
    [id, start, end] =>
      (
        id,
        parse_task_start(line, format, start),
        parse_task_end(line, format, end),
      )
    _ =>
      line.error(
        "Expected `Task name : [crit,] [active|done,] [milestone,] [id,] [start,] end or duration`.",
      )
  }
  {
    name,
    line,
    section,
    id,
    crit: tags.contains("crit"),
    active: tags.contains("active"),
    done: tags.contains("done"),
    // A `vert` marker has no length either and is drawn like a milestone.
    milestone: tags.contains("milestone") || tags.contains("vert"),
    start,
    end,
    times: None,
  }
}

///|
/// Task ids after a keyword such as `after` or `until`, or `None` when
/// `text` does not start with that keyword.
fn referenced_ids(text : String, keyword : String) -> Array[String]? {
  guard text.strip_prefix(keyword + " ") is Some(ids) else { return None }
  Some(ids.split(" ").map(trimmed).filter(id => id != "").collect())
}

///|
/// Read a start field: `after id [id ...]` or a date.
fn parse_task_start(
  line : @mermaid.Line,
  format : String,
  text : String,
) -> TaskStart raise @mermaid.ParseError {
  if referenced_ids(text, "after") is Some(ids) {
    After(ids)
  } else if parse_date(format, text) is Some(time) {
    StartAt(time)
  } else {
    line.error(
      "`\{text}` is not a start: use a date in the format `\{format}` or `after <task id>`.",
    )
  }
}

///|
/// Read an end field: `until id`, a date, or a duration such as `3d`.
fn parse_task_end(
  line : @mermaid.Line,
  format : String,
  text : String,
) -> TaskEnd raise @mermaid.ParseError {
  if referenced_ids(text, "until") is Some(ids) {
    Until(ids)
  } else if parse_date(format, text) is Some(time) {
    EndAt(time)
  } else if parse_span(text) is Some(span) {
    Lasts(span)
  } else {
    line.error(
      "`\{text}` is not an end: use a date in the format `\{format}`, a duration such as `3d`, or `until <task id>`.",
    )
  }
}

///|
/// Compute the start and end time of every task. A task can refer to a task
/// on a later line, so the tasks are visited until no more of them can be
/// resolved.
fn resolve_times(tasks : Array[Task]) -> Unit raise @mermaid.ParseError {
  let by_id : Map[String, Int32] = Map([])
  for row, task in tasks {
    by_id[task.id] = row
  }
  for ;; {
    let mut progress = false
    for row, task in tasks {
      if task.times is None {
        task.times = try_resolve(tasks, row, by_id)
        progress = progress || task.times is Some(_)
      }
    }
    match tasks.search_by(task => task.times is None) {
      None => break
      Some(open) =>
        if !progress {
          tasks[open].line.error(
            "The start or end of this task depends on a task that depends on it.",
          )
        }
    }
  }
}

///|
/// Start and end of the task in row `row`, or `None` while a task it refers
/// to has no times yet.
fn try_resolve(
  tasks : Array[Task],
  row : Int32,
  by_id : Map[String, Int32],
) -> (Double, Double)? raise @mermaid.ParseError {
  let task = tasks[row]
  // Times of the referenced tasks, `None` while one of them is unknown.
  let times_of = (ids : Array[String]) => {
    let times : Array[(Double, Double)] = []
    for id in ids {
      guard by_id.get(id) is Some(other_row) else {
        task.line.error("Task `\{id}` is not defined.")
      }
      guard tasks[other_row].times is Some(span) else { return None }
      times.push(span)
    }
    Some(times)
  }
  let start = match task.start {
    StartAt(time) => time
    AfterPrevious => {
      guard row > 0 else {
        task.line.error("The first task needs a start date.")
      }
      guard tasks[row - 1].times is Some((_, end)) else { return None }
      end
    }
    After(ids) => {
      guard times_of(ids) is Some(times) else { return None }
      times.fold(init=times[0].1, (latest, span) => @cmp.maximum(latest, span.1))
    }
  }
  let end = match task.end {
    EndAt(time) => time
    Lasts(span) => add_span(start, span)
    Until(ids) => {
      guard times_of(ids) is Some(times) else { return None }
      times.fold(init=times[0].0, (earliest, span) => {
        @cmp.minimum(earliest, span.0)
      })
    }
  }
  Some((start, end))
}

///|
/// Add the tick labels above the rows and a dotted line per tick.
fn add_time_axis(
  diagram : @mermaid.Diagram,
  ticks : Array[(Double, String)],
  x_of : (Double) -> Double,
  rows : Int32,
) -> Unit {
  for tick in ticks {
    let x = x_of(tick.0)
    add_text(diagram, tick.1, x, -SPACE_3)
    add_segment(
      diagram,
      (x, 0.0),
      (x, rows.to_double() * GANTT_ROW),
      line=Dotted,
    )
  }
}

///|
/// Add the name of each section left of the rows of its tasks.
fn add_section_labels(
  diagram : @mermaid.Diagram,
  sections : Array[String],
  tasks : Array[Task],
) -> Unit {
  for index, name in sections {
    let rows : Array[Int32] = []
    for row, task in tasks {
      if task.section == index {
        rows.push(row)
      }
    }
    if rows.last() is Some(last) {
      add_text(
        diagram,
        name,
        -SPACE_3,
        (rows[0] + last + 1).to_double() / 2.0 * GANTT_ROW,
        align=Right,
      )
    }
  }
}

///|
/// Add the bar (or the milestone diamond) of a task between `left` and
/// `right` on the row centered at `y`. The task name stands inside the bar
/// when it fits and right of it otherwise.
fn add_task(
  diagram : @mermaid.Diagram,
  task : Task,
  left : Double,
  right : Double,
  y : Double,
) -> Unit {
  let tone = task.section + 1
  if task.milestone {
    let x = (left + right) / 2.0
    add_box(
      diagram,
      "",
      x~,
      y~,
      w=GANTT_BAR,
      h=GANTT_BAR,
      floor=SPACE_5,
      tone~,
      shape=Diamond,
    )
    |> ignore
    add_text(
      diagram,
      task.name,
      x + GANTT_BAR / 2.0 + SPACE_1,
      y,
      z=SPACE_5,
      align=Left,
    )
    return
  }
  // A very short task keeps a visible sliver.
  let width = @cmp.maximum(right - left, 3.0)
  let inside = text_width(task.name) + SPACE_2 <= width
  // Status as relief: done is thin, active and critical tasks are thicker
  // and stand further forward.
  let floor = (if task.active { SPACE_2 } else { 0.0 }) +
    (if task.crit { SPACE_3 } else { 0.0 })
  let thickness = (if task.done {
      SPACE_1
    } else if task.active {
      SPACE_3
    } else {
      SPACE_2
    }) +
    (if task.crit { SPACE_2 } else { 0.0 })
  add_box(
    diagram,
    if inside {
      task.name
    } else {
      ""
    },
    x=left + width / 2.0,
    y~,
    w=width,
    h=GANTT_BAR,
    floor~,
    thickness~,
    tone~,
  )
  |> ignore
  if !inside {
    add_text(
      diagram,
      task.name,
      left + width + SPACE_1,
      y,
      z=floor + thickness,
      align=Left,
    )
  }
}
