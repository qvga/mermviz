///|
/// Colors of one node or link tone.
priv struct Tone {
  /// The face runs from `fill` at its upper edge to `fill_to` at its lower
  /// edge.
  fill : Color
  fill_to : Color
  stroke : Color
  text : Color
}

///|
priv struct Theme {
  dark : Bool
  background : Color
  background_css : String
  /// Titles and labels that are drawn on the background.
  text : Color
  /// Links without a tone.
  line : Color
  /// Cached note tone.
  note_tone : Tone
  /// Cached palette tones by non-negative index.
  tone_cache : Array[Tone?]
}

///|
/// Hue turn between the upper and the lower edge of a face, in radians
/// (the golden angle divided by PHI^3, about 32 degrees). The same turn for
/// every tone keeps the tones equally strong.
const HUE_DRIFT : Double = 0.5665

///|
/// Hue of tone 0, in degrees. Every next tone turns by the golden angle.
const BASE_HUE : Double = 265.0

///|
fn Theme::Theme(dark : Bool) -> Theme {
  let hue = BASE_HUE * @math.PI / 180.0
  let note_hue = 95.0 * @math.PI / 180.0
  let (background, text, line, note_tone) = if dark {
    (
      oklch(0.155, 0.022, hue),
      oklch(0.94, 0.012, hue),
      oklch(0.72, 0.035, hue),
      Tone::{
        fill: oklch(0.5, 0.1, note_hue),
        fill_to: oklch(0.34, 0.075, note_hue - HUE_DRIFT),
        stroke: oklch(0.85, 0.14, note_hue),
        text: oklch(0.96, 0.02, note_hue),
      },
    )
  } else {
    (
      oklch(0.975, 0.006, hue),
      oklch(0.27, 0.02, hue),
      oklch(0.48, 0.03, hue),
      Tone::{
        fill: oklch(0.975, 0.06, note_hue),
        fill_to: oklch(0.91, 0.11, note_hue - HUE_DRIFT),
        stroke: oklch(0.62, 0.14, note_hue),
        text: oklch(0.27, 0.04, note_hue),
      },
    )
  }
  {
    dark,
    background,
    background_css: background.css(),
    text,
    line,
    note_tone,
    tone_cache: [],
  }
}

///|
/// Colors of palette entry `index`. The hue advances by the golden angle
/// per index, so any two neighboring indices are far apart on the color
/// wheel; lightness and chroma are the same for every index.
fn Theme::tone(self : Theme, index : Int32) -> Tone {
  if index >= 0 && index < self.tone_cache.length() {
    if self.tone_cache[index] is Some(cached) {
      return cached
    }
  }
  let hue = BASE_HUE * @math.PI / 180.0 +
    index.to_double() * @layout.GOLDEN_ANGLE
  let tone : Tone = if self.dark {
    {
      fill: oklch(0.47, 0.125, hue),
      fill_to: oklch(0.27, 0.09, hue + HUE_DRIFT),
      stroke: oklch(0.82, 0.135, hue),
      text: oklch(0.975, 0.015, hue),
    }
  } else {
    {
      fill: oklch(0.985, 0.018, hue),
      fill_to: oklch(0.9, 0.075, hue + HUE_DRIFT),
      stroke: oklch(0.6, 0.165, hue),
      text: oklch(0.24, 0.05, hue),
    }
  }
  if index >= 0 && index < 256 {
    while self.tone_cache.length() <= index {
      self.tone_cache.push(None)
    }
    self.tone_cache[index] = Some(tone)
  }
  tone
}

///|
/// Colors of node `index`: its tone, or the tone of its outermost subgraph,
/// with `style` / `classDef` colors from the diagram applied on top.
fn Theme::node_tone(
  self : Theme,
  layout : @layout.Layout,
  index : Int32,
) -> Tone {
  let node = layout.diagram.nodes[index]
  let base = if node.shape is Note {
    self.note_tone
  } else if node.tone >= 0 {
    self.tone(node.tone)
  } else {
    self.tone(subgraph_tone(layout.diagram, node.subgraph))
  }
  let custom = (value : String?, fallback : Color) => {
    match value {
      Some(text) => parse_css_color(text).unwrap_or(fallback)
      None => fallback
    }
  }
  let fill = custom(node.style.fill, base.fill)
  // Text on a custom fill must stay readable.
  let readable = if node.style.fill is None {
    base.text
  } else if fill.luma() > 0.55 {
    oklch(0.25, 0.02, 0.0)
  } else {
    oklch(0.96, 0.01, 0.0)
  }
  {
    fill,
    // A custom fill keeps its color: the lower edge is only a little darker.
    fill_to: if node.style.fill is None {
      base.fill_to
    } else {
      fill.mix(black, 0.16)
    },
    stroke: custom(node.style.stroke, base.stroke),
    text: custom(node.style.color, readable),
  }
}

///|
/// Palette index of a subgraph: nodes outside subgraphs use index 0, each
/// outermost subgraph the next index.
fn subgraph_tone(diagram : @mermaid.Diagram, subgraph : Int32) -> Int32 {
  for current = subgraph {
    if current < 0 {
      break 0
    }
    if diagram.subgraphs[current].parent < 0 {
      break current + 1
    }
    continue diagram.subgraphs[current].parent
  }
}
