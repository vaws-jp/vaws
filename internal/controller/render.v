module controller

import internal.config
import internal.entity
import os
import internal.repository
import internal.usecase
import internal.usecase.v1.engine

pub interface RenderController {
	render_file(request entity.RenderRequest) ![]string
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
	render_usecase := usecase.init_render_usecase(cfg, engine.init_engine(cfg), repository.init_svg_renderer(cfg))
	return init_render_controller(cfg, render_usecase)
}

pub fn (rcvr RENDER_CONTROLLER) render_file(request entity.RenderRequest) ![]string {
	logger := rcvr.config.logger()
	logger.debug('ICRRF0001', 'input=${request.input_path} theme=${request.theme} combined=${request.combine_frames}')
	source := os.read_file(request.input_path)!
	artifacts := rcvr.usecase.render_svgs_from(entity.RenderRequest{
		source:         source
		combine_frames: request.combine_frames
		theme:          request.theme
		base_dir:       os.dir(os.abs_path(request.input_path))
	})!
	mut written_paths := []string{}
	if request.output_path == '-' {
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
			request.output_path
		} else {
			frame_output_path(request.output_path, artifact.frame_id, index)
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
