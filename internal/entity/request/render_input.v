module request

import internal.entity.model.ast

pub struct RenderInput {
pub:
	input_path     string
	output_path    string
	source         string
	document       ast.ParsedDocument
	base_dir       string
	theme          string
	output_format  string
	combine_frames bool
	debug          bool
	debug_override bool
	paper_size     string
	orientation    string
	width          string
	height         string
}
