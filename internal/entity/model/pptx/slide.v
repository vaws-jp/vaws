module pptx

pub struct Slide {
pub:
	frame_id   string
	width      f64
	height     f64
	background string
	shapes     []Shape
}
