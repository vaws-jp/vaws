module pptx

import internal.entity.model.common

pub struct Shape {
pub:
	name         string
	kind         string
	x            f64
	y            f64
	width        f64
	height       f64
	points       []common.Point
	closed       bool
	flip_h       bool
	flip_v       bool
	fill         string
	stroke       string
	stroke_width f64
	dash         string
	arrowhead    bool
	opacity      f64 = 1.0
	text         []string
	text_color   string
	text_align   string
	text_size    f64
	text_top     bool
	inset_left   f64
	inset_right  f64
	radius       f64
	image_svg    string
	alt_text     string
}
