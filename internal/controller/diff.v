module controller

import internal.config
import os
import internal.usecase

pub fn diff_files(before_path string, after_path string, output_prefix string, theme string) ![]string {
	before := os.read_file(before_path)!
	after := os.read_file(after_path)!
	result := usecase.diff_svg_from(before, after, theme, os.dir(os.abs_path(before_path)),
		os.dir(os.abs_path(after_path)))!
	mut prefix := output_prefix.trim_space()
	if prefix == '' {
		prefix = config.default_diff_output_prefix
	}
	if prefix.to_lower_ascii().ends_with('.svg') {
		prefix = prefix[..prefix.len - 4]
	}
	removed_path := '${prefix}-removed.svg'
	added_path := '${prefix}-added.svg'
	os.mkdir_all(os.dir(removed_path))!
	os.mkdir_all(os.dir(added_path))!
	os.write_file(removed_path, result.removed_svg)!
	os.write_file(added_path, result.added_svg)!
	return [removed_path, added_path]
}
