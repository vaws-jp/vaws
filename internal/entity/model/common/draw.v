module common

pub struct DrawOp {
pub mut:
	kind           string
	id             string
	layer_id       string
	z_index        int
	visible        bool = true
	opacity        f64  = 1.0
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
	stack_step     f64
	style          string
	arrowhead      bool
	stroke_width   f64
	icon_size      f64
	icon_data      string
	text_color     string
	text_align     string
	font_size      f64
	radius         f64
}
