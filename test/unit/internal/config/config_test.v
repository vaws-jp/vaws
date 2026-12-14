module internal_tests

import internal.config

fn test_default_config_points_to_vaws_assets() {
	cfg := config.load()
	assert cfg.assets_directory() == 'etc/vaws'
	assert cfg.theme_name() == 'light'
	cfg.logger().debug('CMM0001', 'logger is initialized with config')
}

fn test_settings_are_loaded_from_vaws_toml() {
	settings := config.load().settings()
	assert settings.default_output_format == 'svg'
	assert settings.pptx_output_format == 'pptx'
	assert settings.default_item_size == 32
	assert settings.default_arrowhead_size == 's'
	assert settings.max_dimension == 1000000
	assert settings.frame_metadata_tag_height == 18
}
