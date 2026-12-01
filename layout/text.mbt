///|
/// Width of one line of text at a font size, in diagram units.
pub type Measure = (String, Double) -> Double

///|
/// Line that is drawn as a horizontal rule inside a node.
pub const RULE : String = "---"

///|
/// Size of a block of text lines.
fn text_block(
  lines : Array[String],
  font_size : Double,
  measure : Measure,
) -> Point {
  let width = lines.fold(init=0.0, (widest, line) => {
    if line == RULE {
      widest
    } else {
      @cmp.maximum(widest, measure(line, font_size))
    }
  })
  { x: width, y: lines.length().to_double() * line_height(font_size), }
}

///|
/// Break `words` into lines that are at most `limit` wide where possible.
fn wrap_words(
  words : Array[String],
  limit : Double,
  font_size : Double,
  measure : Measure,
) -> Array[String] {
  let lines : Array[String] = []
  let mut current = ""
  for word in words {
    let candidate = if current == "" { word } else { current + " " + word }
    if current != "" && measure(candidate, font_size) > limit {
      lines.push(current)
      current = word
    } else {
      current = candidate
    }
  }
  lines.push(current)
  lines
}

///|
/// Lines of a node label. A long single-line label is wrapped into the
/// number of lines that brings the node closest to the golden aspect.
fn label_lines(
  label : String,
  font_size : Double,
  measure : Measure,
) -> Array[String] {
  let explicit = label.split("\n").map(line => line.to_owned()).collect()
  let words = label.split(" ").map(word => word.to_owned()).collect()
  let width = measure(label, font_size)
  if explicit.length() > 1 || words.length() < 2 || width <= 2.0 * SPACE_6 {
    return explicit
  }
  let mut best = explicit
  let mut best_error = @double.infinity
  for line_count in 1..<=6 {
    let lines = wrap_words(
      words,
      width / line_count.to_double() * 1.1,
      font_size,
      measure,
    )
    let block = text_block(lines, font_size, measure)
    let aspect = (block.x + 2.0 * SPACE_3) / (block.y + 2.0 * SPACE_2)
    let error = @math.ln(aspect / PHI).abs()
    if error < best_error {
      best = lines
      best_error = error
    }
  }
  best
}
