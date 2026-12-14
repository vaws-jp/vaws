module command

import cli
import flag
import internal.config
import internal.controller
import internal.entity.request

fn execute_diff(cmd cli.Command, cfg config.Configuration) ! {
	logger := cfg.logger()
	settings := cfg.settings()
	logger.info('ICDED0001', cmd.args.join(' '))
	mut parser := init_flag_parser(cmd.args, 'vaws diff', 'Render added and removed diagram elements.',
		'<before.xml> <after.xml> [-o output-prefix] [--theme light|dark]')
	parser.limit_free_args_to_exactly(2)!
	output := parser.string('output', `o`, settings.default_diff_output_prefix, 'Output file prefix.',
		flag.FlagConfig{})
	theme := parser.string('theme', 0, settings.default_theme_name, 'Color theme.', flag.FlagConfig{})
	args := parser.finalize() or {
		return error('usage: vaws diff <before.xml> <after.xml> [options]; ${err.msg()}')
	}
	paths := controller.init_default_diff_controller(cfg).diff_files(request.DiffInput{
		before_path:   args[0]
		after_path:    args[1]
		output_prefix: output
		theme:         theme.to_lower_ascii()
	})!
	logger.info('ICDED0002', '${paths[0]}, ${paths[1]}')
	println('removed: ${paths[0]}')
	println('added: ${paths[1]}')
}
