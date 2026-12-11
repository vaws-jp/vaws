module command

import cli
import internal.repository.icon

fn execute_icon_search(cmd cli.Command) ! {
	mut parser := new_flag_parser(cmd.args, 'vaws icon search', 'Search the embedded AWS icon catalog.',
		'<query>')
	parser.limit_free_args_to_exactly(1)!
	args := parser.finalize() or { return error('usage: vaws icon search <query>; ${err.msg()}') }
	query := args[0].to_lower_ascii()
	matches := icon.search(query)
	for entry in matches {
		println('${entry.id}\t${entry.name}')
	}
	if matches.len == 0 {
		return error('no icons match `${args[0]}`')
	}
}
