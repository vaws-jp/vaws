module pptx

pub struct Slide {
pub:
	frame_id          string
	width             f64
	height            f64
	canvas_width_emu  u32
	canvas_height_emu u32
	background        string
	shapes            []Shape
}
