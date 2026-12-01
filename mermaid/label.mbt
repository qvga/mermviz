///|
fn strip_pair(text : String, quote : String) -> String {
  if text.length() >= 2 &&
    text.strip_prefix(quote) is Some(rest) &&
    rest.strip_suffix(quote) is Some(inner) {
    inner.to_owned()
  } else {
    text
  }
}

///|
/// Remove HTML tags such as `<b>` while keeping a bare `<` used as text.
fn strip_tags(text : String) -> String {
  if !text.contains("<") {
    return text
  }
  let chars = text.to_array()
  let out : Array[Char] = []
  let mut i = 0
  while i < chars.length() {
    let c = chars[i]
    let next = if i + 1 < chars.length() { chars[i + 1] } else { NUL }
    if c == '<' && (next.is_ascii_alphabetic() || next == '/') {
      match chars[i:].search('>') {
        Some(offset) => {
          i += offset + 1
          continue
        }
        None => ()
      }
    }
    out.push(c)
    i += 1
  }
  String::from_array(out)
}

///|
/// Decode Mermaid entity codes: `#quot;`, `#amp;` and numeric `#35;`.
fn decode_entities(text : String) -> String {
  if !text.contains("#") && !text.contains("&") {
    return text
  }
  let chars = text.to_array()
  let out : Array[Char] = []
  let mut i = 0
  while i < chars.length() {
    if (chars[i] == '#' || chars[i] == '&') &&
      chars[i + 1:].search(';') is Some(offset) &&
      offset > 0 &&
      offset <= 8 {
      let name = String::from_array(chars[i + 1:i + 1 + offset])
      let decoded : Char? = match name {
        "quot" => Some('"')
        "amp" => Some('&')
        "lt" => Some('<')
        "gt" => Some('>')
        "nbsp" => Some(' ')
        _ =>
          match parse_int(name.trim_start(chars="#")) {
            Some(code) => code.to_char()
            None => None
          }
      }
      if decoded is Some(c) {
        out.push(c)
        i += offset + 2
        continue
      }
    }
    out.push(chars[i])
    i += 1
  }
  String::from_array(out)
}

///|
/// Turn the raw text between shape brackets (or link bars) into display text:
/// quotes are removed, `<br>` becomes a line break, other tags are dropped.
pub fn clean_label(raw : String) -> String {
  let trimmed = raw.trim(chars=" \t").to_owned()
  let unquoted = strip_pair(trimmed, "\"")
  let plain = strip_pair(unquoted, "`")
  let is_markdown = plain != unquoted
  let with_breaks = if plain.contains("<") || plain.contains("\\") {
    ["<br/>", "<br />", "<br>", "<BR>", "<BR/>", "\\n"].fold(init=plain, (
      text,
      br,
    ) => text.replace_all(old=br, new="\n"))
  } else {
    plain
  }
  let text = decode_entities(strip_tags(with_breaks))
  let text = if is_markdown { text.replace_all(old="**", new="") } else { text }
  if !text.contains("\n") {
    return text.trim(chars=" \t").to_owned()
  }
  text
  .split("\n")
  .map(line => line.trim(chars=" \t").to_owned())
  .collect()
  .join("\n")
}
