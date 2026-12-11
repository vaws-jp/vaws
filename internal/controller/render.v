module controller

import os
import internal.usecase

pub fn render_file(input_path string, output_path string, combine_frames bool, theme string) ![]string {
	source := os.read_file(input_path)!
	artifacts := usecase.render_svgs_from(source, combine_frames, theme, os.dir(os.abs_path(input_path)))!
	mut written_paths := []string{}
	if output_path == '-' {
		for artifact in artifacts {
			print(artifact.content)
		}
		return ['-']
	}
	for index, artifact in artifacts {
		path := if artifacts.len == 1 {
			output_path
		} else {
			frame_output_path(output_path, artifact.frame_id, index)
		}
		os.write_file(path, artifact.content)!
		written_paths << path
	}
	return written_paths
}

pub fn validate_file(input_path string, theme string) ! {
	source := os.read_file(input_path)!
	usecase.validate_from(source, theme, os.dir(os.abs_path(input_path)))!
}
