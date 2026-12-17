module common

pub struct Plan {
pub mut:
	id           string
	theme        string
	width        f64
	height       f64
	frame_x      f64
	frame_y      f64
	frame_width  f64
	frame_height f64
	paper_size   string
	orientation  string
	background   string
	layers       []DrawLayer
	ops          []DrawOp
}
