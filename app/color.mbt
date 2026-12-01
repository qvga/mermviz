///|
/// sRGB color with channels from 0 to 1.
priv struct Color {
  r : Double
  g : Double
  b : Double
}

///|
fn clamp(value : Double, low : Double, high : Double) -> Double {
  @cmp.maximum(low, @cmp.minimum(high, value))
}

///|
/// Color from OKLCH: perceptual lightness (0..1), chroma and hue in radians.
/// Colors with equal lightness and chroma have the same visual weight,
/// which plain HSL does not give. Out-of-gamut results are clipped.
fn oklch(lightness : Double, chroma : Double, hue : Double) -> Color {
  let a = chroma * @math.cos(hue)
  let b = chroma * @math.sin(hue)
  let cube = (x : Double) => x * x * x
  let l = cube(lightness + 0.3963377774 * a + 0.2158037573 * b)
  let m = cube(lightness - 0.1055613458 * a - 0.0638541728 * b)
  let s = cube(lightness - 0.0894841775 * a - 1.2914855480 * b)
  let gamma = (linear : Double) => {
    let x = clamp(linear, 0.0, 1.0)
    if x <= 0.0031308 {
      12.92 * x
    } else {
      1.055 * @math.pow(x, 1.0 / 2.4) - 0.055
    }
  }
  {
    r: gamma(4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s),
    g: gamma(-1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s),
    b: gamma(-0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s),
  }
}

///|
fn Color::mix(self : Color, other : Color, amount : Double) -> Color {
  let t = clamp(amount, 0.0, 1.0)
  {
    r: self.r + (other.r - self.r) * t,
    g: self.g + (other.g - self.g) * t,
    b: self.b + (other.b - self.b) * t,
  }
}

///|
/// Perceived brightness from 0 (black) to 1 (white).
fn Color::luma(self : Color) -> Double {
  0.2126 * self.r + 0.7152 * self.g + 0.0722 * self.b
}

///|
fn Color::css(self : Color) -> String {
  let channel = (value : Double) => {
    (clamp(value, 0.0, 1.0) * 255.0).round().to_int()
  }
  "rgb(\{channel(self.r)},\{channel(self.g)},\{channel(self.b)})"
}

///|
/// CSS color with `alpha` from 0 (transparent) to 1.
fn Color::css_alpha(self : Color, alpha : Double) -> String {
  let channel = (value : Double) => {
    (clamp(value, 0.0, 1.0) * 255.0).round().to_int()
  }
  let alpha = (clamp(alpha, 0.0, 1.0) * 1000.0).round() / 1000.0
  "rgba(\{channel(self.r)},\{channel(self.g)},\{channel(self.b)},\{alpha})"
}

///|
let black : Color = { r: 0.0, g: 0.0, b: 0.0, }

///|
let white : Color = { r: 1.0, g: 1.0, b: 1.0, }

///|
fn named_color(name : String) -> Int32? {
  match name {
    "white" => Some(0xffffff)
    "black" => Some(0x000000)
    "red" => Some(0xff0000)
    "green" => Some(0x008000)
    "blue" => Some(0x0000ff)
    "yellow" => Some(0xffff00)
    "orange" => Some(0xffa500)
    "purple" => Some(0x800080)
    "pink" => Some(0xffc0cb)
    "gray" | "grey" => Some(0x808080)
    "lightgray" | "lightgrey" => Some(0xd3d3d3)
    "lightblue" => Some(0xadd8e6)
    "lightgreen" => Some(0x90ee90)
    "lightyellow" => Some(0xffffe0)
    "cyan" => Some(0x00ffff)
    "magenta" => Some(0xff00ff)
    "brown" => Some(0xa52a2a)
    "teal" => Some(0x008080)
    "navy" => Some(0x000080)
    _ => None
  }
}

///|
fn color_from_rgb24(value : Int32) -> Color {
  let channel = (shift : Int32) => ((value >> shift) & 0xff).to_double() / 255.0
  { r: channel(16), g: channel(8), b: channel(0), }
}

///|
/// Parse the CSS colors that diagrams use in `style` and `classDef`:
/// `#rgb`, `#rrggbb`, `#rrggbbaa`, `rgb(r, g, b)`, `rgba(...)` and common
/// names. Returns `None` for anything else.
fn parse_css_color(text : String) -> Color? {
  let value = text.trim(chars=" \t").to_owned().to_lower()
  if value.strip_prefix("#") is Some(hex) {
    let len = hex.length()
    if len == 3 || len == 4 {
      return match @mermaid.parse_int(hex[:3], radix=16) {
        Some(v) => {
          let r = ((v >> 8) & 0xf) * 17
          let g = ((v >> 4) & 0xf) * 17
          let b = (v & 0xf) * 17
          Some(color_from_rgb24((r << 16) | (g << 8) | b))
        }
        None => None
      }
    }
    if len == 6 || len == 8 {
      return @mermaid.parse_int(hex[:6], radix=16).map(color_from_rgb24)
    }
    return None
  }
  if value.has_prefix("rgb") &&
    value.find("(") is Some(open) &&
    value.find(")") is Some(close) &&
    close > open {
    let mut r = -1
    let mut g = -1
    let mut b = -1
    let mut count = 0
    for part in value[open + 1:close].split(",") {
      if count < 3 {
        let ch = @mermaid.parse_int(part.trim(chars=" ")).unwrap_or(-1)
        if count == 0 {
          r = ch
        } else if count == 1 {
          g = ch
        } else {
          b = ch
        }
      }
      count += 1
    }
    if count >= 3 && r >= 0 && g >= 0 && b >= 0 {
      return Some({
        r: r.to_double() / 255.0,
        g: g.to_double() / 255.0,
        b: b.to_double() / 255.0,
      })
    }
    return None
  }
  named_color(value).map(color_from_rgb24)
}
