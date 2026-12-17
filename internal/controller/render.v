module controller

import internal.config
import os
import internal.repository.pptx as pptx_repository
import internal.repository.svg as svg_repository
import internal.usecase
import internal.usecase.v1.engine
import internal.entity.request

pub interface RenderController {
	render_file(input request.RenderInput) ![]string
	validate_file(input_path string, theme string) !
}

struct RENDER_CONTROLLER {
	config  config.Configuration
	usecase usecase.RenderUsecase
}

pub fn init_render_controller(cfg config.Configuration, render_usecase usecase.RenderUsecase) RenderController {
	return RENDER_CONTROLLER{
		config:  cfg
		usecase: render_usecase
	}
}

pub fn init_default_render_controller(cfg config.Configuration) RenderController {
	render_usecase := usecase.init_render_usecase(cfg, engine.init_engine(cfg),
		svg_repository.init_svg_renderer(cfg), pptx_repository.init_pptx_renderer(cfg))
	return init_render_controller(cfg, render_usecase)
}

pub fn (rcvr RENDER_CONTROLLER) render_file(input request.RenderInput) ![]string {
	logger := rcvr.config.logger()
	settings := rcvr.config.settings()
	output_format := if input.output_format == '' {
		settings.default_output_format
	} else {
		input.output_format
	}
	logger.debug('ICRRF0001', 'input=${input.input_path} theme=${input.theme} format=${output_format}')
	if output_format !in [settings.default_output_format, settings.pptx_output_format] {
		return error('unsupported output format: ${output_format}')
	}
	if output_format == settings.pptx_output_format {
		if input.combine_frames {
			return error('--combine-frames is only supported with --format svg')
		}
		if input.output_path == '-' {
			return error('PPTX output cannot be written to standard output')
		}
		source := os.read_file(input.input_path)!
		rendered := rcvr.usecase.render_pptx_from(request.RenderInput{
			source:         source
			output_format:  output_format
			theme:          input.theme
			base_dir:       os.dir(os.abs_path(input.input_path))
			debug:          input.debug
			debug_override: input.debug_override
			paper_size:     input.paper_size
			orientation:    input.orientation
			width:          input.width
			height:         input.height
		})!
		os.write_file_array(input.output_path, rendered.content)!
		logger.debug('ICRRF0005', input.output_path)
		return [input.output_path]
	}
	source := os.read_file(input.input_path)!
	artifacts := rcvr.usecase.render_svgs_from(request.RenderInput{
		source:         source
		output_format:  output_format
		combine_frames: input.combine_frames
		theme:          input.theme
		base_dir:       os.dir(os.abs_path(input.input_path))
		debug:          input.debug
		debug_override: input.debug_override
		paper_size:     input.paper_size
		orientation:    input.orientation
		width:          input.width
		height:         input.height
	})!
	mut written_paths := []string{}
	if input.output_path == '-' {
		logger.debug('ICRRF0002', 'streaming ${artifacts.len} SVG artifact(s)')
		for artifact in artifacts {
			print(artifact.content)
		}
		return ['-']
	}
	for index, artifact in artifacts {
		if artifacts.len > 1 {
			logger.debug('ICRRF0003', 'frame=${artifact.frame_id} index=${index + 1}/${artifacts.len}')
		}
		path := if artifacts.len == 1 {
			input.output_path
		} else {
			frame_output_path(input.output_path, artifact.frame_id, index)
		}
		os.write_file(path, artifact.content)!
		logger.debug('ICRRF0004', path)
		written_paths << path
	}
	return written_paths
}

pub fn (rcvr RENDER_CONTROLLER) validate_file(input_path string, theme string) ! {
	logger := rcvr.config.logger()
	logger.debug('ICRVF0001', 'input=${input_path} theme=${theme}')
	source := os.read_file(input_path)!
	rcvr.usecase.validate_from(source, theme, os.dir(os.abs_path(input_path)))!
	logger.debug('ICRVF0002', input_path)
}
