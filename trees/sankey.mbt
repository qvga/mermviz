///|
/// Smallest and largest extrusion depth of a sankey node.
const SANKEY_THIN : Double = 13.0

///|
const SANKEY_THICK : Double = 89.0

///|
/// Parse a `sankey-beta` diagram: CSV lines `source,target,value`. A field
/// may be in double quotes, and `""` inside quotes is one quote character.
///
/// Every distinct name is one node, labeled with its name and its total
/// flow. The total also sets the 3D depth of the node. Links are thick, show
/// their value and have the color of their source.
pub fn parse_sankey(
  source : @mermaid.Source,
) -> @mermaid.Diagram raise @mermaid.ParseError {
  let diagram = @mermaid.Diagram("sankey")
  diagram.title = source.title
  diagram.direction = LeftRight
  let index : Map[String, Int32] = Map([])
  let inflow : Array[Double] = []
  let outflow : Array[Double] = []
  let node_of = (name : String) => {
    index.get_or_init(name, () => {
      inflow.push(0.0)
      outflow.push(0.0)
      diagram.add_node(name, tone=diagram.nodes.length())
    })
  }
  for line in source.lines {
    guard csv_fields(line) is [from_name, to_name, amount] else {
      line.error("Expected `source,target,value`, for example `Coal,Power,25`.")
    }
    guard @mermaid.parse_double(amount) is Some(value) else {
      line.error("Expected a number as the value, but found `\{amount}`.")
    }
    let from = node_of(from_name)
    let to = node_of(to_name)
    outflow[from] += value
    inflow[to] += value
    diagram.add_edge(
      from,
      to,
      label=format_amount(value),
      line=Thick,
      tone=from,
    )
  }
  let totals = inflow.mapi((node, value) => @cmp.maximum(value, outflow[node]))
  let largest = totals.fold(init=0.0, @cmp.maximum)
  for node, total in totals {
    diagram.nodes[node].label = "\{diagram.nodes[node].id}\n\{format_amount(total)}"
    diagram.nodes[node].thickness = if largest > 0.0 {
      SANKEY_THIN + (SANKEY_THICK - SANKEY_THIN) * total / largest
    } else {
      SANKEY_THIN
    }
  }
  diagram
}

///|
/// Split one CSV line into trimmed fields. Commas inside double quotes do
/// not split, and `""` inside quotes stands for one quote character.
fn csv_fields(line : @mermaid.Line) -> Array[String] raise @mermaid.ParseError {
  let chars = line.text.to_array()
  let fields : Array[String] = []
  let current : Array[Char] = []
  let mut quoted = false
  let mut i = 0
  while i < chars.length() {
    let c = chars[i]
    i += 1
    if c == '"' {
      if quoted && i < chars.length() && chars[i] == '"' {
        current.push('"')
        i += 1
      } else {
        quoted = !quoted
      }
    } else if c == ',' && !quoted {
      fields.push(trimmed(String::from_array(current)))
      current.clear()
    } else {
      current.push(c)
    }
  }
  if quoted {
    line.error("Unclosed quote: add `\"` at the end of the field.")
  }
  fields.push(trimmed(String::from_array(current)))
  fields
}

///|
/// Flow value as text: whole numbers without a fraction, other numbers with
/// at most two decimals.
fn format_amount(value : Double) -> String {
  @mermaid.format_number(value, decimals=2)
}
