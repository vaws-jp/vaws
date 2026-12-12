module command

import cli
import internal.config

const app_version_file = $embed_file('../../VERSION')

pub interface Application {
	run(args []string) !
	help_text() string
	version_string() string
}

struct VAWS_APPLICATION {
	config config.Configuration
}

pub fn init_application(cfg config.Configuration) Application {
	return VAWS_APPLICATION{
		config: cfg
	}
}

fn app_version() string {
	return app_version_file.to_string().trim_space()
}

pub fn (rcvr VAWS_APPLICATION) version_string() string {
	rcvr.config.logger().debug('ICAVS0001', '')
	return 'vaws ${app_version()}'
}

pub fn (rcvr VAWS_APPLICATION) help_text() string {
	rcvr.config.logger().debug('ICAHT0001', '')
	mut app := init_cli_app(rcvr.config)
	return app.help_message()
}

pub fn (rcvr VAWS_APPLICATION) run(args []string) ! {
	rcvr.config.logger().debug('ICAR0001', args.join(' '))
	mut app := init_cli_app(rcvr.config)
	mut argv := ['vaws']
	argv << args
	app.parse(argv)
}

fn init_cli_app(cfg config.Configuration) cli.Command {
	mut app := cli.Command{
		name:          'vaws'
		description:   'Diagram-as-Code toolkit for AWS architecture diagrams.'
		posix_mode:    true
		sort_commands: true
		flags:         root_flags()
		commands:      [
			init_command(cfg),
			validate_command(cfg),
			render_command(cfg),
			diff_command(cfg),
			icon_command(cfg),
			help_command(cfg),
			version_command(cfg),
		]
		execute:       fn [cfg] (cmd cli.Command) ! {
			execute_root(cmd, cfg)!
		}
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
