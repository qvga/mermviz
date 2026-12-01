///|
/// Position inside one statement, kept as code points so that non-ASCII
/// labels are scanned one character at a time.
priv struct Cursor {
  chars : Array[Char]
  mut pos : Int32
}

///|
const NUL : Char = '\u{0}'

///|
fn Cursor::peek(self : Cursor, offset~ : Int32 = 0) -> Char {
  let i = self.pos + offset
  if i >= 0 && i < self.chars.length() {
    self.chars[i]
  } else {
    NUL
  }
}

///|
fn Cursor::at_end(self : Cursor) -> Bool {
  self.pos >= self.chars.length()
}

///|
fn is_space(c : Char) -> Bool {
  c == ' ' || c == '\t' || c == '\r'
}

///|
fn Cursor::skip_ws(self : Cursor) -> Unit {
  while is_space(self.peek()) {
    self.pos += 1
  }
}

///|
fn Cursor::starts_with(self : Cursor, text : String, at~ : Int32 = -1) -> Bool {
  let base = if at < 0 { self.pos } else { at }
  let expected = text.to_array()
  if base + expected.length() > self.chars.length() {
    return false
  }
  for i, c in expected {
    if self.chars[base + i] != c {
      return false
    }
  }
  true
}

///|
/// Consume a run of `c` and return how many characters it had.
fn Cursor::count_run(self : Cursor, c : Char) -> Int32 {
  let start = self.pos
  while self.peek() == c {
    self.pos += 1
  }
  self.pos - start
}

///|
fn Cursor::slice(self : Cursor, start : Int32, end : Int32) -> String {
  String::from_array(self.chars[start:end])
}

///|
/// Consume text up to `delimiter` and the delimiter itself.
/// Returns `None` and leaves the position unchanged when it is missing.
fn Cursor::take_until(self : Cursor, delimiter : String) -> String? {
  for i in self.pos..<self.chars.length() {
    if self.starts_with(delimiter, at=i) {
      let text = self.slice(self.pos, i)
      self.pos = i + delimiter.to_array().length()
      return Some(text)
    }
  }
  None
}

///|
/// Everything from the current position to the end of the statement.
fn Cursor::rest(self : Cursor) -> String {
  self.slice(self.pos, self.chars.length())
}
