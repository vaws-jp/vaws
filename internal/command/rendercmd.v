module command

import cli
import internal.config

fn render_command(cfg config.Configuration) cli.Command {
	return cli.Command{
		name:          'render'
		usage:         '<input.xml> [options]'
		description:   'Render an XML diagram to SVG or PPTX.'
		disable_flags: true
		flags:         command_flags(render_flags())
		execute:       fn [cfg] (cmd cli.Command) ! {
			execute_render(cmd, cfg)!
		}
		commands:      [render_markdown_command(cfg)]
	}
}

fn render_flags() []cli.Flag {
	return [
		cli.Flag{
			flag:        .string
			name:        'format'
			description: 'Output format (svg or pptx).'
		},
		cli.Flag{
			flag:        .string
			name:        'output'
			abbrev:      'o'
			description: 'Output path.'
		},
		cli.Flag{
			flag:        .string
			name:        'theme'
			description: 'Color theme (light or dark).'
		},
		cli.Flag{
			flag:        .string
			name:        'paper-size'
			description: 'Output paper size; overrides XML.'
		},
		cli.Flag{
			flag:        .string
			name:        'orientation'
			description: 'Paper orientation (portrait or landscape); overrides XML.'
		},
		cli.Flag{
			flag:        .string
			name:        'width'
			description: 'Frame width in layout pixels; overrides XML.'
		},
		cli.Flag{
			flag:        .string
			name:        'height'
			description: 'Frame height in layout pixels; overrides XML.'
		},
		cli.Flag{
			flag:        .bool
			name:        'combine-frames'
			description: 'Combine frames into one SVG.'
		},
		cli.Flag{
			flag:        .bool
			name:        'debug'
			description: 'Show connection point debug overlays.'
		},
		cli.Flag{
			flag:        .bool
			name:        'no-debug'
			description: 'Hide connection point debug overlays.'
		},
	]
}

fn render_markdown_command(cfg config.Configuration) cli.Command {
	return cli.Command{
		name:          'markdown'
		usage:         '<input.md> [options]'
		description:   'Render fenced XML diagrams in Markdown.'
		disable_flags: true
		flags:         command_flags([
			cli.Flag{
				flag:        .string
				name:        'output'
				abbrev:      'o'
				description: 'Output Markdown path.'
			},
			cli.Flag{
				flag:        .string
				name:        'theme'
				description: 'Color theme (light or dark).'
			},
		])
		execute:       fn [cfg] (cmd cli.Command) ! {
			execute_render_markdown(cmd, cfg)!
		}
	}
}
