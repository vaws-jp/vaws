module command

import cli
import flag
import internal.config
import internal.controller

fn execute_render(cmd cli.Command) ! {
	if command_requested_help(cmd) {
		return
	}
	mut parser := new_flag_parser(cmd.args, 'vaws render', 'Render an XML diagram to SVG.',
		'<input.xml> [--format svg] [-o output.svg] [--theme light|dark] [--combine-frames]')
	parser.limit_free_args_to_exactly(1)!
	format := parser.string('format', 0, config.default_output_format, 'Output format.',
		flag.FlagConfig{})
	output := parser.string('output', `o`, config.default_render_output_path, 'Output path.',
		flag.FlagConfig{})
	theme := parser.string('theme', 0, config.default_theme_name, 'Color theme.', flag.FlagConfig{})
	combine_frames := parser.bool('combine-frames', 0, false, 'Combine frames into one SVG.',
		flag.FlagConfig{})
	args := parser.finalize() or {
		return error('usage: vaws render <input.xml> [options]; ${err.msg()}')
	}
	normalized_format := format.to_lower_ascii()
	if normalized_format != config.default_output_format {
		return error('format ${normalized_format} is not implemented yet; use --format ${config.default_output_format}')
	}
	paths := controller.render_file(args[0], output, combine_frames, theme.to_lower_ascii())!
	for path in paths {
		if path != '-' {
			println('wrote ${path}')
		}
	}
}

fn execute_render_markdown(cmd cli.Command) ! {
	if command_requested_help(cmd) {
		return
	}
	mut parser := new_flag_parser(cmd.args, 'vaws render markdown', 'Render fenced XML diagrams in Markdown.',
		'<input.md> [-o output.md] [--theme light|dark]')
	parser.limit_free_args_to_exactly(1)!
	output := parser.string('output', `o`, config.default_markdown_output_path, 'Output Markdown path.',
		flag.FlagConfig{})
	theme := parser.string('theme', 0, config.default_theme_name, 'Color theme.', flag.FlagConfig{})
	args := parser.finalize() or {
		return error('usage: vaws render markdown <input.md> [options]; ${err.msg()}')
	}
	paths := controller.render_markdown_file(args[0], output, theme.to_lower_ascii())!
	for path in paths {
		println('wrote ${path}')
	}
}
