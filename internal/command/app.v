module command

import cli

const app_version_file = $embed_file('VERSION')

fn app_version() string {
	return app_version_file.to_string().trim_space()
}

pub fn version_string() string {
	return 'vaws ${app_version()}'
}

pub fn help_text() string {
	mut app := new_cli_app()
	return app.help_message()
}

pub fn run(args []string) ! {
	mut app := new_cli_app()
	mut argv := ['vaws']
	argv << args
	app.parse(argv)
}

fn new_cli_app() cli.Command {
	mut app := cli.Command{
		name:          'vaws'
		description:   'Diagram-as-Code toolkit for AWS architecture diagrams.'
		posix_mode:    true
		sort_commands: true
		flags:         root_flags()
		commands:      [
			init_command(),
			validate_command(),
			render_command(),
			diff_command(),
			icon_command(),
			help_command(),
			version_command(),
		]
		execute:       execute_root
	}
	app.setup()
	return app
}

fn root_flags() []cli.Flag {
	return [
		cli.Flag{
			flag:        .bool
			name:        'help'
			abbrev:      'h'
			description: 'Print help information.'
		},
		cli.Flag{
			flag:        .bool
			name:        'version'
			abbrev:      'v'
			description: 'Print version information.'
		},
	]
}
