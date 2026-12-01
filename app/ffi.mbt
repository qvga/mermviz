// Functions provided by `web/app.js`. They draw on the current target: the
// on-screen canvas, or an off-screen canvas between `js_begin_export` and
// `js_end_export`. All coordinates are device pixels.

///|
fn js_clear(w : Double, h : Double) -> Unit = "canvas" "clear"

///|
fn js_set_fill(color : String) -> Unit = "canvas" "set_fill"

///|
fn js_set_stroke(color : String) -> Unit = "canvas" "set_stroke"

///|
fn js_set_alpha(alpha : Double) -> Unit = "canvas" "set_alpha"

///|
fn js_set_line_width(width : Double) -> Unit = "canvas" "set_line_width"

///|
fn js_begin_path() -> Unit = "canvas" "begin_path"

///|
fn js_move_to(x : Double, y : Double) -> Unit = "canvas" "move_to"

///|
fn js_line_to(x : Double, y : Double) -> Unit = "canvas" "line_to"

///|
fn js_close_path() -> Unit = "canvas" "close_path"

///|
fn js_circle(x : Double, y : Double, radius : Double) -> Unit = "canvas" "circle"

///|
fn js_fill() -> Unit = "canvas" "fill"

///|
fn js_stroke() -> Unit = "canvas" "stroke"

///|
fn js_fill_rect(x : Double, y : Double, w : Double, h : Double) -> Unit = "canvas" "fill_rect"

///|
/// Fill with a color that runs from `from` at (`x0`, `y0`) to `to` at
/// (`x1`, `y1`). Colors are CSS colors and may have an alpha channel.
fn js_fill_linear(
  x0 : Double,
  y0 : Double,
  x1 : Double,
  y1 : Double,
  from : String,
  to : String,
) -> Unit = "canvas" "fill_linear"

///|
/// Like `js_fill_linear`, for strokes.
fn js_stroke_linear(
  x0 : Double,
  y0 : Double,
  x1 : Double,
  y1 : Double,
  from : String,
  to : String,
) -> Unit = "canvas" "stroke_linear"

///|
/// Fill with a color that runs from `from` at the center (`x`, `y`) to `to`
/// at distance `radius`.
fn js_fill_radial(
  x : Double,
  y : Double,
  radius : Double,
  from : String,
  to : String,
) -> Unit = "canvas" "fill_radial"

///|
/// Blurred copy of everything drawn from now on, in `color`, `dy` pixels
/// lower. A `blur` of 0 with a transparent color switches it off.
fn js_set_shadow(color : String, blur : Double, dy : Double) -> Unit = "canvas" "set_shadow"

///|
fn js_no_shadow() -> Unit {
  js_set_shadow("rgba(0,0,0,0)", 0.0, 0.0)
}

///|
/// Select the font. `weight` is a CSS font weight such as 500.
fn js_set_font(size : Double, weight : Int32) -> Unit = "canvas" "set_font"

///|
/// `align`: 0 = centered on x, 1 = starts at x. Text is centered on y.
fn js_fill_text(text : String, x : Double, y : Double, align : Int32) -> Unit = "canvas" "fill_text"

///|
fn js_set_transform(
  a : Double,
  b : Double,
  c : Double,
  d : Double,
  e : Double,
  f : Double,
) -> Unit = "canvas" "set_transform"

///|
fn js_reset_transform() -> Unit = "canvas" "reset_transform"

///|
/// Width of `text` at `size` pixels in the diagram font.
fn js_measure(text : String, size : Double) -> Double = "canvas" "measure"

///|
/// Draw on a new off-screen canvas of `w` x `h` pixels.
fn js_begin_export(w : Double, h : Double) -> Unit = "host" "begin_export"

///|
/// Save the off-screen canvas as a PNG file and draw on screen again.
fn js_end_export(file_name : String) -> Unit = "host" "end_export"

///|
/// Ask for one call of `frame` before the next repaint.
fn js_request_frame() -> Unit = "host" "request_frame"
