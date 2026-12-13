module command

import cli
import flag
import internal.config
import internal.controller
import internal.entity.request

fn execute_render(cmd cli.Command, cfg config.Configuration) ! {
	if command_requested_help(cmd, cfg) {
		return
	}
	logger := cfg.logger()
	logger.info('ICRER0001', cmd.args.join(' '))
	mut parser := init_flag_parser(cmd.args, 'vaws render', 'Render an XML diagram to SVG.',
		'<input.xml> [--format svg] [-o output.svg] [--theme light|dark] [--combine-frames] [--debug|--no-debug]')
	parser.limit_free_args_to_exactly(1)!
	format := parser.string('format', 0, config.default_output_format, 'Output format.',
		flag.FlagConfig{})
	output := parser.string('output', `o`, config.default_render_output_path, 'Output path.',
		flag.FlagConfig{})
	theme := parser.string('theme', 0, config.default_theme_name, 'Color theme.', flag.FlagConfig{})
	combine_frames := parser.bool('combine-frames', 0, false, 'Combine frames into one SVG.',
		flag.FlagConfig{})
	debug := parser.bool('debug', 0, false, 'Show connection point debug overlays.',
		flag.FlagConfig{})
	no_debug := parser.bool('no-debug', 0, false, 'Hide connection point debug overlays.',
		flag.FlagConfig{})
	if debug && no_debug {
		return error('choose either --debug or --no-debug')
	}
	args := parser.finalize() or {
		return error('usage: vaws render <input.xml> [options]; ${err.msg()}')
	}
	normalized_format := format.to_lower_ascii()
	if normalized_format != config.default_output_format {
		return error('format ${normalized_format} is not implemented yet; use --format ${config.default_output_format}')
	}
	paths := controller.init_default_render_controller(cfg).render_file(request.RenderInput{
		input_path:     args[0]
		output_path:    output
		combine_frames: combine_frames
		theme:          theme.to_lower_ascii()
		debug:          debug
		debug_override: debug || no_debug
	})!
	for path in paths {
		if path != '-' {
			logger.info('ICRER0002', path)
			println('wrote ${path}')
		}
	}
	logger.info('ICRER0003', args[0])
}

fn execute_render_markdown(cmd cli.Command, cfg config.Configuration) ! {
	if command_requested_help(cmd, cfg) {
		return
	}
	logger := cfg.logger()
	logger.info('ICRERM0001', cmd.args.join(' '))
	mut parser := init_flag_parser(cmd.args, 'vaws render markdown', 'Render fenced XML diagrams in Markdown.',
		'<input.md> [-o output.md] [--theme light|dark]')
	parser.limit_free_args_to_exactly(1)!
	output := parser.string('output', `o`, config.default_markdown_output_path, 'Output Markdown path.',
		flag.FlagConfig{})
	theme := parser.string('theme', 0, config.default_theme_name, 'Color theme.', flag.FlagConfig{})
	args := parser.finalize() or {
		return error('usage: vaws render markdown <input.md> [options]; ${err.msg()}')
	}
	paths := controller.init_default_markdown_controller(cfg).render_markdown_file(request.MarkdownInput{
		input_path:       args[0]
		requested_output: output
		theme:            theme.to_lower_ascii()
	})!
	for path in paths {
		logger.info('ICRERM0002', path)
		println('wrote ${path}')
	}
	logger.info('ICRERM0003', args[0])
}
