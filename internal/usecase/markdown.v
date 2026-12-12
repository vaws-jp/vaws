module usecase

import internal.config
import internal.entity.request
import internal.entity.response

pub interface MarkdownUsecase {
	render_markdown_from(input request.MarkdownInput) !response.MarkdownResult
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

pub fn (rcvr MARKDOWN_USECASE) render_markdown_from(input request.MarkdownInput) !response.MarkdownResult {
	logger := rcvr.config.logger()
	logger.debug('IUMRMF0001', 'theme=${input.theme}')
	mut state := MARKDOWN_CONTEXT{
		prefix:   input.prefix
		theme:    input.theme
		base_dir: input.base_dir
	}
	for line in input.source.split('\n') {
		state.current_line = line
		rcvr.process_markdown_line(mut state)!
	}
	if state.inside_diagram {
		logger.warn('IUMRMF0002')
		return error('unterminated fenced XML diagram')
	}
	logger.debug('IUMRMF0003', 'diagrams=${state.names.len}')
	return response.MarkdownResult{
		content: state.output_lines.join('\n')
		names:   state.names
		svgs:    state.svgs
	}
}

fn (rcvr MARKDOWN_USECASE) process_markdown_line(mut state MARKDOWN_CONTEXT) ! {
	logger := rcvr.config.logger()
	trimmed := state.current_line.trim_space()
	if !state.inside_diagram && trimmed in ['```xml', '```vaws'] {
		logger.debug('IUMPML0001', 'opening diagram fence')
		state.xml_lines.clear()
		state.inside_diagram = true
		return
	}
	if state.inside_diagram && trimmed == '```' {
		rcvr.append_rendered_diagrams(mut state)!
		logger.debug('IUMPML0002', 'closing diagram fence')
		state.xml_lines.clear()
		state.inside_diagram = false
		return
	}
	if state.inside_diagram {
		state.xml_lines << state.current_line
	} else {
		state.output_lines << state.current_line
	}
}

fn (rcvr MARKDOWN_USECASE) append_rendered_diagrams(mut state MARKDOWN_CONTEXT) ! {
	rendered := rcvr.renderer.render_svgs_from(request.RenderInput{
		source:         state.xml_lines.join('\n')
		combine_frames: true
		theme:          state.theme
		base_dir:       state.base_dir
	})!
	for artifact in rendered {
		name := '${state.prefix}-diagram-${state.names.len + 1}.svg'
		state.names << name
		state.svgs << artifact.content
		state.output_lines << '![vaws diagram](${name})'
	}
}
