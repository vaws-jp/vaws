module controller

import os
import internal.config
import internal.usecase
import internal.repository.pptx as pptx_repository
import internal.repository.svg as svg_repository
import internal.usecase.v1.engine
import internal.entity.request

pub interface MarkdownController {
	render_markdown_file(input request.MarkdownInput) ![]string
}

struct MARKDOWN_CONTROLLER {
	config  config.Configuration
	usecase usecase.MarkdownUsecase
}

pub fn init_markdown_controller(cfg config.Configuration,
	markdown_usecase usecase.MarkdownUsecase) MarkdownController {
	return MARKDOWN_CONTROLLER{
		config:  cfg
		usecase: markdown_usecase
	}
}

pub fn init_default_markdown_controller(cfg config.Configuration) MarkdownController {
	diagram_engine := engine.init_engine(cfg)
	svg_renderer := svg_repository.init_svg_renderer(cfg)
	render_usecase := usecase.init_render_usecase(cfg, diagram_engine, svg_renderer,
		pptx_repository.init_pptx_renderer(cfg))
	markdown_usecase := usecase.init_markdown_usecase(cfg, render_usecase)
	return init_markdown_controller(cfg, markdown_usecase)
}

pub fn (rcvr MARKDOWN_CONTROLLER) render_markdown_file(input request.MarkdownInput) ![]string {
	logger := rcvr.config.logger()
	settings := rcvr.config.settings()
	logger.debug('ICMRMF0001', 'input=${input.input_path} theme=${input.theme}')
	source := os.read_file(input.input_path)!
	output_path := if input.requested_output != '' {
		input.requested_output
	} else {
		stem := os.file_name(input.input_path).all_before_last('.')
		logger.debug('ICMRMF0002', 'using default output path')
		os.join_path(os.dir(input.input_path), '${stem}${settings.default_markdown_output_suffix}')
	}
	prefix := os.file_name(output_path).all_before_last('.')
	rendered := rcvr.usecase.render_markdown_from(request.MarkdownInput{
		source:   source
		prefix:   prefix
		theme:    input.theme
		base_dir: os.dir(os.abs_path(input.input_path))
	})!
	directory := os.dir(output_path)
	os.mkdir_all(directory)!
	mut paths := []string{}
	for index, name in rendered.names {
		svg_path := os.join_path(directory, name)
		os.write_file(svg_path, rendered.svgs[index])!
		logger.debug('ICMRMF0003', svg_path)
		paths << svg_path
	}
	os.write_file(output_path, rendered.content)!
	logger.debug('ICMRMF0004', output_path)
	paths << output_path
	return paths
}
