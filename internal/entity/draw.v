module entity

pub struct DrawOp {
pub mut:
	kind           string
	id             string
	endpoint_alias string
	label          string
	x              f64
	y              f64
	x2             f64
	y2             f64
	points         []Point
	width          f64
	height         f64
	offset_x       f64
	offset_y       f64
	fill           string
	stroke         string
	style          string
	arrowhead      bool
	stroke_width   f64
	icon_size      f64
	icon_data      string
	text_color     string
	font_size      f64
	radius         f64
}
