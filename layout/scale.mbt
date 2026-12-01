///|
/// Golden ratio. Every length, type size and angle below is derived from it.
pub const PHI : Double = 1.618033988749895

///|
/// Golden angle in radians (about 137.5 degrees): the turn that divides a
/// circle in the golden ratio. Stepping by it never repeats a direction.
pub const GOLDEN_ANGLE : Double = 2.399963229728653

///|
/// Spacing scale: `UNIT * PHI^n`, rounded. Each step is the sum of the two
/// steps before it (8, 13, 21, 34, 55, 89).
pub const SPACE_1 : Double = 8.0

///|
pub const SPACE_2 : Double = 13.0

///|
pub const SPACE_3 : Double = 21.0

///|
pub const SPACE_4 : Double = 34.0

///|
pub const SPACE_5 : Double = 55.0

///|
pub const SPACE_6 : Double = 89.0

///|
/// Type scale in steps of sqrt(PHI): 13, 16.5, 21.
pub const FONT_SMALL : Double = 13.0

///|
pub const FONT_NODE : Double = 16.5

///|
pub const FONT_TITLE : Double = 21.0

///|
/// Distance between baselines for text of `font_size`: PHI^2 times the
/// x-height, with the x-height taken as 0.52 em. (PHI times the x-height
/// would be 0.84 em, which makes ascenders and descenders collide.)
pub fn line_height(font_size : Double) -> Double {
  font_size * 0.52 * PHI * PHI
}

///|
/// Extrusion depth of a node in the 3D view.
pub const NODE_THICKNESS : Double = 13.0
