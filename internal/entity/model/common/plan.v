module common

pub struct Plan {
pub mut:
	id         string
	theme      string
	width      f64
	height     f64
	background string
	layers     []DrawLayer
	ops        []DrawOp
}
