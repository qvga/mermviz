///|
/// Return the Mermaid source inside the first ```` ```mermaid ```` (or `~~~mermaid`)
/// fenced block of a Markdown document. When the text has no such block it is
/// returned unchanged, so plain Mermaid source can be pasted as well.
pub fn extract_mermaid(markdown : String) -> String {
  let lines = markdown.split("\n").map(l => l.to_owned()).collect()
  let body : Array[String] = []
  let mut fence : String? = None
  for line in lines {
    let trimmed = line.trim(chars=" \t\r").to_owned()
    match fence {
      None =>
        for marker in ["```", "~~~"] {
          if trimmed.strip_prefix(marker) is Some(info) &&
            info.trim(chars=" \t`~{}.").to_owned().to_lower() == "mermaid" {
            fence = Some(marker)
          }
        }
      Some(marker) => {
        if trimmed.has_prefix(marker) {
          return body.join("\n")
        }
        body.push(line)
      }
    }
  }
  // An unterminated fence still counts: use what follows the opening line.
  if fence is Some(_) {
    body.join("\n")
  } else {
    markdown
  }
}
