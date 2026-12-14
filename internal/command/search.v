module command

import internal.config
import cli
import internal.repository.common as repository_common

fn execute_icon_search(cmd cli.Command, cfg config.Configuration) ! {
	mut parser := init_flag_parser(cmd.args, 'vaws icon search', 'Search the embedded AWS icon catalog.',
		'<query>')
	parser.limit_free_args_to_exactly(1)!
	args := parser.finalize() or { return error('usage: vaws icon search <query>; ${err.msg()}') }
	query := args[0].to_lower_ascii()
	logger := cfg.logger()
	matches := repository_common.init_icon_catalog_repository(cfg).search(query)
	for entry in matches {
		println('${entry.id}\t${entry.name}')
	}
	if matches.len == 0 {
		logger.warn('ICSEIS0001', args[0])
		return error('no icons match `${args[0]}`')
	}
	logger.info('ICSEIS0002', 'query=${query} matches=${matches.len}')
}
