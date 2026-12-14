module pptx

import internal.entity.model.svg

pub struct Image {
pub:
	frame_id string
	document svg.Document
	width    f64
	height   f64
}
