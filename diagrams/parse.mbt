///|
/// Parse pasted text into a diagram scene.
///
/// The text is either Mermaid source or Markdown that contains a
/// ```` ```mermaid ```` block. The first word of the source selects the
/// diagram type.
pub fn parse(text : String) -> @mermaid.Diagram raise @mermaid.ParseError {
  let source = @mermaid.Source::read(@mermaid.extract_mermaid(text))
  match source.keyword {
    "graph" | "flowchart" | "flowchart-elk" => @mermaid.parse_flowchart(source)
    "sequenceDiagram" => @uml.parse_sequence(source)
    "stateDiagram" | "stateDiagram-v2" => @uml.parse_state(source)
    "classDiagram" | "classDiagram-v2" => @uml.parse_class(source)
    "erDiagram" => @uml.parse_er(source)
    "requirementDiagram" => @uml.parse_requirement(source)
    "C4Context"
    | "C4Container"
    | "C4Component"
    | "C4Dynamic"
    | "C4Deployment" => @uml.parse_c4(source)
    "mindmap" => @trees.parse_mindmap(source)
    "timeline" => @trees.parse_timeline(source)
    "journey" => @trees.parse_journey(source)
    "kanban" => @trees.parse_kanban(source)
    "gitGraph" => @trees.parse_git_graph(source)
    "block" | "block-beta" => @trees.parse_block(source)
    "architecture" | "architecture-beta" => @trees.parse_architecture(source)
    "sankey" | "sankey-beta" => @trees.parse_sankey(source)
    "pie" => @charts.parse_pie(source)
    "xychart" | "xychart-beta" => @charts.parse_xychart(source)
    "quadrantChart" => @charts.parse_quadrant(source)
    "gantt" => @charts.parse_gantt(source)
    "radar" | "radar-beta" => @charts.parse_radar(source)
    "packet" | "packet-beta" => @charts.parse_packet(source)
    "treemap" | "treemap-beta" => @charts.parse_treemap(source)
    other =>
      source.header.error(
        "Unknown diagram type `\{other}`. Supported: flowchart, sequenceDiagram, classDiagram, stateDiagram, erDiagram, gantt, pie, journey, gitGraph, mindmap, timeline, quadrantChart, requirementDiagram, C4, sankey, xychart, block, packet, kanban, architecture, radar, treemap.",
      )
  }
}
