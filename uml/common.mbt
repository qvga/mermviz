///|
using @mermaid {trimmed, split_word, is_name_char}

///|
/// Split `head : tail` at the first colon that is outside quotes. The style
/// class marker `:::` is not a separator. Both parts are trimmed.
fn split_colon(text : String) -> (String, String?) {
  let len = text.length()
  let mut quoted = false
  let mut i = 0
  while i < len {
    let ch = text[i]
    if ch == '"' {
      quoted = !quoted
    } else if ch == ':' && !quoted {
      if i + 2 < len && text[i + 1] == ':' && text[i + 2] == ':' {
        i += 2
      } else {
        return (trimmed(text[:i]), Some(trimmed(text[i + 1:])))
      }
    }
    i += 1
  }
  (trimmed(text), None)
}

///|
/// Remove a style class suffix: `Name:::highlight` becomes `Name`.
fn strip_css_class(text : String) -> String {
  match text.find(":::") {
    Some(at) => trimmed(text[:at])
    None => trimmed(text)
  }
}

///|
/// Split `text` at whitespace. A `"quoted part"` stays in one token and keeps
/// its quotes.
fn split_tokens(text : String) -> Array[String] {
  let tokens : Array[String] = []
  let current = StringBuilder()
  let mut quoted = false
  for c in text {
    if c == '"' {
      quoted = !quoted
    }
    if (c == ' ' || c == '\t') && !quoted {
      if !current.is_empty() {
        tokens.push(current.to_string())
        current.reset()
      }
    } else {
      current.write_char(c)
    }
  }
  if !current.is_empty() {
    tokens.push(current.to_string())
  }
  tokens
}

///|
/// Read a leading `"quoted text"`. Returns the text between the quotes and
/// the trimmed remainder, or `None` when `text` does not start with a closed
/// quote.
fn take_quoted(text : String) -> (String, String)? {
  guard text.strip_prefix("\"") is Some(rest) && rest.find("\"") is Some(close) else {
    return None
  }
  Some((rest[:close].to_owned(), trimmed(rest[close + 1:])))
}

///|
/// Break `text` into lines of at most `limit` characters where words allow
/// it. Line breaks that are already in the text are kept.
fn wrap_text(text : String, limit : Int32) -> String {
  let lines : Array[String] = []
  for paragraph in text.split("\n") {
    let mut current = ""
    for word in paragraph.split(" ") {
      if current == "" {
        current = word.to_owned()
      } else if current.length() + 1 + word.length() > limit {
        lines.push(current)
        current = word.to_owned()
      } else {
        current = "\{current} \{word}"
      }
    }
    lines.push(current)
  }
  lines.join("\n")
}

///|
/// Body lines without the accessibility statements `accTitle: ...`,
/// `accDescr: ...` and the multi-line `accDescr { ... }` block.
fn body_lines(source : @mermaid.Source) -> Array[@mermaid.Line] {
  source.body_lines()
}

///|
/// Line to report when the source ends inside an open block.
fn last_line(source : @mermaid.Source) -> @mermaid.Line {
  source.lines.last().unwrap_or(source.header)
}

///|
/// Handle the argument of a `direction TB|TD|BT|LR|RL` statement.
fn apply_direction(
  diagram : @mermaid.Diagram,
  line : @mermaid.Line,
  word : String,
) -> Unit raise @mermaid.ParseError {
  diagram.direction = match word {
    "TB" | "TD" => TopDown
    "BT" => BottomUp
    "LR" => LeftRight
    "RL" => RightLeft
    _ => line.error("Unknown direction `\{word}`. Use TB, BT, LR or RL.")
  }
}
