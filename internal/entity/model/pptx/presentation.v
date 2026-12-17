module pptx

pub struct Presentation {
pub:
	slides           []Slide
	slide_width_emu  u32
	slide_height_emu u32
	fixed_paper_size bool
}
