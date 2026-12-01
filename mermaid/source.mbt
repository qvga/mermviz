///|
/// One meaningful line of diagram source.
#derive(Debug)
pub(all) struct Line {
  /// 1-based line number in the text that was parsed.
  number : Int32
  /// Width of the leading whitespace; a tab counts as 4.
  indent : Int32
  /// The line without leading and trailing whitespace.
  text : String
}

///|
pub fn[T] Line::error(self : Line, message : String) -> T raise ParseError {
  raise ParseError(line=self.number, message~)
}

///|
/// Diagram source split into its header and body lines. Front matter,
/// `%%` comments, `%%{...}%%` directives and blank lines are removed.
#derive(Debug)
pub(all) struct Source {
  /// First word of the header line, for example `graph` or `sequenceDiagram`.
  keyword : String
  /// Remainder of the header line, for example `TD` or `title Pets`.
  header : Line
  /// `title` from the front matter, or an empty string.
  title : String
  lines : Array[Line]
}

///|
/// Remove leading and trailing spaces and tabs.
pub fn trimmed(text : StringView) -> String {
  text.trim(chars=" \t").to_owned()
}

///|
/// Split `text` into its first word and the trimmed remainder.
pub fn split_word(text : String) -> (String, String) {
  match text.find_by(c => c == ' ' || c == '\t') {
    Some(end) => (text[:end].to_owned(), trimmed(text[end:]))
    None => (text, "")
  }
}

///|
/// True for a character that can be part of an identifier: a letter, a digit,
/// `_` or any non-ASCII character.
pub fn is_name_char(c : Char) -> Bool {
  c.is_ascii_alphabetic() || c.is_ascii_digit() || c == '_' || c.to_int() > 127
}

///|
/// Body lines without accessibility statements (`accTitle: ...`,
/// `accDescr: ...`, and multi-line `accDescr { ... }` blocks).
pub fn Source::body_lines(self : Source) -> Array[Line] {
  let lines : Array[Line] = []
  let mut in_description = false
  for line in self.lines {
    if in_description {
      in_description = !line.text.contains("}")
    } else if line.text.has_prefix("accTitle") ||
      line.text.has_prefix("accDescr") {
      in_description = line.text.contains("{") && !line.text.contains("}")
    } else {
      lines.push(line)
    }
  }
  lines
}

///|
pub fn Source::read(text : String) -> Source raise ParseError {
  let lines : Array[Line] = []
  let mut title = ""
  let mut in_front_matter = false
  let mut number = 0
  for raw in text.split("\n") {
    number += 1
    let mut indent = 0
    for c in raw {
      if c == ' ' {
        indent += 1
      } else if c == '\t' {
        indent += 4
      } else {
        break
      }
    }
    let line = Line::{
      number,
      indent,
      text: raw.trim(chars=" \t\r").to_owned(),
    }
    if in_front_matter {
      in_front_matter = line.text != "---"
      if line.text.strip_prefix("title:") is Some(value) {
        title = clean_label(value.to_owned())
      }
    } else if line.text == "---" && lines.is_empty() {
      in_front_matter = true
    } else if line.text != "" && !line.text.has_prefix("%%") {
      lines.push(line)
    }
  }
  guard lines.length() > 0 else {
    raise ParseError(
      line=0,
      message="No diagram found. Start with a diagram type such as `flowchart TD`, `sequenceDiagram` or `pie`.",
    )
  }
  let first = lines[0]
  let cur = Cursor::{ chars: first.text.to_array(), pos: 0, }
  let keyword = cur.take_word()
  // `pie title Pets` and `graph TD; A-->B` keep text after the keyword.
  let keyword = match keyword.find(":") {
    Some(colon) if colon > 0 => {
      cur.pos = colon
      keyword[:colon].to_owned()
    }
    _ => keyword
  }
  cur.skip_ws()
  {
    keyword,
    header: { ..first, text: cur.rest(), },
    title,
    lines: lines[1:].to_owned(),
  }
}

///|
/// Approximate width of one line of text, for parsers that place nodes
/// themselves. The layout measures labels exactly when it sizes nodes.
pub fn estimate_text_width(text : String, font_size : Double) -> Double {
  let mut width = 0.0
  for c in text {
    width += if c.to_int() > 0x2E80 {
      1.0
    } else {
      match c {
        'i'
        | 'l'
        | 'j'
        | 't'
        | 'f'
        | '.'
        | ','
        | ':'
        | ';'
        | '|'
        | '!'
        | '\''
        | '('
        | ')'
        | '['
        | ']'
        | ' ' => 0.3
        'm' | 'w' => 0.7
        _ => if c.is_ascii_uppercase() { 0.7 } else { 0.55 }
      }
    }
  }
  width * font_size
}

///|
/// Format `value` for diagram labels with at most `decimals` fractional digits
/// and no trailing zeros.
pub fn format_number(value : Double, decimals~ : Int32 = 6) -> String {
  if value.abs() >= 1.0e12 {
    return value.round().to_int64().to_string()
  }
  let mut scale = 1L
  for _ in 0..<decimals {
    scale *= 10L
  }
  let scaled = (value.abs() * scale.to_double()).round().to_int64()
  if scaled == 0L {
    return "0"
  }
  let sign = if value < 0.0 { "-" } else { "" }
  let whole = scaled / scale
  let mut frac = scaled % scale
  if frac == 0L {
    return "\{sign}\{whole}"
  }
  let mut digits = decimals
  while frac % 10L == 0L {
    frac /= 10L
    digits -= 1
  }
  let frac_str = frac.to_string()
  let pad = digits - frac_str.length()
  let sb = StringBuilder()
  sb.write_string(sign)
  sb.write_string(whole.to_string())
  sb.write_char('.')
  for _ in 0..<pad {
    sb.write_char('0')
  }
  sb.write_string(frac_str)
  sb.to_string()
}

///|
/// Parse a signed integer in `radix` (10 or 16). Returns `None` on invalid input.
pub fn parse_int(text : StringView, radix~ : Int32 = 10) -> Int32? {
  let len = text.length()
  if len == 0 {
    return None
  }
  let mut i = 0
  let mut neg = false
  if text[0] == '-' {
    neg = true
    i = 1
  } else if text[0] == '+' {
    i = 1
  }
  if i >= len {
    return None
  }
  let r = radix.to_int64()
  let mut acc = 0L
  while i < len {
    let ch = text[i]
    let digit : Int32 = if ch >= '0' && ch <= '9' {
      ch.to_int() - '0'.to_int()
    } else if radix == 16 && ch >= 'a' && ch <= 'f' {
      ch.to_int() - 'a'.to_int() + 10
    } else if radix == 16 && ch >= 'A' && ch <= 'F' {
      ch.to_int() - 'A'.to_int() + 10
    } else {
      return None
    }
    acc = acc * r + digit.to_int64()
    if acc > 2147483648L {
      return None
    }
    i += 1
  }
  if neg {
    Some((-acc).to_int())
  } else if acc > 2147483647L {
    None
  } else {
    Some(acc.to_int())
  }
}

///|
/// Parse a finite decimal number (`[+-]?digits(.digits)?([eE][+-]?digits)?`).
/// Returns `None` on invalid or non-finite input.
pub fn parse_double(text : StringView) -> Double? {
  let len = text.length()
  if len == 0 {
    return None
  }
  let mut i = 0
  let mut neg = false
  if text[0] == '-' {
    neg = true
    i = 1
  } else if text[0] == '+' {
    i = 1
  }
  let mut mantissa = 0.0
  let mut digits = 0
  let mut exp_adjust = 0
  while i < len && text[i] >= '0' && text[i] <= '9' {
    let d = (text[i].to_int() - '0'.to_int()).to_double()
    if digits < 18 {
      mantissa = mantissa * 10.0 + d
    } else {
      exp_adjust += 1
    }
    digits += 1
    i += 1
  }
  if i < len && text[i] == '.' {
    i += 1
    while i < len && text[i] >= '0' && text[i] <= '9' {
      let d = (text[i].to_int() - '0'.to_int()).to_double()
      if digits < 18 {
        mantissa = mantissa * 10.0 + d
        exp_adjust -= 1
      }
      digits += 1
      i += 1
    }
  }
  if digits == 0 {
    return None
  }
  let mut exp = 0
  if i < len && (text[i] == 'e' || text[i] == 'E') {
    i += 1
    let mut exp_neg = false
    if i < len && text[i] == '-' {
      exp_neg = true
      i += 1
    } else if i < len && text[i] == '+' {
      i += 1
    }
    let exp_start = i
    while i < len && text[i] >= '0' && text[i] <= '9' {
      if exp < 1000 {
        exp = exp * 10 + (text[i].to_int() - '0'.to_int())
      }
      i += 1
    }
    if i == exp_start {
      return None
    }
    if exp_neg {
      exp = -exp
    }
  }
  if i != len {
    return None
  }
  let total_exp = exp + exp_adjust
  let mut scale = 1.0
  let mut base = 10.0
  let mut n = if total_exp < 0 { -total_exp } else { total_exp }
  while n > 0 {
    if (n & 1) != 0 {
      scale *= base
    }
    base *= base
    n = n >> 1
  }
  let result = if total_exp < 0 { mantissa / scale } else { mantissa * scale }
  let signed = if neg { -result } else { result }
  if signed.is_nan() || signed.is_inf() {
    None
  } else {
    Some(signed)
  }
}
