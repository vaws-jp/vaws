module controller

import internal.config
import os
import internal.repository
import internal.usecase
import internal.usecase.v1.engine

pub interface DiffController {
	diff_files(before_path string, after_path string, output_prefix string, theme string) ![]string
}

struct DIFF_CONTROLLER {
	config  config.Configuration
	usecase usecase.DiffUsecase
}

pub fn init_diff_controller(cfg config.Configuration, diff_usecase usecase.DiffUsecase) DiffController {
	return DIFF_CONTROLLER{
		config:  cfg
		usecase: diff_usecase
	}
}

pub fn init_default_diff_controller(cfg config.Configuration) DiffController {
	diff_usecase := usecase.init_diff_usecase(cfg, engine.init_engine(cfg), repository.init_svg_renderer(cfg))
	return init_diff_controller(cfg, diff_usecase)
}

pub fn (rcvr DIFF_CONTROLLER) diff_files(before_path string, after_path string,
	output_prefix string, theme string) ![]string {
	logger := rcvr.config.logger()
	logger.debug('ICDDF0001', 'before=${before_path} after=${after_path}')
	before := os.read_file(before_path)!
	after := os.read_file(after_path)!
	result := rcvr.usecase.diff_svg_from(before, after, theme, os.dir(os.abs_path(before_path)),
		os.dir(os.abs_path(after_path)))!
	mut prefix := output_prefix.trim_space()
	if prefix == '' {
		prefix = config.default_diff_output_prefix
		logger.debug('ICDDF0002', 'using default output prefix=${prefix}')
	}
	if prefix.to_lower_ascii().ends_with('.svg') {
		prefix = prefix[..prefix.len - 4]
		logger.debug('ICDDF0003', 'removed .svg suffix from output prefix')
	}
	removed_path := '${prefix}-removed.svg'
	added_path := '${prefix}-added.svg'
	os.mkdir_all(os.dir(removed_path))!
	os.mkdir_all(os.dir(added_path))!
	os.write_file(removed_path, result.removed_svg)!
	os.write_file(added_path, result.added_svg)!
	logger.debug('ICDDF0004', '${removed_path}, ${added_path}')
	return [removed_path, added_path]
}
