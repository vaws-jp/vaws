module controller

import os
import internal.usecase

pub fn render_markdown_file(input_path string, requested_output string, theme string) ![]string {
	source := os.read_file(input_path)!
	output_path := if requested_output != '' {
		requested_output
	} else {
		stem := os.file_name(input_path).all_before_last('.')
		os.join_path(os.dir(input_path), '${stem}.rendered.md')
	}
	prefix := os.file_name(output_path).all_before_last('.')
	rendered := usecase.render_markdown_from(source, prefix, theme, os.dir(os.abs_path(input_path)))!
	directory := os.dir(output_path)
	os.mkdir_all(directory)!
	mut paths := []string{}
	for index, name in rendered.names {
		svg_path := os.join_path(directory, name)
		os.write_file(svg_path, rendered.svgs[index])!
		paths << svg_path
	}
	os.write_file(output_path, rendered.content)!
	paths << output_path
	return paths
}
