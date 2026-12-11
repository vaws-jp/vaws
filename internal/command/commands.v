module command

import cli
import internal.config

fn init_command(cfg config.Configuration) cli.Command {
	return cli.Command{
		name:          'init'
		usage:         '[-o <directory>]'
		description:   'Create a starter XML project.'
		disable_flags: true
		flags:         command_flags([
			cli.Flag{
				flag:        .string
				name:        'output'
				abbrev:      'o'
				description: 'Output directory.'
			},
		])
		execute:       fn [cfg] (cmd cli.Command) ! {
			execute_init(cmd, cfg)!
		}
	}
}

fn validate_command(cfg config.Configuration) cli.Command {
	return cli.Command{
		name:          'validate'
		usage:         '<input.xml>'
		description:   'Validate an XML diagram.'
		disable_flags: true
		flags:         command_flags([])
		execute:       fn [cfg] (cmd cli.Command) ! {
			execute_validate(cmd, cfg)!
		}
	}
}

fn diff_command(cfg config.Configuration) cli.Command {
	return cli.Command{
		name:          'diff'
		usage:         '<before.xml> <after.xml> [options]'
		description:   'Render added and removed diagram elements.'
		disable_flags: true
		flags:         command_flags([
			cli.Flag{
				flag:        .string
				name:        'output'
				abbrev:      'o'
				description: 'Output file prefix.'
			},
			cli.Flag{
				flag:        .string
				name:        'theme'
				description: 'Color theme (light or dark).'
			},
		])
		execute:       fn [cfg] (cmd cli.Command) ! {
			execute_diff(cmd, cfg)!
		}
	}
}

fn icon_command(cfg config.Configuration) cli.Command {
	return cli.Command{
		name:          'icon'
		usage:         'search <query>'
		description:   'Search the embedded AWS icon catalog.'
		disable_flags: true
		flags:         command_flags([])
		execute:       fn [cfg] (cmd cli.Command) ! {
			execute_icon(cmd, cfg)!
		}
		commands:      [icon_search_command(cfg)]
	}
}

fn icon_search_command(cfg config.Configuration) cli.Command {
	return cli.Command{
		name:          'search'
		usage:         '<query>'
		description:   'Search icon IDs and names.'
		disable_flags: true
		flags:         command_flags([])
		execute:       fn [cfg] (cmd cli.Command) ! {
			execute_icon_search(cmd, cfg)!
		}
	}
}

fn help_command(cfg config.Configuration) cli.Command {
	return cli.Command{
		name:          'help'
		usage:         '[COMMAND ...]'
		description:   'Print help for the application or a command.'
		disable_flags: true
		execute:       fn [cfg] (cmd cli.Command) ! {
			execute_help(cmd, cfg)!
		}
	}
}

fn version_command(cfg config.Configuration) cli.Command {
	return cli.Command{
		name:        'version'
		description: 'Print version information.'
		execute:     fn [cfg] (cmd cli.Command) ! {
			execute_version(cmd, cfg)!
		}
	}
}

fn command_flags(extra []cli.Flag) []cli.Flag {
	mut flags := [
		cli.Flag{
			flag:        .bool
			name:        'help'
			abbrev:      'h'
			description: 'Print help information.'
		},
		cli.Flag{
			flag:        .bool
			name:        'version'
			description: 'Print version information.'
		},
	]
	flags << extra
	return flags
}
