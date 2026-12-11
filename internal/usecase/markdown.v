module usecase

import internal.entity

pub fn render_markdown(source string, prefix string, theme string) !entity.MarkdownResult {
	return render_markdown_from(source, prefix, theme, '')
}

pub fn render_markdown_from(source string, prefix string, theme string, base_dir string) !entity.MarkdownResult {
	mut output_lines := []string{}
	mut xml_lines := []string{}
	mut names := []string{}
	mut svgs := []string{}
	mut inside_diagram := false
	for line in source.split('\n') {
		inside_diagram = process_markdown_line(line, inside_diagram, prefix, theme, base_dir, mut
			output_lines, mut xml_lines, mut names, mut svgs)!
	}
	if inside_diagram {
		return error('unterminated fenced XML diagram')
	}
	return entity.MarkdownResult{
		content: output_lines.join('\n')
		names:   names
		svgs:    svgs
	}
}

fn process_markdown_line(line string, inside_diagram bool, prefix string, theme string,
	base_dir string, mut output_lines []string, mut xml_lines []string, mut names []string,
	mut svgs []string) !bool {
	trimmed := line.trim_space()
	if !inside_diagram && trimmed in ['```xml', '```vaws'] {
		xml_lines.clear()
		return true
	}
	if inside_diagram && trimmed == '```' {
		append_rendered_diagrams(xml_lines, prefix, theme, base_dir, mut output_lines, mut
			names, mut svgs)!
		xml_lines.clear()
		return false
	}
	if inside_diagram {
		xml_lines << line
	} else {
		output_lines << line
	}
	return inside_diagram
}

fn append_rendered_diagrams(xml_lines []string, prefix string, theme string, base_dir string,
	mut output_lines []string, mut names []string, mut svgs []string) ! {
	rendered := render_svgs_from(xml_lines.join('\n'), true, theme, base_dir)!
	for artifact in rendered {
		name := '${prefix}-diagram-${names.len + 1}.svg'
		names << name
		svgs << artifact.content
		output_lines << '![vaws diagram](${name})'
	}
}
