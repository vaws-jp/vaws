module command

import cli

fn init_command() cli.Command {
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
		execute:       execute_init
	}
}

fn validate_command() cli.Command {
	return cli.Command{
		name:          'validate'
		usage:         '<input.xml>'
		description:   'Validate an XML diagram.'
		disable_flags: true
		flags:         command_flags([])
		execute:       execute_validate
	}
}

fn diff_command() cli.Command {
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
		execute:       execute_diff
	}
}

fn icon_command() cli.Command {
	return cli.Command{
		name:          'icon'
		usage:         'search <query>'
		description:   'Search the embedded AWS icon catalog.'
		disable_flags: true
		flags:         command_flags([])
		execute:       execute_icon
		commands:      [icon_search_command()]
	}
}

fn icon_search_command() cli.Command {
	return cli.Command{
		name:          'search'
		usage:         '<query>'
		description:   'Search icon IDs and names.'
		disable_flags: true
		flags:         command_flags([])
		execute:       execute_icon_search
	}
}

fn help_command() cli.Command {
	return cli.Command{
		name:          'help'
		usage:         '[COMMAND ...]'
		description:   'Print help for the application or a command.'
		disable_flags: true
		execute:       execute_help
	}
}

fn version_command() cli.Command {
	return cli.Command{
		name:        'version'
		description: 'Print version information.'
		execute:     execute_version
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
