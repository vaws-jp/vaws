module usecase

struct MARKDOWN_CONTEXT {
mut:
	current_line   string
	inside_diagram bool
	output_lines   []string
	xml_lines      []string
	names          []string
	svgs           []string
	prefix         string
	theme          string
	base_dir       string
}
