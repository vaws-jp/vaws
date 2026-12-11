module entity

pub struct MarkdownRequest {
pub:
	input_path       string
	requested_output string
	source           string
	prefix           string
	theme            string
	base_dir         string
pub mut:
	current_line   string
	inside_diagram bool
	output_lines   []string
	xml_lines      []string
	names          []string
	svgs           []string
}
