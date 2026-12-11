module command

import cli

fn render_command() cli.Command {
	return cli.Command{
		name:          'render'
		usage:         '<input.xml> [options]'
		description:   'Render an XML diagram to SVG.'
		disable_flags: true
		flags:         command_flags(render_flags())
		execute:       execute_render
		commands:      [render_markdown_command()]
	}
}

fn render_flags() []cli.Flag {
	return [
		cli.Flag{
			flag:        .string
			name:        'format'
			description: 'Output format (svg).'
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
			flag:        .bool
			name:        'combine-frames'
			description: 'Combine frames into one SVG.'
		},
	]
}

fn render_markdown_command() cli.Command {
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
		execute:       execute_render_markdown
	}
}
