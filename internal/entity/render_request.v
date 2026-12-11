module entity

pub struct RenderRequest {
pub:
	input_path     string
	output_path    string
	source         string
	document       Document
	base_dir       string
	theme          string
	combine_frames bool
}
