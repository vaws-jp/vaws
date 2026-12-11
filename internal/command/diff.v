module command

import cli
import flag
import internal.config
import internal.controller

fn execute_diff(cmd cli.Command) ! {
	mut parser := new_flag_parser(cmd.args, 'vaws diff', 'Render added and removed diagram elements.',
		'<before.xml> <after.xml> [-o output-prefix] [--theme light|dark]')
	parser.limit_free_args_to_exactly(2)!
	output := parser.string('output', `o`, config.default_diff_output_prefix, 'Output file prefix.',
		flag.FlagConfig{})
	theme := parser.string('theme', 0, config.default_theme_name, 'Color theme.', flag.FlagConfig{})
	args := parser.finalize() or {
		return error('usage: vaws diff <before.xml> <after.xml> [options]; ${err.msg()}')
	}
	paths := controller.diff_files(args[0], args[1], output, theme.to_lower_ascii())!
	println('removed: ${paths[0]}')
	println('added: ${paths[1]}')
}
