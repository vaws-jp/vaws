module controller

import os
import internal.config
import internal.entity
import internal.usecase
import internal.repository
import internal.usecase.v1.engine

pub interface MarkdownController {
	render_markdown_file(request entity.MarkdownRequest) ![]string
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
	svg_renderer := repository.init_svg_renderer(cfg)
	render_usecase := usecase.init_render_usecase(cfg, diagram_engine, svg_renderer)
	markdown_usecase := usecase.init_markdown_usecase(cfg, render_usecase)
	return init_markdown_controller(cfg, markdown_usecase)
}

pub fn (rcvr MARKDOWN_CONTROLLER) render_markdown_file(request entity.MarkdownRequest) ![]string {
	logger := rcvr.config.logger()
	logger.debug('ICMRMF0001', 'input=${request.input_path} theme=${request.theme}')
	source := os.read_file(request.input_path)!
	output_path := if request.requested_output != '' {
		request.requested_output
	} else {
		stem := os.file_name(request.input_path).all_before_last('.')
		logger.debug('ICMRMF0002', 'using default output path')
		os.join_path(os.dir(request.input_path), '${stem}${config.default_markdown_output_suffix}')
	}
	prefix := os.file_name(output_path).all_before_last('.')
	rendered := rcvr.usecase.render_markdown_from(entity.MarkdownRequest{
		source:   source
		prefix:   prefix
		theme:    request.theme
		base_dir: os.dir(os.abs_path(request.input_path))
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
