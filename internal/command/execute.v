module command

import cli
import flag
import internal.config
import internal.controller
import os

fn execute_root(cmd cli.Command) ! {
	show_version := cmd.flags.get_bool('version') or { false }
	show_help := cmd.flags.get_bool('help') or { false }
	if show_version {
		println(version_string())
		return
	}
	if show_help || cmd.args.len == 0 {
		cmd.execute_help()
		return
	}
	return error('unknown command: ${cmd.args[0]}')
}

fn execute_help(cmd cli.Command) ! {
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
			return error('unknown help topic: ${name}')
		}
	}
	println(target.help_message())
}

fn execute_version(_ cli.Command) ! {
	println(version_string())
}

fn execute_icon(_ cli.Command) ! {
	return error('usage: vaws icon search <query>')
}

fn execute_init(cmd cli.Command) ! {
	mut parser := new_flag_parser(cmd.args, 'vaws init', 'Create a starter XML project.',
		'[-o <directory>]')
	parser.limit_free_args_to_exactly(0)!
	directory := parser.string('output', `o`, config.default_init_directory, 'Output directory',
		flag.FlagConfig{})
	parser.finalize() or { return error('usage: vaws init [-o <directory>]; ${err.msg()}') }
	init_project(directory)!
	println('created ${os.join_path(directory, 'sample.xml')}')
}

fn execute_validate(cmd cli.Command) ! {
	mut parser := new_flag_parser(cmd.args, 'vaws validate', 'Validate an XML diagram.',
		'<input.xml>')
	parser.limit_free_args_to_exactly(1)!
	args := parser.finalize() or { return error('usage: vaws validate <input.xml>; ${err.msg()}') }
	controller.validate_file(args[0], config.default_theme_name)!
	println('valid: ${args[0]}')
}

fn command_requested_help(cmd cli.Command) bool {
	for arg in cmd.args {
		if arg in ['-h', '--help'] {
			println(cmd.help_message())
			return true
		}
	}
	return false
}

fn new_flag_parser(args []string, name string, description string, usage string) &flag.FlagParser {
	mut parser := flag.new_flag_parser(args)
	parser.application(name)
	parser.version(app_version())
	parser.description(description)
	parser.usage_example(usage)
	return parser
}
