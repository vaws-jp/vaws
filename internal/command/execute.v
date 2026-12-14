module command

import cli
import flag
import internal.config
import internal.controller
import os

fn execute_root(cmd cli.Command, cfg config.Configuration) ! {
	logger := cfg.logger()
	logger.debug('ICEER0001', cmd.args.join(' '))
	show_version := cmd.flags.get_bool('version') or { false }
	show_help := cmd.flags.get_bool('help') or { false }
	if show_version {
		logger.info('ICEER0002')
		println(init_application(cfg).version_string())
		return
	}
	if show_help || cmd.args.len == 0 {
		logger.info('ICEER0003')
		execute_help(cmd, cfg)!
		return
	}
	logger.warn('ICEER0004', cmd.args[0])
	return error('unknown command: ${cmd.args[0]}')
}

fn execute_help(cmd cli.Command, cfg config.Configuration) ! {
	logger := cfg.logger()
	logger.debug('ICEEH0001', cmd.args.join(' '))
	if isnil(cmd.parent) {
		return error('help command has no parent')
	}
	mut target := unsafe { *cmd.parent }
	for name in cmd.args {
		mut found := false
		for child in target.commands {
			if child.name == name {
				target = child
				found = true
				break
			}
		}
		if !found {
			logger.warn('ICEEH0002', name)
			return error('unknown help topic: ${name}')
		}
	}
	println(target.help_message())
}

fn execute_version(_ cli.Command, cfg config.Configuration) ! {
	logger := cfg.logger()
	logger.info('ICEEV0001')
	println(init_application(cfg).version_string())
}

fn execute_icon(_ cli.Command, _ config.Configuration) ! {
	return error('usage: vaws icon search <query>')
}

fn execute_init(cmd cli.Command, cfg config.Configuration) ! {
	logger := cfg.logger()
	logger.info('ICEEI0001')
	settings := cfg.settings()
	mut parser := init_flag_parser(cmd.args, 'vaws init', 'Create a starter XML project.',
		'[-o <directory>]')
	parser.limit_free_args_to_exactly(0)!
	directory := parser.string('output', `o`, settings.default_init_directory, 'Output directory',
		flag.FlagConfig{})
	parser.finalize() or { return error('usage: vaws init [-o <directory>]; ${err.msg()}') }
	init_project_initializer(cfg).init_project(directory)!
	logger.info('ICEEI0002', os.join_path(directory, 'sample.xml'))
	println('created ${os.join_path(directory, 'sample.xml')}')
}

fn execute_validate(cmd cli.Command, cfg config.Configuration) ! {
	logger := cfg.logger()
	logger.info('ICEEV0002', cmd.args.join(' '))
	mut parser := init_flag_parser(cmd.args, 'vaws validate', 'Validate an XML diagram.',
		'<input.xml>')
	parser.limit_free_args_to_exactly(1)!
	args := parser.finalize() or { return error('usage: vaws validate <input.xml>; ${err.msg()}') }
	controller.init_default_render_controller(cfg).validate_file(args[0], cfg.settings().default_theme_name)!
	logger.info('ICEEV0003', args[0])
	println('valid: ${args[0]}')
}

fn command_requested_help(cmd cli.Command, cfg config.Configuration) bool {
	logger := cfg.logger()
	for arg in cmd.args {
		if arg in ['-h', '--help'] {
			logger.debug('ICECRH0001', cmd.name)
			println(cmd.help_message())
			return true
		}
	}
	return false
}

fn init_flag_parser(args []string, name string, description string, usage string) &flag.FlagParser {
	mut parser := flag.new_flag_parser(args)
	parser.application(name)
	parser.version(app_version())
	parser.description(description)
	parser.usage_example(usage)
	return parser
}
