module usecase

import internal.config
import internal.entity
import internal.global

pub interface MarkdownUsecase {
	render_markdown_from(source string, prefix string, theme string, base_dir string) !entity.MarkdownResult
}

struct MARKDOWN_USECASE {
	config   config.Configuration
	renderer RenderUsecase
}

pub fn init_markdown_usecase(cfg config.Configuration, renderer RenderUsecase) MarkdownUsecase {
	return MARKDOWN_USECASE{
		config:   cfg
		renderer: renderer
	}
}

pub fn (rcvr MARKDOWN_USECASE) render_markdown_from(source string, prefix string, theme string,
	base_dir string) !entity.MarkdownResult {
	logger := rcvr.config.logger()
	logger.debug('IUMRMF0001', 'theme=${theme}')
	mut output_lines := []string{}
	mut xml_lines := []string{}
	mut names := []string{}
	mut svgs := []string{}
	mut inside_diagram := false
	for line in source.split('\n') {
		inside_diagram = process_markdown_line(line, inside_diagram, prefix, theme, base_dir,
			logger, rcvr.renderer, mut output_lines, mut xml_lines, mut names, mut svgs)!
	}
	if inside_diagram {
		logger.warn('IUMRMF0002')
		return error('unterminated fenced XML diagram')
	}
	logger.debug('IUMRMF0003', 'diagrams=${names.len}')
	return entity.MarkdownResult{
		content: output_lines.join('\n')
		names:   names
		svgs:    svgs
	}
}

fn process_markdown_line(line string, inside_diagram bool, prefix string, theme string,
	base_dir string, logger global.LoggerInterface, renderer RenderUsecase,
	mut output_lines []string, mut xml_lines []string, mut names []string, mut svgs []string) !bool {
	trimmed := line.trim_space()
	if !inside_diagram && trimmed in ['```xml', '```vaws'] {
		logger.debug('IUMPML0001', 'opening diagram fence')
		xml_lines.clear()
		return true
	}
	if inside_diagram && trimmed == '```' {
		append_rendered_diagrams(xml_lines, prefix, theme, base_dir, renderer, mut output_lines, mut
			names, mut svgs)!
		logger.debug('IUMPML0002', 'closing diagram fence')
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
	renderer RenderUsecase, mut output_lines []string, mut names []string, mut svgs []string) ! {
	rendered := renderer.render_svgs_from(xml_lines.join('\n'), true, theme, base_dir)!
	for artifact in rendered {
		name := '${prefix}-diagram-${names.len + 1}.svg'
		names << name
		svgs << artifact.content
		output_lines << '![vaws diagram](${name})'
	}
}
